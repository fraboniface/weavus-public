from datetime import datetime, timedelta
import pytest
from sqlalchemy import select
from sqlalchemy.exc import *
from src import schemas, security
from src.crud.users import *
from src.crud.users_events import get_users_events
from .conftest import start, end
from .utils import db
from . import utils


def test_get_user_with_events_by_username_wrong_type(db):
    username = 1
    with pytest.raises(ProgrammingError):
        get_user_with_events_by_username(db, username)

def test_get_user_with_events_by_username_nonexistent(db):
    username = 'nonexistent'
    user = get_user_with_events_by_username(db, username)
    assert user is None

def test_get_user_with_events_by_username_noevent(db):
    username = '789'
    user = get_user_with_events_by_username(db, username)
    assert user.id == 3
    assert user.username == '789'
    assert not user.events

def test_get_user_with_events_by_username(db):
    username = '456'
    user = get_user_with_events_by_username(db, username)
    assert user.id == 2
    assert user.username == '456'
    assert len(user.events) == 2

    e1, e2 = user.events
    assert e1.id == 1
    assert e1.title == 'Dinner'
    assert e1.start == start
    assert e1.end == end
    assert e2.id == 2
    assert e2.title == 'Weekend'

    # are the following lines not testing create_associations?
    user_events = get_users_events(db, user_id=user.id)
    assert len(user_events) == 2
    ue1, ue2 = user_events
    utils.assess_user_event_invited(ue1)
    utils.assess_user_event_admin(ue2)


def test_create_user_username_exists(db):
    user = schemas.UserCreate(username='123', firstname='Henri', lastname='Martin',
                              app_registration_token='madeup')
    refresh_token = security.create_refresh_token()
    with pytest.raises(IntegrityError):
        create_user(db, user, refresh_token)

def test_create_user_bad_user(db):
    user = schemas.UserBase(username='258', firstname='Henri', lastname='Martin')
    refresh_token = security.create_refresh_token()
    with pytest.raises(AttributeError):
        create_user(db, user, refresh_token)

def test_create_user_bad_refresh(db):
    user = schemas.UserCreate(username='258', firstname='Henri', lastname='Martin',
                              app_registration_token='madeup')
    refresh_token = 12
    with pytest.raises(ProgrammingError):
        create_user(db, user, refresh_token)

def test_create_user(db):
    user = schemas.UserCreate(username='258', firstname='Henri', lastname='Martin',
                              app_registration_token='madeup')
    refresh_token = security.create_refresh_token()
    db_user = create_user(db, user, refresh_token)
    try:
        utils.assess_user(db_user, user, refresh_token)
        new_db_user = get_user_by_username(db, user.username)
        utils.assess_user(new_db_user, user, refresh_token)
    finally:
        # undo creation
        db.delete(new_db_user)
        db.commit()

def test_update_user_id_inexistent(db):
    user = schemas.User(id=100, username='123', firstname='Antoine',
                        lastname='Dupont', created_at=datetime.now())
    res = update_user(db, user)
    assert res is None

def test_update_user_bad_user(db):
    user = schemas.UserBase(username='123', firstname='Antoine', lastname='Dupont')
    with pytest.raises(AttributeError):
        update_user(db, user)

def test_update_user(db):
    user = schemas.User(id=1, username='123456', firstname='Fabrice',
                        lastname='Dupont', created_at=datetime.now())
    res = update_user(db, user)
    assert isinstance(res, models.User)
    utils.assess_user_basics(res, user)
    new_db_user = get_user_by_username(db, user.username)
    utils.assess_user_basics(new_db_user, user)
    # for some reason, the rollback does not revert the transaction
    # so we do it manually (check that it is conftest.FAKE_USERS[1])
    user = schemas.User(id=1, username='123', firstname='Antoine',
                        lastname='Dupont', created_at=datetime.now())
    res = update_user(db, user)


def test_update_profile_picture_id_inexistent(db):
    user_id = 100
    new_pic = 'new_url'
    res = update_profile_picture(db, user_id, new_pic)
    assert res is None
    # verify that no row was altered
    users = db.execute(select(models.User)).scalars().all()
    for u in users:
        assert u.profile_picture is None

def test_update_profile_picture(db):
    user_id = 1
    new_pic = 'new_url'
    old = update_profile_picture(db, user_id, new_pic)
    assert old is None
    even_newer = 'another_url'
    old = update_profile_picture(db, user_id, even_newer)
    assert old == new_pic
    old = update_profile_picture(db, user_id, None)
    assert old == even_newer
    user = db.get(models.User, user_id)
    assert user.profile_picture is None


def test_delete_profile_picture(db):
    user_id = 1
    url = 'something'
    user = db.get(models.User, user_id)
    update_profile_picture(db, user_id, url)
    assert user.profile_picture == url
    delete_profile_picture(db, user_id)
    assert user.profile_picture is None


def test_update_refresh_token(db):
    username = '456'
    new_token = security.create_refresh_token()
    update_refresh_token(db, username, new_token)
    user = get_user_by_username(db, username)
    assert user.refresh_token.hex == new_token.hex


def test_update_app_token(db):
    user_id = 3
    new_token = 'new_app_token'
    update_user_app_token(db, user_id, new_token)
    user = db.get(models.User, user_id)
    assert user.app_registration_token == new_token
    assert datetime.utcnow() - user.app_registration_token_timestamp < timedelta(seconds=1)

def test_delete_user_tokens(db):
    user_id = 1
    user = db.get(models.User, user_id)
    assert user.refresh_token is not None
    assert user.app_registration_token is not None
    assert user.app_registration_token_timestamp is not None
    delete_user_tokens(db, user_id)
    assert user.refresh_token is None
    assert user.app_registration_token is None
    assert user.app_registration_token_timestamp is None
    update_refresh_token(db, user.username, security.create_refresh_token())
    update_user_app_token(db, user_id, f'apptoken_{user.username}')