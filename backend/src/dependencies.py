from fastapi import Depends, HTTPException, status
from fastapi.security import OAuth2PasswordBearer
from sqlalchemy.orm import Session
from src import cache, config, crud, database, enums, models, schemas, security


oauth2_scheme = OAuth2PasswordBearer(tokenUrl="login")

# NOTE:
# since these functions are called inline with Depends,
# they can only raise HTTPExceptions


def get_db():
    db = database.SessionLocal()
    try:
        yield db
    finally:
        db.close()


def get_cache():
    return cache.cache


async def get_current_user(
    token: str = Depends(oauth2_scheme), db: Session = Depends(get_db)
) -> schemas.User:
    try:
        username = security.decode_token(token)
        db_user = crud.get_user_by_username(db, username)
        crud.add_user_activity(db, db_user)
    except Exception as e:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Could not validate credentials",
            headers={"WWW-Authenticate": "Bearer"},
        ) from e
    return schemas.User.model_validate(db_user)


async def get_current_user_with_events(
    token: str = Depends(oauth2_scheme), db: Session = Depends(get_db)
) -> schemas.UserWithEvents:
    try:
        username = security.decode_token(token)
        db_user = crud.get_user_with_events_by_username(db, username)
        crud.add_user_activity(db, db_user)
    except Exception as e:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Could not validate credentials",
            headers={"WWW-Authenticate": "Bearer"},
        ) from e
    user = schemas.UserWithEvents.model_validate(db_user)
    user.special_messages = _get_special_messages(db, db_user)
    return user


async def event_exists(db: Session, event_id: int, load_users=False) -> models.Event:
    if load_users:
        db_event = crud.get_event_with_users(db, event_id)
    else:
        db_event = crud.get_event(db, event_id)
    if db_event is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND, detail="Event does not exist"
        )
    return db_event


def check_currency_code(code):
    if len(code) != 3:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=f"Invalid currency code {code}",
        )


def check_event_dates(event: schemas.EventBase) -> None:
    if event.start and event.end:
        if event.end < event.start:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Event end must be after event start",
            )


async def check_user_rights(db: Session, user_id: int, db_event: models.Event):
    if db_event.centralized:
        await user_has_admin_rights(db, user_id, db_event.id)
    else:
        await user_has_access_rights(db, user_id, db_event.id)


async def user_has_access_rights(
    db: Session, user_id: int, event_id: int
) -> models.UserEvent:
    if not (isinstance(user_id, int) and isinstance(event_id, int)):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="user_id and event_id must be of type int.",
        )
    user_event = crud.get_users_events(db, user_id, event_id)
    if user_event is None:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="User has no access right to this event",
        )
    return user_event


async def user_has_admin_rights(db: Session, user_id: int, event_id: int) -> None:
    user_event = await user_has_access_rights(db, user_id, event_id)
    if not user_event.is_organizer:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="User has no admin right on this event",
        )


def _get_special_messages(
    db: Session, db_user: models.User
) -> list[schemas.SpecialMessage]:
    language = db_user.language
    if language not in config.SUPPORTED_LANGUAGES:
        language = config.DEFAULT_LANGUAGE
    announcement_tuples = crud.get_annoucements_in_language_since(
        db, language=language, timestamp_since=db_user.created_at
    )
    announcements = [
        schemas.SpecialMessage(
            sent_at=sent_at,
            text=f"{title}\n\n{body}",
            from_user=False,
            category=enums.SpecialMessageType.announcement,
        )
        for sent_at, title, body in announcement_tuples
    ]

    feedbacks = [
        schemas.SpecialMessage(
            sent_at=f.sent_at,
            text=f.text,
            from_user=f.from_user,
            category=enums.SpecialMessageType.feedback,
        )
        for f in db_user.feedbacks
    ]

    return announcements + feedbacks
