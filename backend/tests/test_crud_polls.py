from datetime import datetime, timedelta, UTC
import pytest
from sqlalchemy.exc import IntegrityError

from src.crud.polls import (
    create_poll,
    patch_poll,
    create_option,
    edit_option,
    patch_option,
    create_vote,
    edit_vote,
    delete_votes,
)
from src import enums, schemas
from .utils import db


# POLLS


def test_create_poll_no_option(db):
    """ "Poll is correctly created without options"""
    user_id = 1
    poll = schemas.PollCreate(
        event_id=1,
        title="Test Poll",
        quantified=True,
    )
    db_poll = create_poll(db, user_id=user_id, poll=poll)
    try:
        assert db_poll.creator_id == user_id
        assert db_poll.event_id == poll.event_id
        assert db_poll.title == poll.title
        assert db_poll.options == []
        assert db_poll.poll_type == poll.poll_type
        assert db_poll.opened_at is None
        assert db_poll.closed_at is None
        assert db_poll.quantified == poll.quantified
        assert db_poll.multiple_choice is True
    finally:
        db.delete(db_poll)
        db.commit()


def test_create_poll_with_options(db):
    "Poll is correctly created with simple options"
    user_id = 1
    options = [
        schemas.PollOptionCreateNoId(name="Option 1"),
        schemas.PollOptionCreateNoId(name="Option 2"),
    ]
    poll = schemas.PollCreate(
        event_id=1,
        title="Test Poll",
        options=options,
    )
    db_poll = create_poll(db, user_id=user_id, poll=poll)
    try:
        assert len(db_poll.options) == len(options)
        for option in db_poll.options:
            assert option.name in [o.name for o in options]
    finally:
        db.delete(db_poll)
        db.commit()


def test_patch_poll_open(db):
    """Poll is opened then closed successfully"""
    user_id = 1
    event_id = 1
    poll = schemas.PollCreate(event_id=event_id, title="Test Poll")
    db_poll = create_poll(db, user_id=user_id, poll=poll)
    try:
        assert db_poll.opened_at is None
        assert db_poll.closed_at is None
        patch = schemas.PollPatch(event_id=event_id, poll_id=db_poll.id, open=True)
        patch_poll(db, patch)
        db.refresh(db_poll)
        assert datetime.now(UTC) - db_poll.opened_at < timedelta(seconds=1)
        assert db_poll.closed_at is None
        patch = schemas.PollPatch(event_id=event_id, poll_id=db_poll.id, open=False)
        patch_poll(db, patch)
        db.refresh(db_poll)
        assert db_poll.opened_at is not None
        assert datetime.now(UTC) - db_poll.closed_at < timedelta(seconds=1)
    finally:
        db.delete(db_poll)
        db.commit()


def test_patch_poll(db):
    """Poll properties are changed successfully"""
    user_id = 1
    event_id = 1
    poll = schemas.PollCreate(event_id=event_id, title="Test Poll")
    db_poll = create_poll(db, user_id=user_id, poll=poll)
    new_title = "Super new title"
    patch = schemas.PollPatch(
        event_id=event_id, poll_id=db_poll.id, title=new_title, quantified=True
    )
    patch_poll(db, patch)
    db.refresh(db_poll)
    try:
        assert db_poll.opened_at is None
        assert db_poll.closed_at is None
        assert db_poll.multiple_choice == poll.multiple_choice
        assert db_poll.quantified is True
        assert db_poll.title == new_title
    finally:
        db.delete(db_poll)
        db.commit()


# OPTIONS


def test_create_option_poll_nonexistent(db):
    option = schemas.PollOptionCreate(poll_id=1000, name="myop")
    with pytest.raises(IntegrityError):
        create_option(db, option)


def test_create_option(db):
    poll = schemas.PollCreate(event_id=1, title="Test Poll")
    db_poll = create_poll(db, user_id=1, poll=poll)

    option = schemas.PollOptionCreate(
        poll_id=db_poll.id,
        name="My super option",
        location="Paris",
        url="someurl",
        price=25.50,
        currency="EUR",
        start=datetime(year=2024, month=3, day=21),
        end=datetime(year=2024, month=3, day=25),
        quantity=100,
    )

    db_option = create_option(db, option)
    try:
        assert db_option.poll_id == option.poll_id
        assert db_option.name == option.name
        assert db_option.location == option.location
        assert db_option.url == option.url
        assert db_option.price == option.price
        assert db_option.currency == option.currency
        assert db_option.start == option.start
        assert db_option.end == option.end
        assert db_option.quantity == option.quantity
    finally:
        db.delete(db_poll)
        db.commit()


def test_edit_option(db):
    poll = schemas.PollCreate(event_id=1, title="Test Poll")
    db_poll = create_poll(db, user_id=1, poll=poll)

    option = schemas.PollOptionCreate(
        poll_id=db_poll.id,
        name="My super option",
        location="Paris",
        url="someurl",
        price=25.50,
        currency="EUR",
        start=datetime(year=2024, month=3, day=21),
        end=datetime(year=2024, month=3, day=25),
        quantity=100,
    )
    db_option = create_option(db, option)

    new_option = schemas.PollOptionEdit(
        id=db_option.id,
        name="New name",
        location="London",
        url="anotherurl",
        price=11.87,
        currency="USD",
        start=datetime(year=2024, month=3, day=11),
        end=datetime(year=2024, month=3, day=11, hour=6),
        quantity=29,
    )

    db_option = edit_option(db, new_option)
    try:
        assert db_option.name == new_option.name
        assert db_option.location == new_option.location
        assert db_option.url == new_option.url
        assert db_option.price == new_option.price
        assert db_option.currency == new_option.currency
        assert db_option.start == new_option.start
        assert db_option.end == new_option.end
        assert db_option.quantity == new_option.quantity
    finally:
        db.delete(db_poll)
        db.commit()


