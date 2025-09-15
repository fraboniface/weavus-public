from typing import Iterable
from datetime import datetime, UTC
from sqlalchemy import delete, select
from sqlalchemy.orm import Session
from .. import models
from ..enums import Participation


def get_users_events(
    db: Session, user_id: int | None = None, event_id: int | None = None
):
    stmt = select(models.UserEvent)
    if user_id:
        stmt = stmt.filter_by(user_id=user_id)
    if event_id:
        stmt = stmt.filter_by(event_id=event_id)
    result = db.execute(stmt)
    if user_id and event_id:
        return result.scalar()
    else:
        return result.scalars().all()


def create_associations(
    db: Session,
    event_id: int,
    users_ids: Iterable[int],
    organizers_ids: Iterable[int] | None = None,
    creator_id: int = None,
) -> list[models.UserEvent]:
    event_users = []
    if creator_id:
        ue = models.UserEvent(
            user_id=creator_id,
            event_id=event_id,
            is_organizer=True,
            last_seen_info=datetime.now(UTC),
            invitation_reply=True,
            participation=Participation.YES,
        )
        event_users.append(ue)

    if organizers_ids:
        for user_id in organizers_ids:
            if user_id != creator_id:
                ue = models.UserEvent(
                    user_id=user_id,
                    event_id=event_id,
                    is_organizer=True,
                    participation=Participation.YES,
                )
                event_users.append(ue)

    excluded = [creator_id]
    if organizers_ids is not None:
        excluded = [*excluded, *organizers_ids]

    for user_id in users_ids:
        if user_id not in excluded:
            ue = models.UserEvent(user_id=user_id, event_id=event_id)
            event_users.append(ue)

    db.add_all(event_users)
    db.commit()
    return event_users


def edit_reply(
    db: Session, user_id: int, event_id: int, coming: bool | None = None
) -> models.UserEvent | None:
    user_event = get_users_events(db, user_id, event_id)
    if user_event:
        user_event.invitation_reply = coming
        user_event.reply_date = datetime.now(UTC)
        match coming:
            case True:
                user_event.participation = Participation.YES
            case False:
                user_event.participation = Participation.NO
            case None:
                user_event.participation = Participation.MAYBE

        db.commit()
        db.refresh(user_event)
        return user_event
    return None


def mark_event_read(
    db: Session, user_id: int, event_id: int
) -> models.UserEvent | None:
    user_event = get_users_events(db, user_id, event_id)
    if user_event:
        user_event.last_seen_info = datetime.now(UTC)
        db.commit()
        db.refresh(user_event)
        return user_event
    return None


def mark_chat_read(db: Session, user_id: int, event_id: int) -> models.UserEvent | None:
    user_event = get_users_events(db, user_id, event_id)
    if user_event:
        user_event.last_seen_chat = datetime.now(UTC)
        db.commit()
        db.refresh(user_event)
        return user_event
    return None


def mark_gallery_seen(
    db: Session, user_id: int, event_id: int
) -> models.UserEvent | None:
    user_event = get_users_events(db, user_id, event_id)
    if user_event:
        user_event.last_seen_gallery = datetime.now(UTC)
        db.commit()
        db.refresh(user_event)
        return user_event
    return None


def set_admin(
    db: Session, user_id: int, event_id: int, admin: bool | None
) -> models.UserEvent | None:
    user_event = get_users_events(db, user_id, event_id)
    if user_event and admin is not None:
        user_event.is_organizer = admin
        db.commit()
        db.refresh(user_event)
        return user_event
    return None


def toggle_notifications(db: Session, user_id: int, event_id: int):
    user_event = get_users_events(db, user_id, event_id)
    if user_event:
        user_event.notifications = not user_event.notifications
        db.commit()


def toggle_hidden(db: Session, user_id: int, event_id: int):
    user_event = get_users_events(db, user_id, event_id)
    if user_event:
        user_event.hide_event = not user_event.hide_event
        db.commit()


def delete_user_event(db: Session, user_id: int, event_id: int):
    stmt = delete(models.UserEvent).filter_by(user_id=user_id, event_id=event_id)
    db.execute(stmt)
    db.commit()
