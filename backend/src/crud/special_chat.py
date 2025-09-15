from datetime import datetime
from sqlalchemy.orm import Session
from sqlalchemy import select
from .. import models, schemas


def get_annoucements_in_language_since(
    db: Session, language: str, timestamp_since: datetime
):
    """
    Returns a list of tuples (sent_at, text), not models.Announcement objects.
    """
    table = models.Announcement.__table__
    stmt = (
        select(table.c["sent_at", f"title_{language}", f"body_{language}"])
        .filter(models.Announcement.sent_at.isnot(None))
        .filter(models.Announcement.sent_at > timestamp_since)
    )
    return db.execute(stmt).tuples().all()


def get_feedbacks_for_user(db: Session, user_id: int) -> list[tuple]:
    """
    Returns a list of tuples (sent_at, text, from_user), not models.Feedback objects.
    """
    table = models.Feedback.__table__
    stmt = select(table.c["sent_at", "text", "from_user"]).filter_by(user_id=user_id)
    return db.execute(stmt).tuples().all()


def create_feedback(db: Session, user_id: int, feedback: schemas.SpecialMessage):
    db_feedback = models.Feedback(
        user_id=user_id,
        text=feedback.text,
        sent_at=feedback.sent_at,
        created_at=datetime.utcnow(),
        from_user=feedback.from_user,
    )
    db.add(db_feedback)
    db.commit()


def mark_special_chat_read(db: Session, user_id: int):
    db_user = db.get(models.User, user_id)
    if db_user:
        db_user.last_seen_special_chat = datetime.utcnow()
        db.commit()
