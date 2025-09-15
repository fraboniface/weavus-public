from fastapi.testclient import TestClient
from src import crud, schemas, security
from src.main import app
from .utils import db


client = TestClient(app)

# most functions in routers/users_events.py are trivial compositions of tested functions
# I choose not to test them for now, to gain time


def test_join_event_inexistent():
    token = security.create_access_token("123")
    response = client.post(
        "/join-event/",
        headers={"Authorization": f"Bearer {token}"},
        json={"event_id": 1234},
    )
    assert response.status_code == 404


def test_join_event(db):
    event_id = 3
    user_id = 3
    db_ue = crud.users_events.get_users_events(db, user_id, event_id)
    if db_ue:
        db.delete(db_ue)
        db.commit()

    token = security.create_access_token("789")
    response = client.post(
        "/join-event/",
        headers={"Authorization": f"Bearer {token}"},
        json={"event_id": event_id},
    )
    try:
        assert response.status_code == 200
        ue = schemas.UserEvent(**response.json())
        assert ue.event_id == event_id
        assert ue.user_id == user_id
        assert not ue.is_organizer
        assert ue.invitation_reply is None
    finally:
        db_ue = crud.users_events.get_users_events(db, user_id, event_id)
        db.delete(db_ue)
        db.commit()
