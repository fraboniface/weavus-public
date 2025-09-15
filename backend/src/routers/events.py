import base64
import uuid

from fastapi import APIRouter, BackgroundTasks, Depends, HTTPException, status
from sqlalchemy.orm import Session
from .. import cloud, crud, notifications, schemas
from ..enums import MediaType, MediaVersionType, NotificationAction
from ..dependencies import (
    check_currency_code,
    check_event_dates,
    check_user_rights,
    event_exists,
    get_current_user,
    get_db,
    user_has_access_rights,
    user_has_admin_rights,
)


router = APIRouter()


@router.get("/event/{event_id}", response_model=schemas.Event)
async def get_event(
    event_id: int,
    user: schemas.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    db_event = await event_exists(db, event_id, load_users=True)
    await user_has_access_rights(db, user.id, event_id)
    return db_event


@router.get("/events/{public_id}", response_model=schemas.PartialEvent)
async def get_event_by_public_id(
    public_id: str,
    _: schemas.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    try:
        public_id_bytes = base64.urlsafe_b64decode(public_id)
        public_id_uuid = uuid.UUID(bytes=public_id_bytes)
    except:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST, detail="Invalid id"
        )
    db_event = crud.get_event_by_public_id(db, public_id_uuid)
    if db_event is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND, detail="Event does not exist"
        )
    # no other check since someone in possession of a public id
    # has the right to see the event while not being invited already
    returned_event = schemas.PartialEvent.model_validate(db_event)
    if returned_event.cover_media_id:
        db_media = crud.get_media(db, returned_event.cover_media_id)
        returned_event.cover = schemas.Media.model_validate(db_media)
    return returned_event


@router.get("/web/{public_id}", response_model=schemas.WebEvent)
async def get_web_event(public_id: str, db: Session = Depends(get_db)):
    try:
        public_id_bytes = base64.urlsafe_b64decode(public_id)
        public_id_uuid = uuid.UUID(bytes=public_id_bytes)
    except:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST, detail="Invalid id"
        )
    db_event = crud.get_event_by_public_id(db, public_id_uuid)
    if db_event is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Event does not exist",
        )

    num_invited = len(db_event.event_users)
    num_participants = 0
    organizers = []
    for user, ue in zip(db_event.users, db_event.event_users):
        if ue.is_organizer:
            fullname = user.firstname + " " + user.lastname
            organizers.append(fullname)
            num_participants += 1
        else:
            if ue.invitation_reply:
                num_participants += 1

    returned_event = schemas.WebEvent(
        title=db_event.title,
        is_group=db_event.is_group,
        start=db_event.start,
        end=db_event.end,
        all_day=db_event.all_day,
        location=db_event.location,
        description=db_event.description,
        organizers=organizers,
        num_invited=num_invited,
        num_participants=num_participants,
        centralized=db_event.centralized,
    )
    if db_event.cover_media_id:
        db_media = crud.get_media(db, db_event.cover_media_id)
        versions = {v.version: v for v in db_media.versions}
        light = versions.get(
            MediaVersionType.light, versions.get(MediaVersionType.original)
        )
        returned_event.cover = light.url
        thumbnail = versions.get(
            MediaVersionType.small, versions.get(MediaVersionType.original)
        )
        returned_event.cover_thumbnail = thumbnail.url
        returned_event.cover_thumbnail_width = thumbnail.width
        returned_event.cover_thumbnail_height = thumbnail.height
    return returned_event


