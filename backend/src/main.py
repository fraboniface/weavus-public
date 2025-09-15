from fastapi import FastAPI, HTTPException, status
from fastapi.middleware.cors import CORSMiddleware
import firebase_admin

from . import database, models, schemas, security
from .config import settings
from .routers import (
    events,
    expenses,
    media,
    messages,
    polls,
    special_chat,
    user,
    users_events,
)


if not settings.testing:
    firebase_app = firebase_admin.initialize_app()
    models.Base.metadata.create_all(bind=database.engine)


# we don't want to help hackers by giving them free access to internal API documentation
app = FastAPI(docs_url=None, redoc_url=None)
app.include_router(events.router)
app.include_router(expenses.router)
app.include_router(media.router)
app.include_router(messages.router)
app.include_router(special_chat.router)
app.include_router(polls.router)
app.include_router(users_events.router)
app.include_router(user.router)
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.get("/")
def health_check():
    return


@app.post("/phone-send-otp")
async def send_otp(username: schemas.Username):
    if username.username == "+330000" or not settings.sms_otp_activated:
        return
    ok = security.otp_client.send(username.username)
    if not ok:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Error sending OTP",
        )
