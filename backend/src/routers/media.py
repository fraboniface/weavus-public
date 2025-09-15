from fastapi import APIRouter, BackgroundTasks, Depends, HTTPException, status
from sqlalchemy.orm import Session
from .. import cloud, crud, notifications, schemas
from ..dependencies import (
    event_exists,
    get_current_user,
    get_db,
    user_has_access_rights,
)


router = APIRouter()


@router.get("/media/{media_id}", response_model=schemas.Media)
async def get_media(
    media_id: int,
    user: schemas.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    db_media = crud.get_media(db, media_id)
    if db_media is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="The requested media element does not exist",
        )
    await user_has_access_rights(db, user.id, db_media.event_id)
    return db_media


@router.post("/get-media-group", response_model=list[schemas.Media])
async def get_media_group(
    media_group: schemas.MediaGroup,
    user: schemas.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    db_media_list = crud.get_multiple_media(db, media_group.media_ids)
    if not db_media_list:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="The requested elements do not exist",
        )
    await user_has_access_rights(db, user.id, db_media_list[0].event_id)
    return db_media_list


@router.post(
    "/media",
    status_code=status.HTTP_201_CREATED,
    response_model=schemas.Media,
)
async def new_media(
    media: schemas.MediaCreate,
    user: schemas.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    await event_exists(db, media.event_id)
    await user_has_access_rights(db, user.id, media.event_id)
    db_media = crud.create_media(db, media, user.id)
    return db_media


@router.post("/media-notify")
async def notify_media(
    media_group: schemas.MediaGroup,
    background_tasks: BackgroundTasks,
    user=Depends(get_current_user),
    db: Session = Depends(get_db),
):
    db_event = await event_exists(db, media_group.event_id, load_users=True)
    await user_has_access_rights(db, user.id, media_group.event_id)
    tokens = notifications.get_tokens_for_event(db_event, [user.id])
    background_tasks.add_task(
        notifications.notify_media,
        event=db_event,
        media_group=media_group,
        author=user,
        tokens=tokens,
    )


@router.delete("/media/{media_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_media(
    media_id: int,
    background_tasks: BackgroundTasks,
    user: schemas.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    db_media = crud.get_media(db, media_id)
    if db_media:
        if db_media.author_id == user.id:
            crud.dereference_media_from_messages(db, db_media.id)
            background_tasks.add_task(
                cloud.delete_objects, [v.url for v in db_media.versions]
            )
            crud.delete_media(db, db_media)
        else:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="No permission to delete this file",
            )


@router.delete("/media-version", status_code=status.HTTP_204_NO_CONTENT)
async def cancel_upload(
    delete_object: schemas.MediaVersionDelete,
    background_tasks: BackgroundTasks,
    user: schemas.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """
    Cancels the upload of a media version if the upload of another version of the same media failed.
    WARNING: potential security backdoor.
    Allows anyone with access to an event to delete an object whose url is known.
    2 securities: knowing an unaccessible and unguessable url, and must be invited to the event
    This function is called before versions are saved to the DB.
    """
    await user_has_access_rights(db, user.id, delete_object.event_id)
    background_tasks.add_task(cloud.delete_object, delete_object.url)


@router.post("/get-storage-access")
def get_storage_access(
    object_name: schemas.StorageObjectName, _: schemas.User = Depends(get_current_user)
):
    response = cloud.generate_s3_signed_url(object_name.object_name)
    return {"url": response["url"], "fields": response["fields"]}
