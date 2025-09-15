from datetime import datetime, timedelta
import pytest
from sqlalchemy import select
from sqlalchemy.exc import DataError
from src.crud.events import (
    get_event_with_users,
    create_event,
    delete_event,
    update_event,
)
from src.crud.media import create_media
from src.crud.messages import create_message
from src.crud.users_events import mark_event_read
from src import models, schemas, security
from .conftest import start, end
from .utils import db
from . import utils


def test_get_event_with_users_id_wrong_type(db):
    event_id = "bad"
    with pytest.raises(DataError):
        get_event_with_users(db, event_id)


def test_get_event_with_users_id_inexistent(db):
    event_id = 100
    res = get_event_with_users(db, event_id)
    assert res is None


def test_get_event_with_users(db):
    event_id = 1
    event = get_event_with_users(db, event_id)
    assert isinstance(event, models.Event)
    assert event.title == "Dinner"
    assert event.start == start
    assert event.end == end
    assert len(event.event_users) == 2
    ue1, ue2 = event.event_users
    utils.assess_user_event_admin(ue1)
    utils.assess_user_event_invited(ue2)


def test_create_event_without_guests(db):
    user_id = 3
    title = "Test Event"
    start = datetime(2020, 3, 11)
    end = datetime(2020, 3, 12)
    event = schemas.EventCreate(
        title=title,
        start=start,
        end=end,
        public_id=security.create_refresh_token().hex,
        public_id_uuid=security.create_refresh_token(),
    )
    db_event = create_event(db, user_id, event)
    try:
        utils.assess_event(db_event, event)
        assert len(db_event.event_users) == 1
        assert db_event.event_users[0].is_organizer
        assert len(db_event.users) == 1
        assert db_event.users[0].id == 3
        assert not db_event.is_group
    finally:
        db.delete(db_event)
        db.commit()


def test_create_group(db):
    user_id = 3
    title = "Test Group"
    group = schemas.EventCreate(
        title=title,
        is_group=True,
        public_id=security.create_refresh_token().hex,
        public_id_uuid=security.create_refresh_token(),
    )
    db_group = create_event(db, user_id, group)
    try:
        utils.assess_event(db_group, group)
        assert db_group.is_group
    finally:
        db.delete(db_group)
        db.commit()


def test_create_event_with_guests(db):
    user_id = 3
    title = "Test Event"
    start = datetime(2020, 3, 11)
    end = datetime(2020, 3, 12)
    event = schemas.EventCreate(
        title=title,
        start=start,
        end=end,
        public_id=security.create_refresh_token().hex,
        public_id_uuid=security.create_refresh_token(),
    )
    db_users = db.execute(select(models.User)).scalars().all()
    event.users_ids = [u.id for u in db_users]
    db_event = create_event(db, user_id, event)
    try:
        utils.assess_event(db_event, event)
        assert len(db_event.event_users) == 4
        assert len(db_event.users) == 4
        for ue in db_event.event_users:
            if ue.user_id == user_id:
                assert ue.is_organizer
                assert ue.last_seen_info
            else:
                assert not ue.is_organizer
                assert ue.last_seen_info is None
    finally:
        delete_event(db, db_event)


def test_create_event_with_guests_and_organizers(db):
    user_id = 3
    title = "Test Event"
    start = datetime(2020, 3, 11)
    end = datetime(2020, 3, 12)
    event = schemas.EventCreate(
        title=title,
        start=start,
        end=end,
        public_id=security.create_refresh_token().hex,
        public_id_uuid=security.create_refresh_token(),
    )
    db_users = db.execute(select(models.User)).scalars().all()
    coorganizer_id = db_users[1].id
    event.users_ids = [u.id for u in db_users if u.id != coorganizer_id]
    event.organizers_ids = [coorganizer_id]
    db_event = create_event(db, user_id, event)
    try:
        utils.assess_event(db_event, event)
        assert len(db_event.event_users) == 4
        assert len(db_event.users) == 4
        for ue in db_event.event_users:
            if ue.user_id == user_id:
                assert ue.is_organizer
                assert ue.last_seen_info
            elif ue.user_id == coorganizer_id:
                assert ue.is_organizer
                assert ue.last_seen_info is None
            else:
                assert not ue.is_organizer
                assert ue.last_seen_info is None
    finally:
        delete_event(db, db_event)


