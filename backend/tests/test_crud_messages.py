from datetime import datetime, timedelta
import pytest
from sqlalchemy.exc import DataError, IntegrityError

from src import enums, models, schemas
from src.crud.media import create_media
from src.crud.messages import (
    add_message_reaction,
    create_message,
    delete_message_content,
    delete_message_reaction,
    dereference_media_from_messages,
)
from .utils import db, make_media


def test_create_message_media_id_inexistent(db):
    event_id = 1
    author_id = 1
    media_id = 100
    message = schemas.MessageCreate(
        event_id=event_id, sent_at=datetime.utcnow(), media_id=media_id
    )
    with pytest.raises(IntegrityError):
        create_message(db, message, author_id)


def test_create_message_bad_reply_id(db):
    event_id = 1
    author_id = 1
    bad_replied_message_id = 100
    message = schemas.MessageCreate(
        event_id=event_id,
        replied_message_id=bad_replied_message_id,
        sent_at=datetime.utcnow(),
        text="sometext",
    )
    with pytest.raises(IntegrityError):
        create_message(db, message, author_id)


def test_create_text_message(db):
    event_id = 1
    author_id = 1
    db_event = db.get(models.Event, event_id)
    message1 = schemas.MessageCreate(
        event_id=event_id, sent_at=datetime.utcnow(), text="sometext"
    )
    db_message1 = create_message(db, message1, author_id)
    message2 = schemas.MessageCreate(
        event_id=event_id,
        replied_message_id=db_message1.id,
        sent_at=datetime.utcnow(),
        text="someothertext",
    )
    try:
        assert db_message1.author_id == 1
        assert db_message1.message_type == enums.MessageType.TEXT
        assert db_message1.replied_message_id is None
        assert db_message1.media_id is None
        assert db_message1.text == message1.text
        assert db_message1.saved_at - message1.sent_at < timedelta(seconds=1)
        assert len(db_event.messages) == 1
        assert db_event.messages[0] == db_message1

        db_message2 = create_message(db, message2, author_id)
        assert db_message2.replied_message_id == db_message1.id
        db.refresh(db_event)
        assert len(db_event.messages) == 2
    finally:
        delete_message_content(db, db_message2.id)
        db.delete(db_message1)
        db.delete(db_message2)
        db.commit()


def test_create_media_message(db):
    event_id = 1
    author_id = 1
    m = make_media(event_id)
    db_media = create_media(db, m, author_id)
    message = schemas.MessageCreate(
        event_id=event_id, sent_at=datetime.utcnow(), media_id=db_media.id
    )
    db_message = create_message(db, message, author_id)
    try:
        assert db_message.author_id == 1
        assert db_message.replied_message_id is None
        assert db_message.media_id == db_media.id
    finally:
        db.delete(db_message)
        db.delete(db_media)
        db.commit()


def test_delete_message_content(db):
    event_id = 1
    author_id = 1
    message = schemas.MessageCreate(
        event_id=event_id, sent_at=datetime.utcnow(), text="sometext"
    )
    db_message = create_message(db, message, author_id)
    delete_message_content(db, db_message.id)
    db.refresh(db_message)
    try:
        assert db_message.text == ""
        assert db_message.media_id is None
        assert db_message.message_type == enums.MessageType.DELETED
    finally:
        db.delete(db_message)
        db.commit()


def test_dereference_media_from_messages(db):
    event_id = 2
    author_id = 2
    m = make_media(event_id)
    media = create_media(db, m, author_id)
    message = schemas.MessageCreate(
        event_id=event_id, sent_at=datetime.utcnow(), media_id=media.id, text="sometext"
    )
    db_message = create_message(db, message, author_id)
    dereference_media_from_messages(db, media.id)
    db.refresh(db_message)
    try:
        assert db_message.media_id is None
        assert db_message.text == ""
    finally:
        db.delete(media)
        db.delete(db_message)
        db.commit()


def test_add_message_reaction_toolong(db):
    event_id = 1
    author_id = 1
    other_id = 2
    emoji = "yep, too long"
    message = schemas.MessageCreate(
        event_id=event_id, sent_at=datetime.utcnow(), text="sometext"
    )
    db_message = create_message(db, message, author_id)
    with pytest.raises(DataError):
        add_message_reaction(db, other_id, db_message.id, emoji)


def test_add_message_reaction_unsupported_emoji(db):
    event_id = 1
    author_id = 1
    message = schemas.MessageCreate(
        event_id=event_id, sent_at=datetime.utcnow(), text="sometext"
    )
    db_message = create_message(db, message, author_id)
    with pytest.raises(DataError):
        # this emoji has > 2 unicode characters
        add_message_reaction(db, 3, db_message.id, "👨‍👩‍👧")


def test_add_message_reaction(db):
    event_id = 1
    author_id = 1
    message = schemas.MessageCreate(
        event_id=event_id, sent_at=datetime.utcnow(), text="sometext"
    )
    db_message = create_message(db, message, author_id)
    try:
        add_message_reaction(db, 2, db_message.id, "🎄")
        add_message_reaction(db, 3, db_message.id, "🎅")
        db.refresh(db_message)
        assert len(db_message.reactions) == 2
        r1, r2 = db_message.reactions
        assert r1.user_id == 2
        assert r1.emoji == "🎄"
        assert r2.user_id == 3
        assert r2.emoji == "🎅"
    finally:
        db.delete(db_message)
        db.commit()


def test_edit_message_reaction(db):
    event_id = 1
    author_id = 1
    message = schemas.MessageCreate(
        event_id=event_id, sent_at=datetime.utcnow(), text="sometext"
    )
    db_message = create_message(db, message, author_id)
    try:
        add_message_reaction(db, 2, db_message.id, "🎄")
        db.refresh(db_message)
        r = db_message.reactions[0]
        assert r.emoji == "🎄"

        add_message_reaction(db, 2, db_message.id, "👎")
        db.refresh(db_message)
        r = db_message.reactions[0]
        assert r.emoji == "👎"

    finally:
        db.delete(db_message)
        db.commit()


def test_delete_message_reaction(db):
    event_id = 1
    author_id = 1
    message = schemas.MessageCreate(
        event_id=event_id, sent_at=datetime.utcnow(), text="sometext"
    )
    db_message = create_message(db, message, author_id)
    try:
        add_message_reaction(db, 2, db_message.id, "🎄")
        add_message_reaction(db, 3, db_message.id, "🎅")
        db.refresh(db_message)
        assert len(db_message.reactions) == 2
        delete_message_reaction(db, user_id=3, message_id=db_message.id)
        db.refresh(db_message)
        assert len(db_message.reactions) == 1
        r = db_message.reactions[0]
        assert r.user_id == 2
    finally:
        db.delete(db_message)
        db.commit()
