from jose import jwt
import pytest
from src import schemas
from src.security import *
from src.crud import update_refresh_token
from src.config import settings
from .utils import db


def test_create_access_token_username_none():
    username = None
    with pytest.raises(AssertionError):
        create_access_token(username)

def test_create_access_token_username_empty():
    username = ''
    with pytest.raises(AssertionError):
        create_access_token(username)
    
def test_create_access_token_timedelta_wrong_type():
    username = '1234'
    delta = 12
    with pytest.raises(AttributeError):
        create_access_token(username, expires_delta=delta)
    
def test_create_access_token_timedelta_negative():
    username = '1234'
    delta = timedelta(seconds=-1)
    with pytest.raises(AssertionError):
        create_access_token(username, expires_delta=delta)

def test_create_access_token_without_timedelta():
    username = '1234'
    token = create_access_token(username)
    payload = jwt.decode(token, settings.authjwt_secret_key, algorithms=[settings.algorithm])
    expires = datetime.now() + timedelta(days=settings.access_token_expires_days, minutes=settings.access_token_expires_minutes)
    assert payload.get('sub') == username
    assert abs(payload.get('exp') - expires.timestamp()) < 1

def test_create_access_token_with_timedelta():
    username = '1234'
    delta = timedelta(days=1)
    token = create_access_token(username, expires_delta=delta)
    payload = jwt.decode(token, settings.authjwt_secret_key, algorithms=[settings.algorithm])
    expires = datetime.now() + delta
    assert payload.get('sub') == username
    assert abs(payload.get('exp') - expires.timestamp()) < 1


@pytest.mark.asyncio
async def test_validate_refresh_token_bad_token(db):
    token = str(create_refresh_token())
    username = '456'
    update_refresh_token(db, username, token)
    last = 'a' if token[-1] != 'a' else 'b'
    wrong_token = 'badtoken' #''.join([c for c in token[:-1]] + [last])
    user_refresh = schemas.UserRefresh(username=username, refresh_token=wrong_token)
    with pytest.raises(HTTPException) as excinfo:
        await validate_refresh_token(db, user_refresh)
    assert excinfo.value.status_code == 401

@pytest.mark.asyncio
async def test_validate_refresh_token_user_does_not_exist(db):
    token = str(create_refresh_token())
    username = 'icertainlydontexist'
    update_refresh_token(db, username, token)
    user_refresh = schemas.UserRefresh(username=username, refresh_token=token)
    with pytest.raises(HTTPException) as excinfo:
        await validate_refresh_token(db, user_refresh)
    assert excinfo.value.status_code == 401

@pytest.mark.asyncio
async def test_validate_refresh_token(db):
    token = str(create_refresh_token())
    username = '456'
    user_refresh = schemas.UserRefresh(username=username, refresh_token=token)
    update_refresh_token(db, username, token)
    res = await validate_refresh_token(db, user_refresh)
    assert res is None
