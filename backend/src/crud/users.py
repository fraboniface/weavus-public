from datetime import datetime, UTC
from sqlalchemy import select
from sqlalchemy.orm import Session, selectinload
from .. import models, schemas, security


def get_user_by_username(db: Session, username: str) -> models.User | None:
    stmt = select(models.User).filter_by(username=username)
    return db.execute(stmt).scalar()


def get_users_by_usernames(db: Session, usernames: list[str]) -> list[models.User]:
    stmt = select(models.User).filter(models.User.username.in_(usernames))
    return db.execute(stmt).scalars().all()


def get_user_with_events_by_username(db: Session, username: str) -> models.User | None:
    stmt = (
        select(models.User)
        .options(
            selectinload(models.User.user_events)
            .selectinload(models.UserEvent.event)
            .selectinload(models.Event.messages),
            selectinload(models.User.user_events)
            .selectinload(models.UserEvent.event)
            .selectinload(models.Event.media),
            selectinload(models.User.user_events)
            .selectinload(models.UserEvent.event)
            .selectinload(models.Event.expenses),
            selectinload(models.User.user_events)
            .selectinload(models.UserEvent.event)
            .selectinload(models.Event.event_users)
            .selectinload(models.UserEvent.user),
            selectinload(models.User.feedbacks),
            selectinload(models.User.user_events)
            .selectinload(models.UserEvent.event)
            .selectinload(models.Event.polls),
        )
        .filter_by(username=username)
    )
    return db.execute(stmt).scalar()


def create_user(
    db: Session, user: schemas.UserCreate, refresh_token: str
) -> models.User:
    db_user = models.User(
        firstname=user.firstname,
        lastname=user.lastname,
        username=user.username,
        language=user.language,
        preferred_currency=user.preferred_currency,
        created_at=datetime.now(UTC),
        app_registration_token=user.app_registration_token,
        app_registration_token_timestamp=datetime.utcnow(),
        refresh_token=refresh_token,
    )
    db.add(db_user)
    db.commit()
    db.refresh(db_user)
    return db_user


def update_user(db: Session, user: schemas.User) -> models.User | None:
    db_user = db.get(models.User, user.id)
    if db_user:
        db_user.firstname = user.firstname
        db_user.lastname = user.lastname
        db_user.username = user.username
        db.commit()
        db.refresh(db_user)
        return db_user


def add_user_activity(db: Session, db_user: models.User):
    db_user.last_seen = datetime.utcnow()
    activity = models.UserActivity(user_id=db_user.id, timestamp=datetime.utcnow())
    db.add(activity)
    db.commit()


def set_user_currency(db: Session, user_id: int, currency: str):
    db_user = db.get(models.User, user_id)
    if db_user:
        db_user.preferred_currency = currency
        db.commit()


# PROFILE PICTURE


def update_profile_picture(db: Session, user_id: int, image_url: str) -> str | None:
    db_user = db.get(models.User, user_id)
    if db_user:
        old_pic = db_user.profile_picture
        db_user.profile_picture = image_url
        db.commit()
        return old_pic


def delete_profile_picture(db: Session, user_id: int) -> None:
    """Avoids one db operation compared to calling update_profile_picture with image_url=None"""
    db_user = db.get(models.User, user_id)
    if db_user:
        if db_user.profile_picture:
            db_user.profile_picture = None
            db.commit()


# TOKEN MANAGEMENT


def update_refresh_token(db: Session, username: str, new_token: str) -> None:
    db_user = get_user_by_username(db, username)
    if db_user:
        db_user.refresh_token = security.uuid_from_string(new_token)
        db.commit()


def update_user_app_token(
    db: Session, user_id: int, app_registration_token: str
) -> None:
    db_user = db.get(models.User, user_id)
    if db_user:
        db_user.app_registration_token = app_registration_token
        db_user.app_registration_token_timestamp = datetime.utcnow()
        db.commit()


def delete_user_tokens(db: Session, user_id: int) -> None:
    db_user = db.get(models.User, user_id)
    if db_user:
        db_user.app_registration_token = None
        db_user.app_registration_token_timestamp = None
        db_user.refresh_token = None
        db.commit()


def mark_user_for_delete(db: Session, user_id: int, delete_data: bool):
    db_user = db.get(models.User, user_id)
    if db_user:
        db_user.deleted_at = datetime.utcnow()
        db_user.delete_data = delete_data
        db.commit()


def remove_delete_mark(db: Session, db_user: models.User):
    db_user.deleted_at = None
    db_user.delete_data = None
    db.commit()
