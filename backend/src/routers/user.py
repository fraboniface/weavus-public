from fastapi import APIRouter, BackgroundTasks, Depends, HTTPException, status
from sqlalchemy.orm import Session
from .. import cloud, crud, notifications, schemas, security
from ..cache import Redis
from ..config import settings
from ..dependencies import (
    get_cache,
    check_currency_code,
    get_db,
    get_current_user,
    get_current_user_with_events,
)


router = APIRouter()


@router.get("/user", response_model=schemas.UserWithEvents)
async def get_user(
    user: schemas.UserWithEvents = Depends(get_current_user_with_events),
):
    return user


# TODO: add route /login when all users have app version >= 2.1.0
@router.post("/login/new")
async def login_new(user: schemas.UserLogin, db: Session = Depends(get_db)):
    await security.check_otp(user)
    db_user = crud.get_user_by_username(db, user.username)
    if db_user:
        if db_user.deleted_at is not None:
            crud.remove_delete_mark(db, db_user)

        if db_user.app_registration_token != user.app_registration_token:
            crud.update_user_app_token(db, db_user.id, user.app_registration_token)
            notifications.subscribe_user_to_topic(
                db_user.language, user.app_registration_token
            )
        access_token = security.create_access_token(db_user.username)
        refresh_token = security.create_refresh_token()
        crud.update_refresh_token(db, db_user.username, refresh_token)
        return {
            "user_exists": True,
            "access_token": access_token,
            "refresh_token": refresh_token,
            "token_type": "Bearer",
            "user": schemas.User.model_validate(db_user),
        }
    return {"user_exists": False}


# TODO: delete when all users have app version >= 2.1.0
@router.post("/login")
async def login(user: schemas.UserLogin, db: Session = Depends(get_db)):
    await security.check_otp(user)
    db_user = crud.get_user_by_username(db, user.username)
    if db_user:
        if db_user.deleted_at is not None:
            crud.remove_delete_mark(db, db_user)

        if db_user.app_registration_token != user.app_registration_token:
            crud.update_user_app_token(db, db_user.id, user.app_registration_token)
            notifications.subscribe_user_to_topic(
                db_user.language, user.app_registration_token
            )
        access_token = security.create_access_token(db_user.username)
        refresh_token = security.create_refresh_token()
        crud.update_refresh_token(db, db_user.username, refresh_token)
        return {
            "user_exists": True,
            "access_token": access_token,
            "refresh_token": refresh_token,
            "token_type": "Bearer",
        }
    return {"user_exists": False}


@router.post("/refresh")
async def refresh(
    refresh_user: schemas.UserRefresh,
    db: Session = Depends(get_db),
    cache: Redis = Depends(get_cache),
):
    if cache:
        # we cache the tokens for a short time to avoid interferences
        # between simulatenous requests by the same client
        cache_key = f"tokens:{refresh_user.username}"
        tokens = cache.hgetall(cache_key)
        if tokens:
            return {
                "access_token": tokens.get("access"),
                "refresh_token": tokens.get("refresh"),
                "token_type": "Bearer",
            }
    await security.validate_refresh_token(db, refresh_user)
    new_access_token = security.create_access_token(refresh_user.username)
    refresh_token = security.create_refresh_token()
    crud.update_refresh_token(db, refresh_user.username, refresh_token)
    if cache:
        cache.hset(
            cache_key,
            mapping={"access": new_access_token, "refresh": refresh_token.hex},
        )
        cache.expire(cache_key, 60)  # tokens are cached for 60 seconds
    return {
        "access_token": new_access_token,
        "refresh_token": refresh_token,
        "token_type": "Bearer",
    }


