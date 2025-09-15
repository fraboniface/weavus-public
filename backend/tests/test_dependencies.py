from datetime import datetime, timedelta, UTC
from fastapi import HTTPException
import pytest
from sqlalchemy.exc import DataError
from src import models, schemas, security
from src.dependencies import (
    check_event_dates,
    get_current_user,
    event_exists,
    user_has_access_rights,
    user_has_admin_rights,
)
from .utils import db


@pytest.mark.asyncio
async def test_get_current_user_no_token():
    with pytest.raises(HTTPException) as e:
        await get_current_user(None)
    assert e.value.status_code == 401


@pytest.mark.asyncio
async def test_get_current_user_malformed_token():
    token = "badtoken"
    with pytest.raises(HTTPException) as e:
        await get_current_user(token)
    assert e.value.status_code == 401


@pytest.mark.asyncio
async def test_get_current_user_expired_token():
    username = "123"  # exists in db
    expire = datetime(2020, 3, 11)
    to_encode = {"sub": username, "exp": expire}
    token = security.encode_token(to_encode)
    with pytest.raises(HTTPException) as e:
        await get_current_user(token)
    assert e.value.status_code == 401


@pytest.mark.asyncio
async def test_get_current_user_wrong_username(db):
    username = "doesnotexist"
    expire = datetime.now(UTC) + timedelta(days=1)
    to_encode = {"sub": username, "exp": expire}
    token = security.encode_token(to_encode)
    with pytest.raises(HTTPException) as e:
        await get_current_user(token, db)
    assert e.value.status_code == 401


@pytest.mark.asyncio
async def test_get_current_user(db):
    username = "123"  # exists in db
    expire = datetime.now(UTC) + timedelta(days=1)
    to_encode = {"sub": username, "exp": expire}
    token = security.encode_token(to_encode)
    user = await get_current_user(token, db)
    assert isinstance(user, schemas.User)
    assert user.username == username


@pytest.mark.asyncio
async def test_event_exists_id_string(db):
    event_id = "stringinsteadofint"
    with pytest.raises(DataError) as e:
        await event_exists(db, event_id)


@pytest.mark.asyncio
async def test_event_exists_id_negative(db):
    event_id = -7
    with pytest.raises(HTTPException) as e:
        await event_exists(db, event_id)
    assert e.value.status_code == 404


@pytest.mark.asyncio
async def test_event_exists_id_does_not_exist(db):
    event_id = 100
    with pytest.raises(HTTPException) as e:
        await event_exists(db, event_id)
    assert e.value.status_code == 404


@pytest.mark.asyncio
async def test_event_exists_without_users(db):
    event_id = 3  # exists in db
    event = await event_exists(db, event_id, load_users=False)
    assert isinstance(event, models.Event)
    assert event.id == event_id
    assert "event_users" not in vars(event)


@pytest.mark.asyncio
async def test_event_exists_with_users(db):
    event_id = 3  # exists in db
    event = await event_exists(db, event_id, load_users=True)
    assert isinstance(event, models.Event)
    assert event.id == event_id
    assert "event_users" in vars(event)


def test_check_event_dates_wrong_type():
    event = "notanevent"
    with pytest.raises(AttributeError) as e:
        check_event_dates(event)


def test_check_event_dates_start_is_none():
    event = schemas.EventBase(title="title", start=None, end=datetime.now())
    assert check_event_dates(event) is None


def test_check_event_dates_end_is_none():
    event = schemas.EventBase(title="title", start=datetime.now(), end=None)
    assert check_event_dates(event) is None


def test_check_event_dates_end_before_start():
    start = datetime.now()
    end = start - timedelta(seconds=1)
    event = schemas.EventBase(title="title", start=start, end=end)
    with pytest.raises(HTTPException) as e:
        check_event_dates(event)
    assert e.value.status_code == 400


def test_check_event_dates():
    start = datetime.now()
    end = start + timedelta(seconds=1)
    event = schemas.EventBase(title="title", start=start, end=end)
    assert check_event_dates(event) is None


@pytest.mark.asyncio
async def test_user_has_access_rights_user_id_string(db):
    user_id = "notanint"
    event_id = 1
    with pytest.raises(HTTPException) as e:
        await user_has_access_rights(db, user_id, event_id)
    assert e.value.status_code == 400


@pytest.mark.asyncio
async def test_user_has_access_rights_user_id_invalid(db):
    user_id = 100
    event_id = 1
    with pytest.raises(HTTPException) as e:
        await user_has_access_rights(db, user_id, event_id)
    assert e.value.status_code == 403


@pytest.mark.asyncio
async def test_user_has_access_rights_event_id_string(db):
    user_id = 1
    event_id = "notanint"
    with pytest.raises(HTTPException) as e:
        await user_has_access_rights(db, user_id, event_id)
    assert e.value.status_code == 400


@pytest.mark.asyncio
async def test_user_has_access_rights_event_id_invalid(db):
    user_id = 1
    event_id = 100
    with pytest.raises(HTTPException) as e:
        await user_has_access_rights(db, user_id, event_id)
    assert e.value.status_code == 403


@pytest.mark.asyncio
async def test_user_has_access_rights_no_access(db):
    # both exist but no corresponding user_event
    user_id = 2
    event_id = 3
    with pytest.raises(HTTPException) as e:
        await user_has_access_rights(db, user_id, event_id)
    assert e.value.status_code == 403


@pytest.mark.asyncio
async def test_user_has_access_rights(db):
    # both exist and a corresponding user_event too
    user_id = 2
    event_id = 1
    user_event = await user_has_access_rights(db, user_id, event_id)
    assert isinstance(user_event, models.UserEvent)


@pytest.mark.asyncio
async def test_user_has_admin_rights_not_admin(db):
    # both exist and a corresponding user_event with is_organizer=False
    user_id = 2
    event_id = 1
    with pytest.raises(HTTPException) as e:
        await user_has_admin_rights(db, user_id, event_id)
    assert e.value.status_code == 403


@pytest.mark.asyncio
async def test_user_has_admin_rights(db):
    # both exist and a corresponding user_event with is_organizer=True
    user_id = 1
    event_id = 1
    res = await user_has_admin_rights(db, user_id, event_id)
    assert res is None
