from datetime import datetime
import uuid

from typing_extensions import Annotated
from sqlalchemy import CHAR, DateTime, Enum, ForeignKey, String
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import DeclarativeBase, Mapped, mapped_column, relationship

from .enums import (
    ExpenseType,
    MediaType,
    MediaVersionType,
    MessageType,
    PollType,
    PollOptionStatus,
    Participation,
)

MAX_FIRSTNAME_LENGTH = 30
MAX_LASTNAME_LENGTH = 50


class Base(DeclarativeBase):
    def __repr__(self):
        return str(vars(self))


IntPK = Annotated[int, mapped_column(primary_key=True)]
UserFK = Annotated[int, mapped_column(ForeignKey("users.id"))]
EventFK = Annotated[
    int, mapped_column(ForeignKey("events.id", ondelete="cascade"), index=True)
]
CurrencyCode = Annotated[str, mapped_column(CHAR(3))]


class User(Base):
    __tablename__ = "users"

    id: Mapped[IntPK]
    username: Mapped[str] = mapped_column(unique=True, index=True)

    created_at: Mapped[datetime]
    last_seen: Mapped[datetime | None]  # set to non-nullable once updated for all users
    last_seen_special_chat: Mapped[datetime | None]
    app_registration_token: Mapped[str | None]
    app_registration_token_timestamp: Mapped[datetime | None]
    refresh_token: Mapped[uuid.UUID | None] = mapped_column(UUID(as_uuid=True))
    deleted_at: Mapped[datetime | None]
    delete_data: Mapped[bool | None]

    firstname: Mapped[str] = mapped_column(String(MAX_FIRSTNAME_LENGTH))
    lastname: Mapped[str] = mapped_column(String(MAX_LASTNAME_LENGTH))
    birthdate: Mapped[datetime | None]
    profile_picture: Mapped[str | None]
    language: Mapped[str] = mapped_column(String(10))
    preferred_currency: Mapped[CurrencyCode]

    user_events: Mapped[list["UserEvent"]] = relationship(
        back_populates="user", cascade="all, delete, delete-orphan"
    )

    feedbacks: Mapped[list["Feedback"]] = relationship()

    @property
    def events(self):
        return [ue.event for ue in self.user_events]


class Event(Base):
    __tablename__ = "events"

    id: Mapped[IntPK]
    parent_id: Mapped[int | None] = mapped_column(
        ForeignKey("events.id", ondelete="cascade")
    )
    is_group: Mapped[bool]
    public_id: Mapped[
        str
    ]  # TODO: delete when all users have app version >= 0.6.1 (after testing)
    public_id_uuid: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True),
        unique=True,
        index=True,
    )  # TODO: rename public_id when above public_id is deleted

    created_at: Mapped[datetime]
    last_updated: Mapped[datetime | None]
    creator_id: Mapped[UserFK]
    updated_by_id: Mapped[UserFK | None]

    # MAIN EVENT DATA
    title: Mapped[str]
    cover_media_id: Mapped[int | None] = mapped_column(
        ForeignKey("media.id", name="events_cover_media_id_fkey", ondelete="set null")
    )
    description: Mapped[str | None]
    start: Mapped[datetime | None]
    end: Mapped[datetime | None]
    all_day: Mapped[bool | None]
    location: Mapped[str | None]
    currency: Mapped[CurrencyCode]

    # RIGHTS
    centralized: Mapped[bool]  # whether organization is centralized or decentralized
    # if centralized
    guests_can_invite: Mapped[bool]
    guests_can_see_guests: Mapped[bool]
    guests_can_send_messages: Mapped[bool]

    # RELATIONSHIPS
    event_users: Mapped[list["UserEvent"]] = relationship(
        back_populates="event", cascade="all, delete, delete-orphan"
    )
    messages: Mapped[list["Message"]] = relationship(
        cascade="all, delete, delete-orphan"
    )
    media: Mapped[list["Media"]] = relationship(
        cascade="all, delete, delete-orphan",
        foreign_keys="Media.event_id",
    )
    expenses: Mapped[list["Expense"]] = relationship(
        cascade="all, delete, delete-orphan"
    )
    polls: Mapped[list["Poll"]] = relationship(cascade="all, delete, delete-orphan")

    @property
    def users(self):
        return [ue.user for ue in self.event_users]


