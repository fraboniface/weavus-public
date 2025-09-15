from fastapi import APIRouter, Depends, status
from sqlalchemy.orm import Session
from .. import crud, schemas
from ..dependencies import (
    check_user_rights,
    event_exists,
    get_db,
    get_current_user,
    user_has_admin_rights,
)


router = APIRouter()


@router.patch("/set-admin", response_model=schemas.UserEvent)
async def set_admin(
    payload: schemas.UserEventBool,
    current_user: schemas.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    await user_has_admin_rights(db, current_user.id, payload.event_id)
    if payload.bool_value is not None:
        user_event = crud.set_admin(
            db, payload.user_id, payload.event_id, payload.bool_value
        )
    return user_event


@router.patch("/reply-to-event", response_model=schemas.UserEvent)
async def reply_to_event(
    reply: schemas.UserEventBool,
    user: schemas.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    if reply.user_id is None:
        return crud.edit_reply(db, user.id, reply.event_id, reply.bool_value)
    else:
        db_event = crud.get_event(db, reply.event_id)
        await check_user_rights(db, user.id, db_event)
        return crud.edit_reply(db, reply.user_id, reply.event_id, reply.bool_value)


@router.patch("/mark-event-read", response_model=schemas.UserEvent)
def mark_event_read(
    event_id: schemas.EventId,
    user: schemas.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    return crud.mark_event_read(db, user.id, event_id.event_id)


@router.patch("/mark-chat-read", response_model=schemas.UserEvent)
def mark_chat_read(
    event_id: schemas.EventId,
    user: schemas.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    return crud.mark_chat_read(db, user.id, event_id.event_id)


@router.patch("/mark-gallery-seen", response_model=schemas.UserEvent)
def mark_gallery_seen(
    event_id: schemas.EventId,
    user: schemas.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    return crud.mark_gallery_seen(db, user.id, event_id.event_id)


@router.patch("/event/{event_id}/toggle-notifications", status_code=204)
def toggle_notifications(
    event_id: int,
    user: schemas.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    crud.toggle_notifications(db, user.id, event_id)


@router.patch("/event/{event_id}/toggle-hidden", status_code=204)
def toggle_hidden(
    event_id: int,
    user: schemas.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    crud.toggle_hidden(db, user.id, event_id)


@router.post("/join-event", response_model=schemas.UserEvent)
async def join_event(
    event_id: schemas.EventId,
    user: schemas.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    event_id = event_id.event_id
    await event_exists(db, event_id=event_id)
    existing_ue = crud.get_users_events(db, user_id=user.id, event_id=event_id)
    if existing_ue:
        return existing_ue
    user_event = crud.create_associations(db, event_id, users_ids=[user.id])
    return user_event[0]


@router.put("/quit-event", status_code=status.HTTP_204_NO_CONTENT)
def quit_event(
    event_id: schemas.EventId,
    user: schemas.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    crud.delete_user_event(db, user_id=user.id, event_id=event_id.event_id)
    # if the last organizer/admin quits, all other users are set as organizers
    event_users = crud.get_users_events(db, event_id=event_id.event_id)
    no_admin_left = all([not ue.is_organizer for ue in event_users])
    if no_admin_left:
        for ue in event_users:
            ue.is_organizer = True
        db.commit()
