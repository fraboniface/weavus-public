import base64
from datetime import datetime
from fastapi.testclient import TestClient
from src import schemas, security
from src.crud.events import get_event
from src.main import app
from .utils import db


client = TestClient(app)

# we won't test again get_current_user here
# as it's tested as a unit in integration tests in other files
# in other words, we assume the user has a valid access token


def test_get_event_inexistent():
    event_id = 5
    token = security.create_access_token("123")
    response = client.post(
        "/get-event",
        headers={"Authorization": f"Bearer {token}"},
        json={"event_id": event_id},
    )
    assert response.status_code == 404


def test_get_event_no_access():
    event_id = 2
    token = security.create_access_token("789")
    response = client.get(
        f"/event/{event_id}",
        headers={"Authorization": f"Bearer {token}"},
    )
    assert response.status_code == 403


def test_get_event():
    event_id = 2
    token = security.create_access_token("123")

    response = client.get(
        f"/event/{event_id}",
        headers={"Authorization": f"Bearer {token}"},
    )
    assert response.status_code == 200
    event = schemas.Event(**response.json())
    assert event.id == event_id
    assert len(event.users) == 2
    for ue in event.event_users:
        if ue.user_id == 1:
            assert not ue.is_organizer
        elif ue.user_id == 2:
            assert ue.is_organizer
        else:
            Exception(f"user id {ue.user_id} should not be here")


def test_get_event_by_public_id_invalid():
    public_id = "notvalid"
    token = security.create_access_token("123")
    response = client.get(
        f"/events/{public_id}",
        headers={"Authorization": f"Bearer {token}"},
    )
    assert response.status_code == 400


def test_get_event_by_public_id_inexistent():
    public_id = security.create_refresh_token()
    url_id = base64.urlsafe_b64encode(public_id.bytes).decode()
    token = security.create_access_token("123")
    response = client.get(
        f"/events/{url_id}",
        headers={"Authorization": f"Bearer {token}"},
    )
    assert response.status_code == 404


def test_get_event_by_public_id(db):
    event_id = 1
    db_event = get_event(db, event_id)
    public_id = db_event.public_id_uuid
    url_id = base64.urlsafe_b64encode(public_id.bytes).decode()
    token = security.create_access_token("789")
    response = client.get(
        f"/events/{url_id}",
        headers={"Authorization": f"Bearer {token}"},
    )
    assert response.status_code == 200
    event = schemas.Event(**response.json())
    assert event.id == event_id


def test_post_event_bad_dates():
    start = datetime(2024, 12, 25)
    end = datetime(2024, 12, 23)
    data = {
        "title": "My Event",
        "start": str(start),
        "end": str(end),
        "public_id": "mypublicid",
        "currency": "EUR",
    }
    token = security.create_access_token("123")
    response = client.post(
        "/event", headers={"Authorization": f"Bearer {token}"}, json=data
    )
    assert response.status_code == 400


def test_post_event():
    token = security.create_access_token("123")
    names = ["123", "456", "789"]
    data = [{"username": name} for name in names]
    response = client.post(
        "/search-users", headers={"Authorization": f"Bearer {token}"}, json=data
    )
    users = {u["id"]: schemas.User(**u) for u in response.json()}

    title = "My Event"
    start = datetime(2024, 12, 23)
    end = datetime(2024, 12, 25)
    public_id = "mypublicid"
    data = {
        "title": title,
        "start": str(start),
        "end": str(end),
        "public_id": public_id,
        "public_id_uuid": security.create_refresh_token().hex,
        "users_ids": list(users.keys()),
    }
    response = client.post(
        "/event", headers={"Authorization": f"Bearer {token}"}, json=data
    )
    try:
        assert response.status_code == 201
        event = schemas.Event(**response.json())
        assert event.title == title
        assert event.start == start
        assert event.end == end
        assert event.public_id == public_id
        for uid in event.users_ids:
            assert uid in data["users_ids"]
    finally:
        client.delete(
            f"/events/{event.id}", headers={"Authorization": f"Bearer {token}"}
        )


def test_put_event_bad_dates():
    start = datetime(2024, 12, 25)
    end = datetime(2024, 12, 23)
    data = {
        "id": 3,
        "title": "Mega new title",
        "start": str(start),
        "end": str(end),
    }
    token = security.create_access_token("123")
    response = client.put(
        "/event", headers={"Authorization": f"Bearer {token}"}, json=data
    )
    assert response.status_code == 400


def test_put_event_not_admin():
    start = datetime(2024, 12, 23)
    end = datetime(2024, 12, 25)
    data = {
        "id": 3,
        "title": "Mega new title",
        "start": str(start),
        "end": str(end),
    }
    token = security.create_access_token("456")
    response = client.put(
        "/event", headers={"Authorization": f"Bearer {token}"}, json=data
    )
    assert response.status_code == 403


def test_put_event(db):
    current_user = "123"
    event_id = 3
    token = security.create_access_token(current_user)
    response = client.get(
        f"/event/{event_id}",
        headers={"Authorization": f"Bearer {token}"},
    )
    event = schemas.Event(**response.json())
    assert len(event.users) == 1

    names = ["123", "789"]
    data = [{"username": name} for name in names]
    response = client.post(
        "/search-users", headers={"Authorization": f"Bearer {token}"}, json=data
    )
    users = {u["id"]: schemas.User(**u) for u in response.json()}

    start = datetime(2024, 12, 23)
    end = datetime(2024, 12, 25)
    data = {
        "id": event_id,
        "title": "Mega new title",
        "start": str(start),
        "end": str(end),
        "users_ids": list(users.keys()),
    }
    response = client.put(
        "/event", headers={"Authorization": f"Bearer {token}"}, json=data
    )
    assert response.status_code == 200
    event = schemas.Event(**response.json())
    assert event.id == event_id
    assert event.title == data["title"]
    assert event.start == start
    assert event.end == end
    for uid in event.users_ids:
        assert uid in data["users_ids"]


# The fact that we use a body in this endpoint despite it expecting a HTTP DELETE request makes it hard to test
# as client.delete does not have a json parameter


def test_delete_event_inexistent():
    event_id = 5
    token = security.create_access_token("123")
    response = client.delete(
        f"/event/{event_id}",
        headers={"Authorization": f"Bearer {token}"},
    )
    assert response.status_code == 404


def test_delete_event_not_admin():
    event_id = 3
    token = security.create_access_token("456")
    response = client.delete(
        f"/event/{event_id}",
        headers={"Authorization": f"Bearer {token}"},
    )
    assert response.status_code == 403


def test_delete_event(db):
    data = {
        "title": "sometitle",
        "public_id": "mypublicid",
        "public_id_uuid": security.create_refresh_token().hex,
    }
    token = security.create_access_token("789")
    response = client.post(
        "/event", headers={"Authorization": f"Bearer {token}"}, json=data
    )
    assert response.status_code == 201
    event_id = response.json()["id"]
    assert get_event(db, event_id) is not None
    response = client.delete(
        f"/event/{event_id}",
        headers={"Authorization": f"Bearer {token}"},
    )
    assert response.status_code == 204
    assert get_event(db, event_id) is None
