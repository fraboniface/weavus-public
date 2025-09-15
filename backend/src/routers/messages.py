from fastapi import APIRouter, BackgroundTasks, Depends, HTTPException, status
from sqlalchemy.orm import Session
from .. import cloud, crud, notifications, schemas
from ..enums import NotificationAction
from ..dependencies import (
    event_exists,
    get_current_user,
    get_db,
    user_has_access_rights,
)


router = APIRouter()


@router.post(
    "/message", response_model=schemas.Message, status_code=status.HTTP_201_CREATED
)
async def new_message(
    message: schemas.MessageCreate,
    background_tasks: BackgroundTasks,
    user: schemas.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    if not (message.text or message.media_id):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Text and media_id can't both be null",
        )
    db_event = await event_exists(db, message.event_id, load_users=True)
    user_event = await user_has_access_rights(db, user.id, message.event_id)
    """ 
    UNCOMMENT WHEN USERS CAN TOGGLE guests_can_send_messages FROM THE APP
    if (
        db_event.centralized
        and not user_event.is_organizer
        and not db_event.guests_can_send_messages
    ):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Guests are not allowed to send messages",
        ) """
    if message.media_id:
        m = crud.get_media(db, message.media_id)
        if m is None:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Linked media does not exist",
            )
    db_message = crud.create_message(db, message, user.id)
    message = schemas.Message.model_validate(db_message)
    tokens = notifications.get_tokens_for_event(db_event, excluded_ids=[user.id])
    background_tasks.add_task(
        notifications.send_chat_message,
        event=db_event,
        message=message,
        author=user,
        tokens=tokens,
    )
    return message


@router.delete("/message/{message_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_message(
    message_id: int,
    background_tasks: BackgroundTasks,
    user: schemas.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    db_message = crud.get_message(db, message_id)
    if db_message.author_id != user.id:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="User is not the author of the message",
        )
    db_event = await event_exists(db, db_message.event_id, load_users=True)
    media_id = db_message.media_id
    crud.delete_message_content(db, db_message.id)
    if media_id:
        db_media = crud.get_media(db, media_id)
        background_tasks.add_task(
            cloud.delete_objects, [v.url for v in db_media.versions]
        )
        crud.delete_media(db, db_media)
    tokens = notifications.get_tokens_for_event(db_event, [user.id], force_notify=True)
    data = {
        "event_id": db_event.id,
        "message_id": db_message.id,
        "action": NotificationAction.MESSAGE_DELETED,
    }
    background_tasks.add_task(
        notifications.send_silent_message, data=data, tokens=tokens
    )


@router.patch("/message", status_code=status.HTTP_204_NO_CONTENT)
async def edit_message(
    patch: schemas.MessagePatch,
    background_tasks: BackgroundTasks,
    user: schemas.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    db_message = crud.get_message(db, patch.message_id)
    if db_message.author_id != user.id:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="User is not the author of the message",
        )
    new_message = crud.edit_message(db, db_message, patch.text)
    if new_message:
        db_event = await event_exists(db, db_message.event_id, load_users=True)
        tokens = notifications.get_tokens_for_event(
            db_event, [user.id], force_notify=True
        )
        data = {
            "event_id": db_event.id,
            "message_id": db_message.id,
            "text": new_message.text,
            "action": NotificationAction.MESSAGE_MODIFIED,
        }
        background_tasks.add_task(
            notifications.send_silent_message, data=data, tokens=tokens
        )


@router.post("/message/add-reaction", status_code=status.HTTP_201_CREATED)
async def react_to_message(
    reaction: schemas.MessageReactionCreate,
    background_tasks: BackgroundTasks,
    user: schemas.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    db_message = crud.get_message(db, reaction.message_id)
    await user_has_access_rights(db, user.id, db_message.event_id)
    crud.add_message_reaction(
        db, user_id=user.id, message_id=reaction.message_id, emoji=reaction.emoji
    )
    db_event = crud.get_event_with_users(db, db_message.event_id)
    tokens = notifications.get_tokens_for_event(db_event, [user.id], force_notify=True)
    data = {
        "event_id": db_event.id,
        "message_id": db_message.id,
        "user_id": user.id,
        "emoji": reaction.emoji,
        "action": NotificationAction.MESSAGE_REACTION_ADDED,
    }
    background_tasks.add_task(
        notifications.send_silent_message, data=data, tokens=tokens
    )


@router.post("/message/delete-reaction", status_code=status.HTTP_204_NO_CONTENT)
async def delete_message_reaction(
    message_id: schemas.MessageId,
    background_tasks: BackgroundTasks,
    user: schemas.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    crud.delete_message_reaction(db, user.id, message_id.message_id)
    db_message = crud.get_message(db, message_id.message_id)
    db_event = crud.get_event_with_users(db, db_message.event_id)
    tokens = notifications.get_tokens_for_event(db_event, [user.id], force_notify=True)
    data = {
        "event_id": db_event.id,
        "message_id": db_message.id,
        "user_id": user.id,
        "action": NotificationAction.MESSAGE_REACTION_DELETED,
    }
    background_tasks.add_task(
        notifications.send_silent_message, data=data, tokens=tokens
    )
