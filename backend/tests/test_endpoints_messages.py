from datetime import datetime, timedelta
from fastapi.testclient import TestClient
from src import enums, models, schemas, security
from src.crud.messages import get_message
from src.crud.media import create_media
from src.main import app
from .utils import db, make_media


client = TestClient(app)


def test_post_message_event_inexistent():
    data = {
        "event_id": 5,
        "sent_at": str(datetime.now()),
        "text": "yes",
    }
    token = security.create_access_token("123")
    response = client.post(
        "/message", headers={"Authorization": f"Bearer {token}"}, json=data
    )
    assert response.status_code == 404


def test_post_message_event_no_content():
    data = {"event_id": 1, "sent_at": str(datetime.now()), "media_id": None}
    token = security.create_access_token("123")
    response = client.post(
        "/message", headers={"Authorization": f"Bearer {token}"}, json=data
    )
    assert response.status_code == 400


def test_post_message_event_no_access():
    data = {
        "event_id": 2,
        "sent_at": str(datetime.now()),
        "text": "yes",
    }
    token = security.create_access_token("789")
    response = client.post(
        "/message", headers={"Authorization": f"Bearer {token}"}, json=data
    )
    assert response.status_code == 403


def test_post_message_event_media_inexistent():
    data = {"event_id": 2, "sent_at": str(datetime.now()), "media_id": 100}
    token = security.create_access_token("123")
    response = client.post(
        "/message", headers={"Authorization": f"Bearer {token}"}, json=data
    )
    assert response.status_code == 400


def test_post_message():
    event_id = 3
    text = "hey how are you?"
    data = {"event_id": event_id, "sent_at": str(datetime.now()), "text": text}
    token = security.create_access_token("123")
    response = client.post(
        "/message", headers={"Authorization": f"Bearer {token}"}, json=data
    )
    assert response.status_code == 201
    m = schemas.Message(**response.json())
    assert m.event_id == event_id
    assert m.author_id == 1
    assert m.text == text
    assert m.message_type == enums.MessageType.TEXT
    assert datetime.utcnow() - m.sent_at < timedelta(milliseconds=500)
    assert datetime.utcnow() - m.saved_at < timedelta(milliseconds=500)


def test_delete_message_not_author(db):
    event_id = 1
    text = "hey how are you?"
    data = {"event_id": event_id, "sent_at": str(datetime.now()), "text": text}
    token = security.create_access_token("123")
    response = client.post(
        "/message", headers={"Authorization": f"Bearer {token}"}, json=data
    )
    assert response.status_code == 201
    m = schemas.Message(**response.json())
    token = security.create_access_token("456")
    response = client.delete(
        f"/message/{m.id}",
        headers={"Authorization": f"Bearer {token}"},
    )
    assert response.status_code == 403


def test_delete_message_old(db):
    event_id = 1
    text = "hey how are you?"
    data = {"event_id": event_id, "sent_at": str(datetime.now()), "text": text}
    token = security.create_access_token("123")
    response = client.post(
        "/message", headers={"Authorization": f"Bearer {token}"}, json=data
    )
    assert response.status_code == 201
    m = schemas.Message(**response.json())
    response = client.delete(
        f"/message/{m.id}",
        headers={"Authorization": f"Bearer {token}"},
    )
    db_message = get_message(db, m.id)
    try:
        assert response.status_code == 204
        assert db_message.text == ""
        assert db_message.message_type == enums.MessageType.DELETED
    finally:
        db.delete(db_message)
        db.commit()


def test_delete_message(db):
    event_id = 1
    text = "hey how are you?"
    data = {"event_id": event_id, "sent_at": str(datetime.now()), "text": text}
    token = security.create_access_token("123")
    response = client.post(
        "/message", headers={"Authorization": f"Bearer {token}"}, json=data
    )
    assert response.status_code == 201
    m = schemas.Message(**response.json())
    response = client.delete(
        f"/message/{m.id}",
        headers={"Authorization": f"Bearer {token}"},
    )
    db_message = get_message(db, m.id)
    try:
        assert response.status_code == 204
        assert db_message.text == ""
        assert db_message.message_type == enums.MessageType.DELETED
    finally:
        db.delete(db_message)
        db.commit()