class UserEvent(Base):
    __tablename__ = "users_events"

    user_id: Mapped[int] = mapped_column(
        ForeignKey("users.id", ondelete="cascade"), primary_key=True
    )
    user: Mapped["User"] = relationship(back_populates="user_events")
    event_id: Mapped[int] = mapped_column(
        ForeignKey("events.id", ondelete="cascade"), primary_key=True, index=True
    )
    event: Mapped["Event"] = relationship(back_populates="event_users")

    # TODO: deprecate invitation_reply in favour of participation when all users have version >= 2.2.0
    invitation_reply: Mapped[bool | None]
    participation: Mapped[Participation] = mapped_column(
        Enum(Participation), default=Participation.INITIAL
    )
    reply_date: Mapped[datetime | None]
    is_organizer: Mapped[bool] = mapped_column(default=False)

    last_seen_info: Mapped[datetime | None]
    last_seen_chat: Mapped[datetime | None]
    last_seen_gallery: Mapped[datetime | None]

    notifications: Mapped[bool] = mapped_column(default=True)
    hide_event: Mapped[bool] = mapped_column(default=False)


class Message(Base):
    __tablename__ = "messages"

    id: Mapped[IntPK]
    event_id: Mapped[EventFK]
    author_id: Mapped[UserFK]
    message_type: Mapped[MessageType] = mapped_column(Enum(MessageType))
    sent_at: Mapped[datetime]  # user viewpoint
    saved_at: Mapped[datetime]  # db viewpoint
    modified: Mapped[bool] = mapped_column(default=False)
    media_id: Mapped[int | None] = mapped_column(
        ForeignKey("media.id", ondelete="set null")
    )
    text: Mapped[str] = mapped_column(default="")
    replied_message_id: Mapped[int | None] = mapped_column(
        ForeignKey("messages.id", ondelete="set null")
    )
    reactions: Mapped[list["MessageReaction"]] = relationship(
        cascade="all, delete, delete-orphan", lazy="joined"
    )


class MessageReaction(Base):
    __tablename__ = "message_reactions"

    message_id: Mapped[int] = mapped_column(
        ForeignKey("messages.id", ondelete="cascade"), primary_key=True
    )
    user_id: Mapped[int] = mapped_column(
        ForeignKey("users.id", ondelete="cascade"), primary_key=True
    )
    emoji: Mapped[str] = mapped_column(String(2))


class Media(Base):
    __tablename__ = "media"

    id: Mapped[IntPK]
    event_id: Mapped[EventFK]
    author_id: Mapped[UserFK]
    public_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), unique=True)
    media_type: Mapped[MediaType] = mapped_column(Enum(MediaType))
    uploaded_at: Mapped[datetime]
    taken_at: Mapped[datetime]
    latitude: Mapped[float | None]
    longitude: Mapped[float | None]
    in_message: Mapped[bool]
    show_in_gallery: Mapped[bool] = mapped_column(default=True)
    description: Mapped[str | None]
    versions: Mapped[list["MediaVersion"]] = relationship(
        cascade="all, delete, delete-orphan", lazy="joined"
    )


class MediaVersion(Base):
    __tablename__ = "media_versions"

    # TODO: delete id and make composite PK (media_id, version)
    id: Mapped[IntPK]
    media_id: Mapped[int] = mapped_column(
        ForeignKey("media.id", ondelete="cascade"), index=True
    )
    version: Mapped[MediaVersionType] = mapped_column(Enum(MediaVersionType))
    url: Mapped[str]
    size_bytes: Mapped[int]
    width: Mapped[float | None]
    height: Mapped[float | None]
    duration_ms: Mapped[int | None]