def test_patch_option(db):
    poll = schemas.PollCreate(event_id=1, title="Test Poll")
    db_poll = create_poll(db, user_id=1, poll=poll)

    option = schemas.PollOptionCreate(poll_id=db_poll.id, name="My super option")
    db_option = create_option(db, option)
    patch = schemas.PollOptionPatch(
        poll_id=db_poll.id,
        option_id=db_option.id,
        status=enums.PollOptionStatus.DISCARDED,
    )
    patch_option(db, patch)
    db.refresh(db_option)
    assert db_option.status == enums.PollOptionStatus.DISCARDED
    patch = schemas.PollOptionPatch(
        poll_id=db_poll.id,
        option_id=db_option.id,
        status=enums.PollOptionStatus.SELECTED,
    )
    patch_option(db, patch)
    db.refresh(db_option)
    assert db_option.status == enums.PollOptionStatus.SELECTED


# VOTES


def test_create_vote_poll_nonexistent(db):
    vote = schemas.PollVoteEdit(poll_id=200, option_id=5, user_id=1)
    with pytest.raises(IntegrityError):
        create_vote(db, vote)


def test_create_vote_option_nonexistent(db):
    poll = schemas.PollCreate(event_id=1, title="Test Poll")
    db_poll = create_poll(db, user_id=1, poll=poll)
    vote = schemas.PollVoteEdit(poll_id=db_poll.id, option_id=5, user_id=1)
    with pytest.raises(IntegrityError):
        create_vote(db, vote)


def test_create_vote_option_no_quantity(db):
    user_id = 2
    poll = schemas.PollCreate(event_id=1, title="Test Poll")
    db_poll = create_poll(db, user_id=user_id, poll=poll)
    option = schemas.PollOptionCreate(poll_id=db_poll.id, name="My super option")
    db_option = create_option(db, option)
    vote = schemas.PollVoteEdit(
        poll_id=db_poll.id, option_id=db_option.id, user_id=user_id
    )
    db_vote = create_vote(db, vote)
    db.refresh(db_option)
    try:
        assert db_vote.quantity is None
        assert len(db_option.votes) == 1
        # with pytest.raises(IntegrityError):
        #    create_vote(db, vote)
    finally:
        db.delete(db_poll)
        db.commit()


def test_create_vote_option_quantity(db):
    user_id = 2
    quantity = 4
    poll = schemas.PollCreate(event_id=1, title="Test Poll")
    db_poll = create_poll(db, user_id=user_id, poll=poll)
    option = schemas.PollOptionCreate(poll_id=db_poll.id, name="My super option")
    db_option = create_option(db, option)
    vote = schemas.PollVoteEdit(
        poll_id=db_poll.id, option_id=db_option.id, user_id=user_id, quantity=quantity
    )
    db_vote = create_vote(db, vote)
    try:
        assert db_vote.quantity == quantity
    finally:
        db.delete(db_poll)
        db.commit()


def test_edit_vote(db):
    user_id = 2
    quantity = 4
    poll = schemas.PollCreate(event_id=1, title="Test Poll")
    db_poll = create_poll(db, user_id=user_id, poll=poll)
    option = schemas.PollOptionCreate(poll_id=db_poll.id, name="My super option")
    db_option = create_option(db, option)
    vote = schemas.PollVoteEdit(
        poll_id=db_poll.id, option_id=db_option.id, user_id=user_id
    )
    db_vote = create_vote(db, vote)
    try:
        assert db_vote.quantity is None
        db_vote = edit_vote(db, db_vote, quantity)
        assert db_vote.quantity == quantity
    finally:
        db.delete(db_poll)
        db.commit()


def test_delete_votes(db):
    poll = schemas.PollCreate(event_id=1, title="Test Poll")
    db_poll = create_poll(db, user_id=1, poll=poll)
    options = [
        schemas.PollOptionCreate(poll_id=db_poll.id, name="Option 1"),
        schemas.PollOptionCreate(poll_id=db_poll.id, name="Option 2"),
        schemas.PollOptionCreate(poll_id=db_poll.id, name="Option 3"),
    ]
    ids = []
    for option in options:
        db_option = create_option(db, option)
        ids.append(db_option.id)

    for option_id in ids:
        vote = schemas.PollVoteEdit(
            poll_id=db_poll.id,
            option_id=option_id,
            user_id=1,
        )
        create_vote(db, vote)
        vote = schemas.PollVoteEdit(
            poll_id=db_poll.id,
            option_id=option_id,
            user_id=2,
        )
        create_vote(db, vote)

    delete_votes(db, user_id=2, options_ids=ids[:2])
    db.refresh(db_poll)
    try:
        for option in db_poll.options:
            if option.id in ids[:2]:
                assert len(option.votes) == 1
                option.votes[0].user_id == 1
            else:
                assert len(option.votes) == 2
    finally:
        db.delete(db_poll)
        db.commit()
