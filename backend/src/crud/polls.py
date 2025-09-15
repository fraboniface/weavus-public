from datetime import datetime, UTC
from sqlalchemy import select, delete
from sqlalchemy.orm import Session

from .. import models, schemas
from ..enums import PollType

# POLLS


def get_poll(db: Session, poll_id: int) -> models.Poll | None:
    return db.get(models.Poll, poll_id)


def create_poll(db: Session, user_id: int, poll: schemas.PollCreate) -> models.Poll:
    db_poll = models.Poll(
        **{k: v for k, v in poll.model_dump().items() if k not in ["options"]}
    )
    creation_time = datetime.now(UTC)
    db_poll.created_at = creation_time
    db_poll.creator_id = user_id
    if poll.poll_type == PollType.STANDARD and poll.options:
        db_poll.opened_at = creation_time
    db.add(db_poll)
    db.commit()

    if poll.options:
        for option in poll.options:
            op = models.PollOption(**option.model_dump(), poll_id=db_poll.id)
            op.created_at = creation_time
            db.add(op)

    db.commit()
    db.refresh(db_poll)
    return db_poll


def patch_poll(db: Session, patch: schemas.PollPatch) -> None:
    db_poll = get_poll(db, patch.poll_id)
    if db_poll:
        if patch.title:
            db_poll.title = patch.title

        if patch.open is True:
            db_poll.opened_at = datetime.now(UTC)
        elif patch.open is False:
            db_poll.closed_at = datetime.now(UTC)
        # else open is None -> do nothing

        if patch.multiple_choice is not None:
            db_poll.multiple_choice = patch.multiple_choice

        if patch.quantified is not None:
            db_poll.quantified = patch.quantified

        db.commit()
        db.refresh(db_poll)
        return db_poll


def delete_poll(db: Session, poll: models.Poll) -> None:
    db.delete(poll)
    db.commit()


# OPTIONS


def get_option(db: Session, option_id: int) -> models.PollOption | None:
    return db.get(models.PollOption, option_id)


def create_option(db: Session, option: schemas.PollOptionCreate) -> models.PollOption:
    db_option = models.PollOption(**option.model_dump())
    db_option.created_at = datetime.now(UTC)
    db.add(db_option)
    db.commit()
    db.refresh(db_option)
    return db_option


def edit_option(db: Session, option: schemas.PollOption) -> models.PollOption | None:
    db_option = get_option(db, option.id)
    if db_option:
        db_option.name = option.name
        db_option.description = option.description
        db_option.location = option.location
        db_option.url = option.url
        db_option.image_url = option.image_url
        db_option.price = option.price
        db_option.currency = option.currency
        db_option.start = option.start
        db_option.end = option.end
        db_option.quantity = option.quantity
        db.commit()
        db.refresh(db_option)
    return db_option


def patch_option(db: Session, patch: schemas.PollOptionPatch):
    db_option = get_option(db, patch.option_id)
    if db_option:
        db_option.status = patch.status
        db.commit()


def delete_option(db: Session, option_id: int) -> None:
    stmt = delete(models.PollOption).filter_by(id=option_id)
    db.execute(stmt)
    db.commit()


# votes


def get_vote(db: Session, user_id: int, option_id: int):
    stmt = select(models.PollVote).filter_by(user_id=user_id, option_id=option_id)
    return db.execute(stmt).scalar()


def create_vote(db: Session, vote: schemas.PollVoteEdit) -> models.PollVote:
    d = vote.model_dump()
    del d["poll_id"]
    db_vote = models.PollVote(**d)
    db_vote.created_at = datetime.now(UTC)
    db.add(db_vote)
    db.commit()
    db.refresh(db_vote)
    return db_vote


def edit_vote(
    db: Session, db_vote: models.PollVote, quantity: int | None
) -> models.PollVote:
    db_vote.quantity = quantity
    db.commit()
    db.refresh(db_vote)
    return db_vote


def delete_votes(db: Session, user_id: int, options_ids: list[int]):
    if options_ids:
        if not isinstance(options_ids, list):
            options_ids = [options_ids]
        stmt = delete(models.PollVote).where(
            models.PollVote.user_id == user_id,
            models.PollVote.option_id.in_(options_ids),
        )
        db.execute(stmt)
        db.commit()
