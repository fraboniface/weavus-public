from datetime import datetime, timedelta
import pytest
from sqlalchemy.exc import IntegrityError
from src.crud.users_events import create_associations, edit_reply
from src import models
from .utils import db


def test_create_associations_event_id_inexistent(db):
    event_id = 5
    users = [1, 2]
    organizer_id = 2
    with pytest.raises(IntegrityError):
        create_associations(db, event_id, users, [organizer_id])


def test_create_associations_user_id_inexistent(db):
    event_id = 3
    users = [1, 2, 7]
    organizer_id = 2
    with pytest.raises(IntegrityError):
        create_associations(db, event_id, users, [organizer_id])


def test_create_associations_already_exists(db):
    event_id = 3
    users = [1, 2, 3]
    organizer_id = 1
    with pytest.raises(IntegrityError):
        create_associations(db, event_id, users, [organizer_id])


def test_create_associations(db):
    event_id = 3
    users = [2, 3]
    organizer_id = 2
    create_associations(db, event_id, users, [organizer_id])
    ues = db.query(models.UserEvent).filter_by(event_id=event_id).all()
    try:
        assert len(ues) == 3
        for ue in ues:
            match ue.user_id:
                case 1:
                    assert ue.is_organizer
                    assert ue.last_seen_info
                case 2:
                    assert ue.is_organizer
                    assert ue.invitation_reply
                    assert ue.last_seen_info
                case 3:
                    assert not ue.is_organizer
                    assert ue.invitation_reply is None
                    assert ue.last_seen_info is None
                case _:
                    assert 0, "user_id not in expected values (1, 2, 3)"
    finally:
        for ue in ues:
            if ue.user_id in users:
                db.delete(ue)
        db.commit()


def test_edit_reply_not_invited(db):
    user_id = 3
    event_id = 1
    ue = edit_reply(db, user_id, event_id)
    assert ue is None


def test_edit_reply_true(db):
    user_id = 2
    event_id = 1
    coming = True
    ue = edit_reply(db, user_id, event_id, coming)
    assert ue.invitation_reply
    assert datetime.utcnow() - ue.reply_date < timedelta(seconds=1)


def test_edit_reply_false(db):
    user_id = 2
    event_id = 1
    coming = False
    ue = edit_reply(db, user_id, event_id, coming)
    assert not ue.invitation_reply
    assert datetime.utcnow() - ue.reply_date < timedelta(seconds=1)