class Expense(Base):
    __tablename__ = "expenses"

    id: Mapped[IntPK]
    created_at: Mapped[datetime]
    updated_at: Mapped[datetime | None]

    event_id: Mapped[EventFK]
    payer_id: Mapped[UserFK]
    title: Mapped[str]
    amount: Mapped[float]
    currency: Mapped[CurrencyCode]
    exchange_rate: Mapped[float | None]
    date: Mapped[datetime]
    expense_type: Mapped[ExpenseType] = mapped_column(Enum(ExpenseType))
    hidden: Mapped[bool] = mapped_column(default=False)
    beneficiaries: Mapped[list["ExpenseBeneficiary"]] = relationship(
        cascade="all, delete, delete-orphan", lazy="joined"
    )


class ExpenseBeneficiary(Base):
    """
    For users benefiting from the expense.
    If the payer benefits from the expense, weight or amount only accounts for
    how much he benefited, not how much he paid.
    Exactly one of weight and amount is supposed to be non-null.
    If for some reason, both are non-null, weight will be ignored.
    """

    __tablename__ = "expenses_beneficiaries"

    expense_id: Mapped[int] = mapped_column(
        ForeignKey("expenses.id", ondelete="cascade"), primary_key=True
    )
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id"), primary_key=True)
    weight: Mapped[float | None]
    amount: Mapped[float | None]


class Poll(Base):
    __tablename__ = "polls"

    id: Mapped[IntPK]
    event_id: Mapped[EventFK]
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    opened_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True)
    )  # when the poll was opened to votes
    closed_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True)
    )  # when the poll was closed to votes
    creator_id: Mapped[UserFK]
    title: Mapped[str]
    poll_type: Mapped[PollType] = mapped_column(Enum(PollType))
    multiple_choice: Mapped[bool] = mapped_column(default=True)
    quantified: Mapped[bool] = mapped_column(default=False)
    anonymous: Mapped[bool] = mapped_column(default=False)

    options: Mapped[list["PollOption"]] = relationship(
        cascade="all, delete, delete-orphan", lazy="joined"
    )


class PollOption(Base):
    __tablename__ = "poll_options"

    id: Mapped[IntPK]
    poll_id: Mapped[int] = mapped_column(
        ForeignKey("polls.id", ondelete="cascade"), index=True
    )
    name: Mapped[str]
    created_at: Mapped[datetime]
    status: Mapped[PollOptionStatus] = mapped_column(
        Enum(PollOptionStatus), default=PollOptionStatus.INITIAL
    )
    votes: Mapped[list["PollVote"]] = relationship(
        cascade="all, delete, delete-orphan", lazy="joined"
    )

    # for "comparison" options: accomodation, activities, transportation...
    # used to display useful information in-app and facilitate comparison
    description: Mapped[str | None]
    location: Mapped[str | None]
    url: Mapped[str | None]
    image_url: Mapped[str | None]
    price: Mapped[float | None]
    currency: Mapped[CurrencyCode | None]

    # for polls on dates
    # can be combined with other fields (e.g. activities at different times)
    start: Mapped[datetime | None]
    end: Mapped[datetime | None]

    # for allocations, shared groceries lists, and the like
    # could be a max quantity or desired quantity
    quantity: Mapped[int | None]


class PollVote(Base):
    __tablename__ = "poll_votes"

    option_id: Mapped[int] = mapped_column(
        ForeignKey("poll_options.id", ondelete="cascade"), primary_key=True
    )
    user_id: Mapped[int] = mapped_column(
        ForeignKey("users.id", ondelete="cascade"), primary_key=True
    )
    created_at: Mapped[datetime]
    quantity: Mapped[int | None]


class Announcement(Base):
    __tablename__ = "announcements"

    id: Mapped[IntPK]
    created_at: Mapped[datetime]
    sent_at: Mapped[datetime | None]
    title_fr: Mapped[str]
    body_fr: Mapped[str]
    title_en: Mapped[str]
    body_en: Mapped[str]


class Feedback(Base):
    __tablename__ = "feedbacks"

    id: Mapped[IntPK]
    user_id: Mapped[int] = mapped_column(
        ForeignKey("users.id", ondelete="set null"), index=True
    )
    created_at: Mapped[datetime]
    sent_at: Mapped[datetime]
    text: Mapped[str]
    from_user: Mapped[bool]


class UserActivity(Base):
    __tablename__ = "users_activity"

    id: Mapped[IntPK]
    user_id: Mapped[UserFK]
    timestamp: Mapped[datetime]
