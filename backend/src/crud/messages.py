from datetime import datetime
from sqlalchemy import select, delete
from sqlalchemy.orm import Session
from .. import enums, models, schemas
from .media import get_media


def get_message(db: Session, message_id: int):
    return db.get(models.Message, message_id)


def create_message(
    db: Session, message: schemas.MessageCreate, author_id: int
) -> models.Message:
    db_message = models.Message(
        author_id=author_id, saved_at=datetime.utcnow(), **vars(message)
    )
    if message.media_id:
        media = get_media(db, message.media_id)
        if media:
            db_message.message_type = enums.MessageType(media.media_type.value)
    else:
        db_message.message_type = enums.MessageType.TEXT
    db.add(db_message)
    db.commit()
    db.refresh(db_message)
    return db_message


def delete_message_content(db: Session, message_id: int):
    message = get_message(db, message_id)
    if message:
        message.text = ""
        message.media_id = None
        message.replied_message_id = None
        message.message_type = enums.MessageType.DELETED
        for r in message.reactions:
            db.delete(r)
        db.commit()


def edit_message(
    db: Session, message: models.Message | None, text: str
) -> models.Message | None:
    if message:
        if message.message_type == enums.MessageType.TEXT:
            message.text = text
            message.modified = True
            db.commit()
            return message


def dereference_media_from_messages(db: Session, media_id: int):
    stmt = select(models.Message).filter_by(media_id=media_id)
    messages = db.execute(stmt).unique().scalars().all()
    for m in messages:
        m.text = ""  # also delete the caption
        m.media_id = None
        m.message_type = enums.MessageType.DELETED
    db.commit()


def add_message_reaction(db: Session, user_id: int, message_id: int, emoji: str):
    stmt = select(models.MessageReaction).filter_by(
        user_id=user_id, message_id=message_id
    )
    existing = db.execute(stmt).scalar()
    if existing:
        existing.emoji = emoji
    else:
        db_reaction = models.MessageReaction(
            user_id=user_id, message_id=message_id, emoji=emoji
        )
        db.add(db_reaction)
    db.commit()


def delete_message_reaction(db: Session, user_id: int, message_id: int):
    stmt = delete(models.MessageReaction).filter_by(
        user_id=user_id, message_id=message_id
    )
    db.execute(stmt)
    db.commit()  # required for tests to pass
