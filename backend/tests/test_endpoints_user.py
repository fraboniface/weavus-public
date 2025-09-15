from datetime import datetime
from fastapi.testclient import TestClient
import pytest

from src import schemas, security
from src.crud.users import get_user_by_username
from src.main import app
from src.dependencies import get_cache
from . import utils
from .utils import db, RedisMock

client = TestClient(app)


def test_login_bad_otp1():
    data = {"username": "123", "otp": "notcorrect", "app_registration_token": "token"}
    response = client.post("/login", json=data)
    assert response.status_code == 401


def test_login_bad_otp2():
    data = {"username": "0000", "otp": "1234", "app_registration_token": "token"}
    response = client.post("/login", json=data)
    assert response.status_code == 401


def test_login_otp_special():
    username = "0000"
    data = {"username": username, "otp": "543210", "app_registration_token": "token"}
    response = client.post("/login", json=data)
    assert response.status_code == 200
    assert not response.json()["user_exists"]
    # utils.assess_auth_response(response, username)


def test_refresh_bad_username():
    username = "idontexist"
    token = "token"
    data = {"username": username, "refresh_token": token}
    response = client.post("/refresh", json=data)
    assert response.status_code == 401


def test_refresh_bad_token():
    username = "123"
    token = "notright"
    data = {"username": username, "refresh_token": token}
    response = client.post("/refresh", json=data)
    assert response.status_code == 401


def test_refresh_mismatch(db):
    username = "123"
    user2 = get_user_by_username(db, "456")
    data = {"username": username, "refresh_token": str(user2.refresh_token)}
    response = client.post("/refresh", json=data)
    assert response.status_code == 401


def test_refresh(db):
    username = "123"
    user = get_user_by_username(db, username)
    data = {"username": username, "refresh_token": str(user.refresh_token)}
    response = client.post("/refresh", json=data)
    utils.assess_auth_response(response, username)


@pytest.mark.asyncio
async def test_double_refresh_nocache_error(db):
    app.dependency_overrides[get_cache] = lambda: None
    username = "123"
    user = get_user_by_username(db, username)
    data = {"username": username, "refresh_token": str(user.refresh_token)}
    response1 = client.post("/refresh", json=data)
    response2 = client.post("/refresh", json=data)
    assert response1.status_code == 200
    assert response2.status_code == 401


@pytest.mark.asyncio
async def test_double_refresh_cache_prevents_interference(db):
    redis_mock = RedisMock()
    app.dependency_overrides[get_cache] = lambda: redis_mock
    username = "123"
    user = get_user_by_username(db, username)
    data = {"username": username, "refresh_token": str(user.refresh_token)}
    response1 = client.post("/refresh", json=data)
    response2 = client.post("/refresh", json=data)
    assert response1.status_code == 200
    assert response2.status_code == 200
    assert response2.json() == response1.json()


def test_register_username_exists():
    data = {
        "username": "123",
        "firstname": "Henri",
        "lastname": "Martin",
        "password": "1234",
        "app_registration_token": "sometoken",
    }
    response = client.post("/register", json=data)
    assert response.status_code == 400


def test_register():
    data = {
        "username": "258",
        "firstname": "Henri",
        "lastname": "Martin",
        "password": "1234",
        "app_registration_token": "sometoken",
    }
    response = client.post("/register", json=data)
    utils.assess_auth_response(response, data["username"], 201)


def test_put_user_no_access_token():
    data = {
        "username": "456",
        "firstname": "Henri",
        "lastname": "Martin",
    }
    response = client.put("/user", json=data)
    assert response.status_code == 401


def test_put_user_bad_access_token():
    data = {
        "username": "456",
        "firstname": "Henri",
        "lastname": "Martin",
    }
    token = "randomtoken"
    response = client.put("/user", headers={"Bearer": token}, json=data)
    assert response.status_code == 401


def test_put_user_token_expired():
    data = {
        "username": "456",
        "firstname": "Henri",
        "lastname": "Martin",
    }
    token = security.encode_token({"sub": "456", "exp": datetime(2023, 1, 1)})
    response = client.put("/user", headers={"Bearer": token}, json=data)
    assert response.status_code == 401


def test_put_user_username_taken(db):
    username = "789"
    data = {
        "username": username,
        "firstname": "Henri",
        "lastname": "Martin",
    }
    token = security.create_access_token(username)
    response = client.put("/user", headers={"Bearer": token}, json=data)
    assert response.status_code == 401


def test_put_user_username_taken_bad_token(db):
    data = {
        "username": "123",
        "firstname": "Henri",
        "lastname": "Martin",
    }
    token = security.create_access_token("789")
    response = client.put(
        "/user", headers={"Authorization": f"Bearer {token}"}, json=data
    )
    assert response.status_code == 403


def test_put_user(db):
    data = {
        "username": "147",
        "firstname": "Herbet",
        "lastname": "Ducros",
    }
    token = security.create_access_token("147")
    response = client.put(
        "/user", headers={"Authorization": f"Bearer {token}"}, json=data
    )
    assert response.status_code == 200
    redata = response.json()
    for k, v in data.items():
        assert redata[k] == v
    assert redata["id"] == 4


def test_search_users(db):
    username1 = "123"
    username2 = "789"
    names = ["somename", username1, username2, "someothername"]
    data = [{"username": name} for name in names]
    token = security.create_access_token("456")
    response = client.post(
        "/search-users", headers={"Authorization": f"Bearer {token}"}, json=data
    )
    assert response.status_code == 200
    redata = response.json()
    assert len(redata) == 2
    redata = {u["username"]: schemas.User(**u) for u in redata}
    assert username1 in redata
    redata[username1].id == 1
    assert username2 in redata
    redata[username2].id == 3
    user1 = get_user_by_username(db, username1)
    user2 = get_user_by_username(db, username2)
    utils.assess_user_basics(redata[username1], user1)
    utils.assess_user_basics(redata[username2], user2)