@router.post(
    "/event",
    status_code=status.HTTP_201_CREATED,
    response_model=schemas.Event,
)
async def create_event(
    event: schemas.EventCreate,
    background_tasks: BackgroundTasks,
    user: schemas.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    check_event_dates(event)
    db_event = crud.create_event(
        db=db,
        user_id=user.id,
        event=event,
        currency=user.preferred_currency,
    )
    tokens = notifications.get_tokens_for_event(db_event, [user.id])

    if event.is_group:
        action = NotificationAction.GROUP_CREATED
    else:
        action = NotificationAction.EVENT_CREATED

    background_tasks.add_task(
        notifications.notify_event,
        event=db_event,
        editor=user,
        action=action,
        tokens=tokens,
    )
    return db_event


@router.put("/event", response_model=schemas.Event)
async def update_event(
    event: schemas.EventUpdate,
    background_tasks: BackgroundTasks,
    user: schemas.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    check_event_dates(event)
    db_event = await event_exists(db, event.id)
    # start check for user rights
    if db_event.centralized:
        user_event = await user_has_access_rights(db, user.id, event.id)
        if not user_event.is_organizer:
            if db_event.guests_can_invite:
                # in this case, the only action allowed is adding new guests
                info_changed, _ = crud.event_info_changed(db_event, event)
                old_users_ids = set([u.id for u in db_event.users])
                new_users_ids = set(event.users_ids)
                users_removed = not new_users_ids.issuperset(old_users_ids)
                if info_changed or users_removed:
                    raise HTTPException(
                        status_code=status.HTTP_403_FORBIDDEN,
                        detail="User can only add guests",
                    )
            else:
                raise HTTPException(
                    status_code=status.HTTP_403_FORBIDDEN,
                    detail="User doesn't have admin rights",
                )
    else:
        await user_has_access_rights(db, user.id, event.id)
    # end check for user rights

    # actually update the event
    guests_before = db_event.users
    new_db_event, should_notify = crud.update_event(
        db,
        user_id=user.id,
        event=event,
        db_event=db_event,
    )

    # handle notifications
    guests_after = new_db_event.users
    guests_remaining = set(guests_after).intersection(guests_before)
    guests_added = set(guests_after).difference(guests_before)
    excluded_ids_update = [u.id for u in guests_added] + [user.id]
    tokens_update = notifications.get_tokens_for_event(
        new_db_event, excluded_ids_update
    )
    excluded_ids_create = [u.id for u in guests_remaining] + [user.id]
    tokens_create = notifications.get_tokens_for_event(
        new_db_event, excluded_ids_create
    )

    # we assume is_group cannot be modified
    # note that crud.update_event does not edit it
    if new_db_event.is_group:
        create_action = NotificationAction.GROUP_CREATED
        update_action = NotificationAction.GROUP_RENAMED
    else:
        # TODO: once all users have an app version that supports the new NotificationAction values,
        # use them when relevant instead of EVENT_UPDATED
        create_action = NotificationAction.EVENT_CREATED
        update_action = NotificationAction.EVENT_UPDATED

    if should_notify:
        background_tasks.add_task(
            notifications.notify_event,
            event=db_event,
            editor=user,
            action=update_action,
            tokens=tokens_update,
        )
    background_tasks.add_task(
        notifications.notify_event,
        event=db_event,
        editor=user,
        action=create_action,
        tokens=tokens_create,
    )
    return new_db_event


@router.patch("/event/settings", response_model=schemas.Event)
async def patch_event(
    patch: schemas.EventSettingsPatch,
    user: schemas.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    db_event = await event_exists(db, patch.event_id)
    await user_has_admin_rights(db, user.id, patch.event_id)
    new_db_event = crud.patch_event_settings(db, patch, db_event)
    return new_db_event


@router.delete("/event/{event_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_event(
    event_id: int,
    background_tasks: BackgroundTasks,
    user: schemas.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    db_event = await event_exists(db, event_id, load_users=True)
    await user_has_admin_rights(db, user.id, event_id)
    background_tasks.add_task(
        cloud.delete_objects,
        objects_urls=[v.url for m in db_event.media for v in m.versions],
    )
    tokens = notifications.get_tokens_for_event(db_event, [user.id])
    crud.delete_event(db, event=db_event)
    background_tasks.add_task(
        notifications.notify_event,
        event=db_event,
        editor=user,
        action=NotificationAction.EVENT_DELETED,
        tokens=tokens,
    )


@router.patch("/event/cover", status_code=status.HTTP_204_NO_CONTENT)
@router.put("/event/cover", status_code=status.HTTP_204_NO_CONTENT)
async def set_cover(
    payload: schemas.CoverImageData,
    user: schemas.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    db_event = await event_exists(db, payload.event_id)
    await check_user_rights(db, user.id, db_event)
    if payload.media_id:
        db_media = crud.get_media(db, payload.media_id)
        if db_media is None:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Media object does not exist",
            )
        if db_media.media_type != MediaType.image:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST, detail="Media must be an image"
            )
    crud.set_cover_image(db, event=db_event, media_id=payload.media_id)


@router.patch("/event/currency", status_code=status.HTTP_204_NO_CONTENT)
async def set_currency(
    event_id: int,
    currency: str,
    user: schemas.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    check_currency_code(currency)
    db_event = await event_exists(db, event_id)
    await check_user_rights(db, user.id, db_event)
    crud.set_event_currency(db, event=db_event, currency=currency)
