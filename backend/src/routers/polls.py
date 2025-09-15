from fastapi import APIRouter, BackgroundTasks, Depends, HTTPException, status
from sqlalchemy.orm import Session
from .. import crud, notifications, schemas
from ..enums import NotificationAction
from ..dependencies import (
    check_user_rights,
    get_current_user,
    get_db,
    user_has_access_rights,
    user_has_admin_rights,
)


router = APIRouter()


@router.get("/poll/{poll_id}", response_model=schemas.Poll)
async def get_poll(
    poll_id: int,
    user: schemas.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    db_poll = crud.get_poll(db=db, poll_id=poll_id)
    await user_has_access_rights(db, user.id, db_poll.event_id)
    return db_poll


@router.post("/poll", status_code=status.HTTP_201_CREATED, response_model=schemas.Poll)
async def create_poll(
    poll: schemas.PollCreate,
    background_tasks: BackgroundTasks,
    user: schemas.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    db_event = crud.get_event_with_users(db, poll.event_id)
    await check_user_rights(db, user.id, db_event)
    db_poll = crud.create_poll(db=db, user_id=user.id, poll=poll)
    tokens = notifications.get_tokens_for_event(db_event, excluded_ids=[user.id])
    background_tasks.add_task(
        notifications.notify_poll,
        event=db_event,
        poll=db_poll,
        author=user,
        action=NotificationAction.POLL_CREATED,
        tokens=tokens,
    )
    return db_poll


@router.patch("/poll")
async def patch_poll(
    patch: schemas.PollPatch,
    background_tasks: BackgroundTasks,
    user: schemas.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    db_event = crud.get_event_with_users(db, patch.event_id)
    await check_user_rights(db, user.id, db_event)
    db_poll = crud.patch_poll(db=db, patch=patch)
    tokens = notifications.get_tokens_for_event(db_event, [user.id])
    data = {
        "event_id": db_event.id,
        "poll_id": db_poll.id,
        "action": NotificationAction.POLL_PATCHED,
    }
    background_tasks.add_task(
        notifications.send_silent_message, tokens=tokens, data=data
    )
    return db_poll


@router.delete("/poll/{poll_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_poll(
    poll_id: int,
    background_tasks: BackgroundTasks,
    user: schemas.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    db_poll = crud.get_poll(db, poll_id)
    if db_poll:
        db_event = crud.get_event_with_users(db, db_poll.event_id)
        await check_user_rights(db, user.id, db_event)
        crud.delete_poll(db, db_poll)
        tokens = notifications.get_tokens_for_event(db_event, [user.id])
        background_tasks.add_task(
            notifications.notify_poll,
            event=db_event,
            poll=db_poll,
            author=user,
            action=NotificationAction.POLL_DELETED,
            tokens=tokens,
        )


@router.post(
    "/poll/option",
    status_code=status.HTTP_201_CREATED,
    response_model=schemas.PollOption,
)
async def add_option(
    option: schemas.PollOptionCreate,
    background_tasks: BackgroundTasks,
    user: schemas.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    db_poll = await _check_access(db, user.id, option.poll_id)
    db_option = crud.create_option(db=db, option=option)
    db_event = crud.get_event_with_users(db, db_poll.event_id)
    tokens = notifications.get_tokens_for_event(db_event, [user.id])
    data = {
        "event_id": db_event.id,
        "poll_id": db_poll.id,
        "action": NotificationAction.POLL_OPTION_CREATED,
    }
    background_tasks.add_task(
        notifications.send_silent_message, data=data, tokens=tokens
    )
    return db_option


@router.put("/poll/option", response_model=schemas.PollOption)
async def edit_poll_option(
    option: schemas.PollOptionEdit,
    background_tasks: BackgroundTasks,
    user: schemas.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    db_option = crud.get_option(db, option.id)
    db_poll = await _check_access(db, user.id, db_option.poll_id)
    db_option = crud.edit_option(db=db, option=option)
    db_event = crud.get_event_with_users(db, db_poll.event_id)
    tokens = notifications.get_tokens_for_event(db_event, [user.id])
    data = {
        "event_id": db_event.id,
        "poll_id": db_poll.id,
        "action": NotificationAction.POLL_OPTION_EDITED,
    }
    background_tasks.add_task(
        notifications.send_silent_message, data=data, tokens=tokens
    )
    return db_option


@router.delete("/poll/option/{option_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_option(
    option_id: int,
    background_tasks: BackgroundTasks,
    user: schemas.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    db_option = crud.get_option(db, option_id)
    if db_option is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Poll option not found",
        )
    db_poll = await _check_access(db, user.id, db_option.poll_id)
    crud.delete_option(db=db, option_id=option_id)
    db_event = crud.get_event_with_users(db, db_poll.event_id)
    tokens = notifications.get_tokens_for_event(db_event, [user.id])
    data = {
        "poll_id": db_poll.id,
        "event_id": db_poll.event_id,
        "option_id": option_id,
        "action": NotificationAction.POLL_OPTION_DELETED,
    }
    background_tasks.add_task(
        notifications.send_silent_message, data=data, tokens=tokens
    )


@router.patch("/poll/option")
async def patch_option(
    patch: schemas.PollOptionPatch,
    background_tasks: BackgroundTasks,
    user: schemas.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    db_poll = await _check_access(db, user.id, patch.poll_id)
    crud.patch_option(db=db, patch=patch)
    db_event = crud.get_event_with_users(db, db_poll.event_id)
    tokens = notifications.get_tokens_for_event(db_event, [user.id])
    data = {
        "poll_id": patch.poll_id,
        "event_id": db_poll.event_id,
        "option_id": patch.option_id,
        "status": patch.status,
        "action": NotificationAction.POLL_OPTION_PATCHED,
    }
    background_tasks.add_task(
        notifications.send_silent_message, data=data, tokens=tokens
    )


@router.post("/vote", response_model=schemas.PollVote)
async def create_vote(
    vote: schemas.PollVoteEdit,
    background_tasks: BackgroundTasks,
    user: schemas.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    need_admin = vote.user_id is not None and vote.user_id != user.id
    if vote.user_id is None:
        vote.user_id = user.id
    db_poll = await _check_access(db, user.id, vote.poll_id, admin=need_admin)

    db_vote = crud.get_vote(db, vote.user_id, vote.option_id)
    if db_vote:
        action = NotificationAction.POLL_VOTE_EDITED
        if db_vote.quantity != vote.quantity:
            db_vote = crud.edit_vote(db, db_vote, vote.quantity)

    else:
        action = NotificationAction.POLL_VOTE_CREATED
        db_vote = crud.create_vote(db=db, vote=vote)
        if not db_poll.multiple_choice:
            options_ids = [o.id for o in db_poll.options if o.id != vote.option_id]
            crud.delete_votes(db, user_id=user.id, options_ids=options_ids)

    db_event = crud.get_event_with_users(db, db_poll.event_id)
    tokens = notifications.get_tokens_for_event(db_event, [user.id])
    data = {
        "poll_id": vote.poll_id,
        "event_id": db_poll.event_id,
        "option_id": vote.option_id,
        "user_id": vote.user_id,
        "action": action,
    }
    if vote.quantity:
        data["quantity"] = vote.quantity
    background_tasks.add_task(
        notifications.send_silent_message, data=data, tokens=tokens
    )
    return db_vote


@router.delete("/vote", status_code=status.HTTP_204_NO_CONTENT)
async def delete_vote(
    option_id: int,
    background_tasks: BackgroundTasks,
    user_id: int | None = None,
    user: schemas.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    db_option = crud.get_option(db, option_id)
    if db_option is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Poll option not found",
        )
    need_admin = user_id is not None and user_id != user.id
    if user_id is None:
        user_id = user.id
    db_poll = await _check_access(db, user.id, db_option.poll_id, admin=need_admin)
    crud.delete_votes(db=db, user_id=user_id, options_ids=[option_id])

    db_event = crud.get_event_with_users(db, db_poll.event_id)
    tokens = notifications.get_tokens_for_event(db_event, [user.id])
    data = {
        "poll_id": db_poll.id,
        "event_id": db_poll.event_id,
        "option_id": option_id,
        "user_id": user_id,
        "action": NotificationAction.POLL_VOTE_DELETED,
    }
    background_tasks.add_task(
        notifications.send_silent_message, data=data, tokens=tokens
    )


async def _check_access(db: Session, user_id: int, poll_id: int, admin: bool = False):
    db_poll = crud.get_poll(db, poll_id)
    if db_poll is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND, detail="Poll not found"
        )
    if admin:
        await user_has_admin_rights(db, user_id, db_poll.event_id)
    else:
        await user_has_access_rights(db, user_id, db_poll.event_id)
    return db_poll