@router.patch("/fcm-token")
@router.put("/fcm-token")  # TODO: delete when all users have app >= 2.2.0
def update_fcm_token(
    token: schemas.Token,
    user: schemas.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    crud.update_user_app_token(db, user.id, token.token)
    notifications.subscribe_user_to_topic(user.language, token.token)


@router.get("/logout", status_code=status.HTTP_204_NO_CONTENT)
def logout(
    user: schemas.User = Depends(get_current_user), db: Session = Depends(get_db)
):
    crud.delete_user_tokens(db, user.id)


# TODO: add route /register when users have app version >= 2.1.0
@router.post("/register/new", status_code=status.HTTP_201_CREATED)
async def register_new(user: schemas.UserCreate, db: Session = Depends(get_db)):
    existing_user = crud.get_user_by_username(db, user.username)
    if existing_user:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST, detail="Username already exists"
        )
    refresh_token = security.create_refresh_token()
    db_user = crud.create_user(db=db, user=user, refresh_token=refresh_token)
    if not settings.testing:
        notifications.subscribe_user_to_topic(
            db_user.language, db_user.app_registration_token
        )
    access_token = security.create_access_token(db_user.username)
    return {
        "access_token": access_token,
        "refresh_token": refresh_token,
        "token_type": "Bearer",
        "user": schemas.User.model_validate(db_user),
    }


# TODO: delete when all users have app version >= 2.1.0
@router.post("/register", status_code=status.HTTP_201_CREATED)
async def register(user: schemas.UserCreate, db: Session = Depends(get_db)):
    existing_user = crud.get_user_by_username(db, user.username)
    if existing_user:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST, detail="Username already exists"
        )
    refresh_token = security.create_refresh_token()
    db_user = crud.create_user(db=db, user=user, refresh_token=refresh_token)
    if not settings.testing:
        notifications.subscribe_user_to_topic(
            db_user.language, db_user.app_registration_token
        )
    access_token = security.create_access_token(db_user.username)
    return {
        "access_token": access_token,
        "refresh_token": refresh_token,
        "token_type": "Bearer",
    }


@router.put("/user", response_model=schemas.User)
def update_user(
    updated_user: schemas.UserBase,
    user: schemas.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    # TODO: interdire le changement de username avant d'y avoir plus réfléchi
    if updated_user.username != user.username:
        existing_user = crud.get_user_by_username(db, updated_user.username)
        if existing_user:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail=f"Username {user.username} already exists",
            )
    new_user = schemas.User(
        id=user.id,
        created_at=user.created_at,
        app_registration_token_timestamp=user.app_registration_token_timestamp,
        **vars(updated_user),
    )
    new_db_user = crud.update_user(db, new_user)
    return new_db_user


@router.patch("/profile-picture")
@router.put("/profile-picture")  # TODO: delete when all users have app version >= 2.2.0
async def update_profile_picture(
    profile_picture: schemas.ProfilePicture,
    background_tasks: BackgroundTasks,
    user: schemas.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    old_url = crud.update_profile_picture(db, user.id, profile_picture.image_url)
    if old_url:
        background_tasks.add_task(cloud.delete_object, old_url)


@router.delete("/profile-picture", status_code=status.HTTP_204_NO_CONTENT)
async def delete_profile_picture(
    background_tasks: BackgroundTasks,
    user: schemas.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    if user.profile_picture:
        background_tasks.add_task(cloud.delete_object, user.profile_picture)
        crud.delete_profile_picture(db, user.id)


@router.patch("/user/currency/{currency}", status_code=status.HTTP_204_NO_CONTENT)
async def set_user_currency(
    currency: str,
    user: schemas.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    check_currency_code(currency)
    crud.set_user_currency(db, user.id, currency)


@router.post("/search-users", response_model=list[schemas.User])
def search_users(
    usernames: list[schemas.Username],
    _: schemas.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    return crud.get_users_by_usernames(db, [u.username for u in usernames])


@router.delete("/user")
def mark_user_for_delete(
    data: bool,
    user: schemas.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    crud.mark_user_for_delete(db, user.id, delete_data=data)
    crud.delete_user_tokens(db, user.id)  # also log the user out
