from datetime import datetime, UTC
from sqlalchemy import select
from sqlalchemy.orm import Session, selectinload
from ulid import ULID
import uuid

from .. import models, schemas
from .users_events import create_associations, set_admin


def get_event(db: Session, event_id: int) -> models.Event | None:
    return db.get(models.Event, event_id)


def get_event_by_public_id(
    db: Session, public_id: uuid.UUID, load_users=True
) -> models.Event | None:
    stmt = select(models.Event)
    if load_users:
        stmt = stmt.options(
            selectinload(models.Event.event_users).selectinload(models.UserEvent.user)
        )
    stmt = stmt.filter_by(public_id_uuid=public_id)
    return db.execute(stmt).scalar()


def get_event_with_users(db: Session, event_id: int) -> models.Event | None:
    stmt = (
        select(models.Event)
        .options(
            selectinload(models.Event.event_users).selectinload(models.UserEvent.user)
        )
        .filter_by(id=event_id)
    )
    return db.execute(stmt).scalar()


def create_event(
    db: Session,
    user_id: int,
    event: schemas.EventCreate,
    currency: str = "EUR",
) -> models.Event:
    db_event = models.Event(
        **{
            k: v
            for k, v in event.model_dump().items()
            if k not in ["users_ids", "organizers_ids"]
        }
    )
    # TODO: delete when all users have app version >= 0.6.1 and EventCreate.public_id_uuid is non-nullable
    if db_event.public_id_uuid is None:
        db_event.public_id_uuid = ULID.from_str(event.public_id).to_uuid()

    db_event.created_at = datetime.now(UTC)
    db_event.creator_id = user_id
    db_event.currency = currency
    db.add(db_event)
    db.commit()
    create_associations(
        db,
        event_id=db_event.id,
        users_ids=event.users_ids,
        organizers_ids=event.organizers_ids,
        creator_id=user_id,
    )
    db.refresh(db_event)
    return db_event


def delete_event(db: Session, event: models.Event) -> None:
    db.delete(event)
    db.commit()


def update_event(
    db: Session, user_id: int, event: schemas.EventUpdate, db_event: models.Event
) -> tuple[models.Event, bool]:
    info_changed, should_notify = event_info_changed(db_event, event)

    if info_changed:
        db_event.title = event.title
        db_event.description = event.description
        db_event.start = event.start
        db_event.end = event.end
        if event.all_day is not None:  # remove when users have app >= 2.2.0
            db_event.all_day = event.all_day
        db_event.location = event.location
        db_event.last_updated = datetime.now(UTC)
        db_event.updated_by_id = user_id
        db_event.cover_media_id = event.cover_media_id
        db.commit()

    if event.organizers_ids is None:
        # organizers and non-organizers are all in users_ids
        # we're just changing who is in and who is out
        # remaining users will have is_organizer unchanged
        # new users will have is_organizer False
        new_users = set(event.users_ids)
        for ue in db_event.event_users:
            if ue.user_id in new_users:
                # was already invited
                new_users.remove(ue.user_id)
            else:
                # not invited anymore
                db.delete(ue)

        create_associations(db, event_id=event.id, users_ids=new_users)

    else:
        # organizers_ids is not None
        # users_ids is exclusively for non-organizers
        # if a user is both in users_ids and organizers_ids, he will be registered as organizer
        # WARNING: passing an empty organizers_ids (instead of None) will set is_organizer to False
        # for all users but the one making this request (user_id).
        new_invited = set(event.users_ids)
        new_organizers = set(event.organizers_ids)
        for ue in db_event.event_users:
            if ue.is_organizer:
                if ue.user_id in new_organizers:
                    new_organizers.discard(ue.user_id)
                    new_invited.discard(ue.user_id)
                elif ue.user_id in new_invited:
                    ue.is_organizer = False
                    new_organizers.discard(ue.user_id)
                    new_invited.discard(ue.user_id)
                else:
                    db.delete(ue)
                    continue
            else:
                if ue.user_id in new_organizers:
                    ue.is_organizer = True
                    new_organizers.discard(ue.user_id)
                    new_invited.discard(ue.user_id)
                elif ue.user_id in new_invited:
                    new_organizers.discard(ue.user_id)
                    new_invited.discard(ue.user_id)
                else:
                    db.delete(ue)
                    continue

        create_associations(
            db,
            event_id=event.id,
            users_ids=new_invited,
            organizers_ids=new_organizers,
        )

    # db.commit() is called by create_associations
    db.refresh(db_event)

    # make sure there still is at least one admin, just in case
    no_admin_left = all([not ue.is_organizer for ue in db_event.event_users])
    if no_admin_left:
        set_admin(db, user_id, db_event.id, admin=True)
        db.refresh(db_event)

    return db_event, should_notify


def event_info_changed(old_event, new_event) -> tuple[bool, bool]:
    should_notify = (
        old_event.title != new_event.title
        or old_event.start != new_event.start
        or old_event.end != new_event.end
        or (new_event.all_day is not None and old_event.all_day != new_event.all_day)
        or old_event.location != new_event.location
    )
    has_changed = (
        should_notify
        or old_event.description != new_event.description
        or old_event.cover_media_id != new_event.cover_media_id
    )
    return has_changed, should_notify


def patch_event_settings(
    db: Session,
    patch: schemas.EventSettingsPatch,
    db_event: models.Event,
) -> models.Event:
    if patch.centralized is not None:
        db_event.centralized = patch.centralized

    if patch.guests_can_invite is not None:
        db_event.guests_can_invite = patch.guests_can_invite

    if patch.guests_can_see_guests is not None:
        db_event.guests_can_see_guests = patch.guests_can_see_guests

    if patch.guests_can_send_messages is not None:
        db_event.guests_can_send_messages = patch.guests_can_send_messages

    db.commit()
    db.refresh(db_event)
    return db_event


def set_cover_image(db: Session, event: models.Event, media_id: int | None):
    event.cover_media_id = media_id
    db.commit()


def set_event_currency(db: Session, event: models.Event, currency: str):
    event.currency = currency
    db.commit()