def test_delete_event(db):
    """
    This test looks useless looking at delete_event,
    but actually it helped me debug problems with cascading deletes.
    Also allows to make the integration test on delete event lighter.
    """
    user_id = 3
    title = "Test Event"
    event = schemas.EventCreate(
        title=title,
        public_id=security.create_refresh_token().hex,
        public_id_uuid=security.create_refresh_token(),
    )
    db_users = db.execute(select(models.User)).scalars().all()
    event.users_ids = [u.id for u in db_users]
    db_event = create_event(db, user_id, event)
    db_event.expire_on_commit = False

    try:
        assert len(db_event.messages) == 0
        assert len(db_event.media) == 0
        assert len(db.execute(select(models.Message)).all()) == 0
        assert len(db.execute(select(models.Media)).all()) == 0
        message = schemas.MessageCreate(
            event_id=db_event.id, sent_at=datetime.now(), text="sometext"
        )
        create_message(db, message, author_id=1)
        assert len(db_event.messages) == 1
        mv = schemas.MediaVersionCreate(url="someurl", size_bytes=1024)
        m = schemas.MediaCreate(
            event_id=db_event.id,
            public_id=security.create_refresh_token(),
            media_type=models.MediaType.image,
            taken_at=datetime.now(),
            versions=[mv],
        )
        create_media(db, m, author_id=2)

        message = schemas.MessageCreate(
            event_id=db_event.id, sent_at=datetime.now(), media_id=1
        )
        create_message(db, message, author_id=2)

        assert len(db_event.messages) == 2
        assert len(db_event.media) == 1
        assert len(db.execute(select(models.Message)).unique().all()) == 2
        assert len(db.execute(select(models.Media)).unique().all()) == 1
        delete_event(db, db_event)
        assert db.get(models.Event, db_event.id) is None
        assert len(db.execute(select(models.Message)).unique().all()) == 0
        assert len(db.execute(select(models.Media)).unique().all()) == 0
    finally:
        db.delete(db_event)
        db.commit()


def test_update_event(db):
    users = {u.id: u for u in db.execute(select(models.User)).scalars().all()}

    user_id = 4
    title = "Test Event"
    start = datetime(2020, 3, 11)
    end = datetime(2020, 3, 12)
    event = schemas.EventCreate(
        title=title,
        start=start,
        end=end,
        public_id=security.create_refresh_token().hex,  # not important
        public_id_uuid=security.create_refresh_token(),
    )
    event.users_ids = [u.id for u in [users[1], users[2], users[4]]]
    db_event = create_event(db, user_id, event)
    mark_event_read(db, 2, db_event.id)
    modifier_id = 4
    new_title = "Updated Title"
    description = "somedescription"
    location = "here"
    start = datetime(2023, 9, 18)
    end = datetime(2023, 9, 19)
    new_event = schemas.EventUpdate(
        id=db_event.id,
        title=new_title,
        description=description,
        location=location,
        start=start,
        end=end,
    )
    new_event.users_ids = [u.id for u in [users[2], users[3], users[4]]]
    new_db_event, _ = update_event(db, modifier_id, new_event, db_event)
    try:
        utils.assess_event(new_db_event, new_event)
        assert new_db_event.updated_by_id == modifier_id
        assert datetime.utcnow() - new_db_event.last_updated < timedelta(seconds=1)
        assert len(new_db_event.users) == 3
        for ue in new_db_event.event_users:
            assert ue.user_id != 1
            if ue.user_id == 2:
                assert not ue.is_organizer
                assert ue.last_seen_info is not None
            if ue.user_id == 3:
                assert not ue.is_organizer
                assert ue.last_seen_info is None
            if ue.user_id == 4:
                assert ue.is_organizer
                assert ue.last_seen_info
                assert ue.invitation_reply
    finally:
        delete_event(db, new_db_event)


def test_update_event_with_organizers(db):
    users = {u.id: u for u in db.execute(select(models.User)).scalars().all()}

    user_id = 4
    title = "Test Event"
    start = datetime(2020, 3, 11)
    end = datetime(2020, 3, 12)
    event = schemas.EventCreate(
        title=title,
        start=start,
        end=end,
        public_id=security.create_refresh_token().hex,  # not important
        public_id_uuid=security.create_refresh_token(),
    )
    event.users_ids = [u.id for u in [users[1], users[2], users[4]]]
    db_event = create_event(db, user_id, event)
    modifier_id = 4
    new_title = "Updated Title"
    description = "somedescription"
    location = "here"
    start = datetime(2023, 9, 18)
    end = datetime(2023, 9, 19)
    new_event = schemas.EventUpdate(
        id=db_event.id,
        title=new_title,
        description=description,
        location=location,
        start=start,
        end=end,
    )
    new_event.users_ids = [u.id for u in [users[3]]]
    new_event.organizers_ids = [u.id for u in [users[2], users[4]]]
    new_db_event, _ = update_event(db, modifier_id, new_event, db_event)
    try:
        utils.assess_event(new_db_event, new_event)
        assert new_db_event.updated_by_id == modifier_id
        assert datetime.utcnow() - new_db_event.last_updated < timedelta(seconds=1)
        assert len(new_db_event.users) == 3
        for ue in new_db_event.event_users:
            assert ue.user_id != 1
            if ue.user_id == 2:
                assert ue.is_organizer
                assert ue.last_seen_info is None
            if ue.user_id == 3:
                assert not ue.is_organizer
                assert ue.last_seen_info is None
            if ue.user_id == 4:
                assert ue.is_organizer
                assert ue.last_seen_info
                assert ue.invitation_reply
    finally:
        delete_event(db, new_db_event)