def test_delete_message_with_media(db):
    event_id = 1
    author_id = 1
    m = make_media(event_id)
    db_media = create_media(db, m, author_id)
    data = {
        "event_id": event_id,
        "sent_at": str(datetime.now()),
        "media_id": db_media.id,
    }
    token = security.create_access_token("123")
    response = client.post(
        "/message", headers={"Authorization": f"Bearer {token}"}, json=data
    )
    assert response.status_code == 201
    m = schemas.Message(**response.json())
    response = client.delete(
        f"/message/{m.id}",
        headers={"Authorization": f"Bearer {token}"},
    )
    db_message = get_message(db, m.id)
    try:
        assert response.status_code == 204
        assert db_message.media_id is None
        assert db_message.message_type == enums.MessageType.DELETED
        response = client.get(
            f"/media/{db_media.id}",
            headers={"Authorization": f"Bearer {token}"},
        )
        assert response.status_code == 404
    finally:
        db.delete(db_message)
        db.delete(db_media)
        db.commit()


def test_add_reaction_too_long(db):
    event_id = 1
    user_id = 1
    text = "hey how are you?"
    data = {"event_id": event_id, "sent_at": str(datetime.now()), "text": text}
    token = security.create_access_token("123")
    response = client.post(
        "/message", headers={"Authorization": f"Bearer {token}"}, json=data
    )
    try:
        assert response.status_code == 201
        m = schemas.Message(**response.json())
        data = {"user_id": user_id, "message_id": m.id, "emoji": "notok"}
        response = client.post(
            "/message/add-reaction",
            headers={"Authorization": f"Bearer {token}"},
            json=data,
        )
        assert response.status_code == 422
    finally:
        m = get_message(db, m.id)
        db.delete(m)
        db.commit()


def test_add_reaction_no_access(db):
    event_id = 1
    text = "hey how are you?"
    data = {"event_id": event_id, "sent_at": str(datetime.now()), "text": text}
    token = security.create_access_token("123")
    response = client.post(
        "/message", headers={"Authorization": f"Bearer {token}"}, json=data
    )
    assert response.status_code == 201
    m = schemas.Message(**response.json())
    token = security.create_access_token("789")
    data = {"message_id": m.id, "emoji": "🍇"}
    response = client.post(
        "/message/add-reaction",
        headers={"Authorization": f"Bearer {token}"},
        json=data,
    )
    try:
        assert response.status_code == 403
    finally:
        m = get_message(db, m.id)
        db.delete(m)
        db.commit()


def test_add_reaction(db):
    event_id = 1
    text = "hey how are you?"
    data = {"event_id": event_id, "sent_at": str(datetime.now()), "text": text}
    token = security.create_access_token("123")
    response = client.post(
        "/message", headers={"Authorization": f"Bearer {token}"}, json=data
    )
    assert response.status_code == 201
    m = schemas.Message(**response.json())
    token = security.create_access_token("456")
    data = {"message_id": m.id, "emoji": "🍇"}
    client.post(
        "/message/add-reaction",
        headers={"Authorization": f"Bearer {token}"},
        json=data,
    )
    try:
        assert response.status_code == 201
        db_message = db.get(models.Message, m.id)
        assert len(db_message.reactions) == 1
        r = db_message.reactions[0]
        assert r.user_id == 2
        assert r.emoji == "🍇"
    finally:
        m = get_message(db, m.id)
        db.delete(m)
        db.commit()


def test_delete_reaction(db):
    event_id = 1
    text = "hey how are you?"
    data = {"event_id": event_id, "sent_at": str(datetime.now()), "text": text}
    token = security.create_access_token("123")
    response = client.post(
        "/message", headers={"Authorization": f"Bearer {token}"}, json=data
    )
    assert response.status_code == 201
    m = schemas.Message(**response.json())
    token = security.create_access_token("456")
    data = {"message_id": m.id, "emoji": "🍇"}
    response = client.post(
        "/message/add-reaction",
        headers={"Authorization": f"Bearer {token}"},
        json=data,
    )
    assert response.status_code == 201
    token = security.create_access_token("123")
    data = {"message_id": m.id, "emoji": "🍌"}
    response = client.post(
        "/message/add-reaction",
        headers={"Authorization": f"Bearer {token}"},
        json=data,
    )
    assert response.status_code == 201
    db_message = db.get(models.Message, m.id)
    assert len(db_message.reactions) == 2
    response = client.post(
        "/message/delete-reaction",
        headers={"Authorization": f"Bearer {token}"},
        json={"message_id": m.id},
    )
    assert response.status_code == 204
    db.refresh(db_message)
    assert len(db_message.reactions) == 1
    assert db_message.reactions[0].user_id == 2
    token = security.create_access_token("456")
    response = client.post(
        "/message/delete-reaction",
        headers={"Authorization": f"Bearer {token}"},
        json={"message_id": m.id},
    )
    db_message = db.get(models.Message, m.id)
    assert len(db_message.reactions) == 0
