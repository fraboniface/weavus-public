from fastapi.testclient import TestClient
from src import models, schemas, security
from src.main import app
from .utils import db


client = TestClient(app)

# reduced test coverage for now, as most endpoints are trivial combinations of already tested functions


def test_post_poll_no_access():
    data = {"title": "My Poll", "event_id": "2"}
    token = security.create_access_token("789")
    response = client.post(
        "/poll", headers={"Authorization": f"Bearer {token}"}, json=data
    )
    assert response.status_code == 403


def test_post_poll():
    data = {"title": "My Poll", "event_id": "2"}
    token = security.create_access_token("123")
    response = client.post(
        "/poll", headers={"Authorization": f"Bearer {token}"}, json=data
    )
    assert response.status_code == 201
    poll = schemas.Poll(**response.json())
    assert poll.title == data["title"]
    assert poll.event_id == int(data["event_id"])


def test_create_option_bad_poll():
    data = {"name": "My option", "poll_id": "100"}
    token = security.create_access_token("123")
    response = client.post(
        "/poll/option", headers={"Authorization": f"Bearer {token}"}, json=data
    )
    assert response.status_code == 404


def test_create_option_no_currency():
    data = {"name": "My option", "poll_id": "1", "price": "5.0"}
    token = security.create_access_token("123")
    response = client.post(
        "/poll/option", headers={"Authorization": f"Bearer {token}"}, json=data
    )
    assert response.status_code == 422


def test_create_option():
    data = {"title": "My Poll", "event_id": "1"}
    token = security.create_access_token("123")
    response = client.post(
        "/poll", headers={"Authorization": f"Bearer {token}"}, json=data
    )
    poll = schemas.Poll(**response.json())
    data = {
        "name": "My option",
        "poll_id": f"{poll.id}",
        "price": "5.0",
        "currency": "EUR",
    }
    response = client.post(
        "/poll/option", headers={"Authorization": f"Bearer {token}"}, json=data
    )
    assert response.status_code == 201


def test_delete_option():
    data = {"title": "My Poll", "event_id": "1"}
    token = security.create_access_token("123")
    response = client.post(
        "/poll", headers={"Authorization": f"Bearer {token}"}, json=data
    )
    poll = schemas.Poll(**response.json())
    data = {
        "name": "My option",
        "poll_id": f"{poll.id}",
        "price": "5.0",
        "currency": "EUR",
    }
    response = client.post(
        "/poll/option", headers={"Authorization": f"Bearer {token}"}, json=data
    )
    assert response.status_code == 201
    op = schemas.PollOption(**response.json())
    response = client.delete(
        f"/poll/option/{op.id}", headers={"Authorization": f"Bearer {token}"}
    )
    assert response.status_code == 204


def test_create_vote_multiple_choice(db):
    user_id = 1
    data = {
        "title": "My Poll",
        "event_id": "2",
        "options": [{"name": "Option 1"}, {"name": "Option 2"}, {"name": "Option 3"}],
    }
    token = security.create_access_token("123")
    response = client.post(
        "/poll", headers={"Authorization": f"Bearer {token}"}, json=data
    )
    poll = schemas.Poll(**response.json())
    option_ids = [o.id for o in poll.options]
    vote = {
        "user_id": f"{user_id}",
        "option_id": f"{option_ids[0]}",
        "poll_id": f"{poll.id}",
    }
    response = client.post(
        "/vote", headers={"Authorization": f"Bearer {token}"}, json=vote
    )
    db_poll = db.get(models.Poll, poll.id)
    for option in db_poll.options:
        if option.id == option_ids[0]:
            assert len(option.votes) == 1
        else:
            assert len(option.votes) == 0

    vote = {
        "user_id": f"{user_id}",
        "option_id": f"{option_ids[1]}",
        "poll_id": f"{poll.id}",
    }
    response = client.post(
        "/vote", headers={"Authorization": f"Bearer {token}"}, json=vote
    )
    db.refresh(db_poll)
    for option in db_poll.options:
        if option.id in option_ids[:2]:
            assert len(option.votes) == 1
        else:
            assert len(option.votes) == 0


def test_create_vote_single_choice(db):
    user_id = 1
    data = {
        "title": "My Poll",
        "event_id": "2",
        "multiple_choice": "False",
        "options": [{"name": "Option 1"}, {"name": "Option 2"}, {"name": "Option 3"}],
    }
    token = security.create_access_token("123")
    response = client.post(
        "/poll", headers={"Authorization": f"Bearer {token}"}, json=data
    )
    poll = schemas.Poll(**response.json())
    oid = poll.options[0].id
    vote = {"user_id": f"{user_id}", "option_id": f"{oid}", "poll_id": f"{poll.id}"}
    response = client.post(
        "/vote", headers={"Authorization": f"Bearer {token}"}, json=vote
    )
    db_poll = db.get(models.Poll, poll.id)
    for option in db_poll.options:
        if option.id == oid:
            assert len(option.votes) == 1
        else:
            assert len(option.votes) == 0

    oid = poll.options[1].id
    vote = {"user_id": f"{user_id}", "option_id": f"{oid}", "poll_id": f"{poll.id}"}
    response = client.post(
        "/vote", headers={"Authorization": f"Bearer {token}"}, json=vote
    )
    db.refresh(db_poll)
    for option in db_poll.options:
        if option.id == oid:
            assert len(option.votes) == 1
        else:
            assert len(option.votes) == 0


def test_delete_vote(db):
    user_id = 1
    data = {
        "title": "My Poll",
        "event_id": "1",
        "options": [{"name": "Option 1"}, {"name": "Option 2"}, {"name": "Option 3"}],
    }
    token = security.create_access_token("123")
    response = client.post(
        "/poll", headers={"Authorization": f"Bearer {token}"}, json=data
    )
    poll = schemas.Poll(**response.json())
    option_ids = [o.id for o in poll.options]
    vote = {
        "user_id": f"{user_id}",
        "option_id": f"{option_ids[0]}",
        "poll_id": f"{poll.id}",
    }
    response = client.post(
        "/vote", headers={"Authorization": f"Bearer {token}"}, json=vote
    )
    assert response.status_code == 200
    response = client.delete(
        "/vote",
        headers={"Authorization": f"Bearer {token}"},
        params={"user_id": user_id, "option_id": option_ids[0]},
    )
    assert response.status_code == 204
