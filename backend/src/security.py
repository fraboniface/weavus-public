from datetime import datetime, timedelta
import uuid

from fastapi import HTTPException, status
from jose import jwt
from sqlalchemy.orm import Session

from . import crud, schemas
from .config import settings
from .otp import OctopushClient, MyTwilioClient


if settings.sms_otp_activated:
    if settings.otp_service == "octopush":
        otp_client = OctopushClient()
    else:
        otp_client = MyTwilioClient()


async def check_otp(user: schemas.UserLogin):
    if settings.sms_otp_activated and user.username != "+330000":
        otp_valid = otp_client.validate(number=user.username, otp=user.otp)
    else:
        otp_valid = user.otp == "543210"
    if not otp_valid:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid one-time-passcode",
        )


def create_access_token(username: str, expires_delta: timedelta | None = None) -> str:
    assert username, "username is empty"
    to_encode = {"sub": username}
    if expires_delta:
        assert expires_delta.total_seconds() > 0, "expires_delta should be positive"
        expire = datetime.utcnow() + expires_delta
    else:
        delta = timedelta(
            days=settings.access_token_expires_days,
            minutes=settings.access_token_expires_minutes,
        )
        expire = datetime.utcnow() + delta
    to_encode.update({"exp": expire})
    return encode_token(to_encode)


def encode_token(to_encode: dict) -> str:
    return jwt.encode(
        to_encode, settings.authjwt_secret_key, algorithm=settings.algorithm
    )


def decode_token(token: str) -> str:
    payload = jwt.decode(
        token, settings.authjwt_secret_key, algorithms=[settings.algorithm]
    )
    return payload["sub"]


def create_refresh_token() -> uuid.UUID:
    return uuid.uuid4()


def uuid_from_string(token: str) -> uuid.UUID:
    return uuid.UUID(f"urn:uuid:{token}")


async def validate_refresh_token(db: Session, resfresh: schemas.UserRefresh) -> None:
    try:
        db_user = crud.get_user_by_username(db, resfresh.username)
        if not db_user:
            raise ValueError("User does not exist")
        refresh_valid = (
            uuid_from_string(resfresh.refresh_token) == db_user.refresh_token
        )
        if not refresh_valid:
            raise ValueError("Invalid refresh token")
    except Exception as e:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Could not validate credentials",
            headers={"WWW-Authenticate": "Bearer"},
        ) from e
