from datetime import datetime, timedelta, UTC
import re
from typing import Annotated, Self
import uuid

from emoji import EMOJI_DATA
from pydantic import (
    AfterValidator,
    BaseModel,
    ConfigDict,
    computed_field,
    model_validator,
)

from .config import settings
from .models import MAX_FIRSTNAME_LENGTH, MAX_LASTNAME_LENGTH
from .enums import (
    ExpenseType,
    MediaType,
    MediaVersionType,
    MessageType,
    Participation,
    PollOptionStatus,
    PollType,
    SpecialMessageType,
)


class Token(BaseModel):
    token: str


class Username(BaseModel):
    username: str


def check_name(name: str, max_length: int):
    assert name  # not empty
    assert len(name) < max_length
    assert not re.search(r"[^a-zA-Z\u00C0-\u017F\s\'\.\-]", name)
    return name


def check_currency_code(code):
    assert len(code) == 3
    return code


class UserBase(BaseModel):
    username: str
    firstname: Annotated[
        str, AfterValidator(lambda s: check_name(s, MAX_FIRSTNAME_LENGTH))
    ]
    lastname: Annotated[
        str, AfterValidator(lambda s: check_name(s, MAX_LASTNAME_LENGTH))
    ]
    # birthdate: datetime = None
    profile_picture: str | None = None
    language: str = "fr"
    preferred_currency: Annotated[str, AfterValidator(check_currency_code)] = "EUR"

    @property
    def fullname(self) -> str:
        return f"{self.firstname} {self.lastname}"


class UserLogin(BaseModel):
    username: str
    otp: str  # one-time passcode
    app_registration_token: str


class UserCreate(UserBase):
    app_registration_token: str


class UserRefresh(BaseModel):
    username: str
    refresh_token: str


class User(UserBase):
    id: int
    created_at: datetime
    app_registration_token_timestamp: datetime | None

    model_config = ConfigDict(from_attributes=True)

    @computed_field
    def fcm_token_expired(self) -> bool:
        if self.app_registration_token_timestamp is None:
            return True
        ts = self.app_registration_token_timestamp.astimezone(UTC)
        expires = ts + timedelta(days=settings.fcm_token_validity_days)
        return expires < datetime.now(UTC)


class ProfilePicture(BaseModel):
    image_url: str


# TODO: delete when not needed anymore
class EventId(BaseModel):
    event_id: int


class UserEvent(BaseModel):
    user_id: int
    event_id: int

    is_organizer: bool = False
    invitation_reply: bool | None = None
    participation: Participation = Participation.INITIAL
    reply_date: datetime | None = None

    last_seen_info: datetime | None = None
    last_seen_chat: datetime | None = None
    last_seen_gallery: datetime | None = None

    notifications: bool = True
    hide_event: bool = False

    model_config = ConfigDict(from_attributes=True)


class UserEventBool(BaseModel):
    user_id: int | None = None
    event_id: int
    bool_value: bool | None = None


class EventBase(BaseModel):
    title: str
    parent_id: int | None = None
    is_group: bool = False
    description: str | None = None
    location: str | None = None
    start: datetime | None = None
    end: datetime | None = None
    currency: Annotated[str, AfterValidator(check_currency_code)] = "EUR"
    users_ids: list[int] | None = []
    organizers_ids: list[int] | None = None


class EventCreate(EventBase):
    # TODO: replace and make non-nullable once users have app version >= 0.6.1
    public_id: str
    public_id_uuid: uuid.UUID | None = None
    all_day: bool = False
    centralized: bool = True
    guests_can_invite: bool = False
    guests_can_see_guests: bool = True
    guests_can_send_messages: bool = True


class EventUpdate(EventBase):
    id: int
    cover_media_id: int | None = None
    all_day: bool | None = None


class EventSettingsPatch(BaseModel):
    event_id: int
    centralized: bool | None = None
    guests_can_invite: bool | None = None
    guests_can_see_guests: bool | None = None
    guests_can_send_messages: bool | None = None


class WebEvent(BaseModel):
    title: str
    is_group: bool
    organizers: list[str]
    description: str | None = None
    location: str | None = None
    start: datetime | None = None
    end: datetime | None = None
    all_day: bool | None = None
    cover: str | None = None
    cover_thumbnail: str | None = None
    cover_thumbnail_width: int | None = None
    cover_thumbnail_height: int | None = None
    num_invited: int
    num_participants: int
    centralized: bool


class CoverImageData(BaseModel):
    event_id: int
    media_id: int | None = None


class MediaVersionCreate(BaseModel):
    url: str
    size_bytes: int
    version: MediaVersionType = MediaVersionType.original
    width: int | None = None
    height: int | None = None
    duration_ms: int | None = None


class MediaVersion(MediaVersionCreate):
    id: int
    media_id: int

    model_config = ConfigDict(from_attributes=True)


class MediaVersionDelete(BaseModel):
    url: str
    event_id: int


class StorageObjectName(BaseModel):
    object_name: str


class MediaBase(BaseModel):
    event_id: int
    public_id: uuid.UUID
    media_type: MediaType
    taken_at: datetime
    in_message: bool = False
    latitude: float | None = None
    longitude: float | None = None


class MediaCreate(MediaBase):
    versions: list[MediaVersionCreate]


class Media(MediaBase):
    id: int
    author_id: int
    uploaded_at: datetime
    versions: list[MediaVersion]

    model_config = ConfigDict(from_attributes=True)


class MediaGroup(BaseModel):
    """
    Group of media files uploaded together.
    Used to send a single notification instead of many.
    """

    event_id: int | None = None
    media_ids: list[int]


# TODO: delete when not needed anymore
class MessageId(BaseModel):
    message_id: int


class MessagePatch(BaseModel):
    message_id: int
    text: str


class MessageCreate(BaseModel):
    event_id: int
    sent_at: datetime
    text: str = ""
    media_id: int | None = None
    replied_message_id: int | None = None


def check_emoji_reaction(emoji: str):
    assert emoji in EMOJI_DATA
    assert len(emoji) in [1, 2]
    return emoji


class MessageReactionCreate(BaseModel):
    message_id: int
    emoji: Annotated[str, AfterValidator(check_emoji_reaction)]


class MessageReaction(MessageReactionCreate):
    user_id: int
    model_config = ConfigDict(from_attributes=True)


class Message(MessageCreate):
    id: int
    author_id: int
    saved_at: datetime
    message_type: MessageType
    reactions: list[MessageReaction] = []
    modified: bool

    model_config = ConfigDict(from_attributes=True)


class ExpenseBeneficiaryCreate(BaseModel):
    user_id: int
    weight: float | None = None
    amount: float | None = None


class ExpenseBeneficiary(ExpenseBeneficiaryCreate):
    expense_id: int
    model_config = ConfigDict(from_attributes=True)


class ExpenseBase(BaseModel):
    payer_id: int
    title: str
    amount: float
    currency: Annotated[str, AfterValidator(check_currency_code)]
    exchange_rate: float | None = None
    date: datetime
    expense_type: ExpenseType
    hidden: bool = False
    beneficiaries: list[ExpenseBeneficiaryCreate]


class ExpenseCreateOrUpdate(ExpenseBase):
    @model_validator(mode="after")
    def check_amount_beneficiaries(self) -> Self:
        sw = 0
        sa = 0
        for b in self.beneficiaries:
            assert not (b.weight is None and b.amount is None)
            if b.amount is None:
                sw += b.weight
            else:
                sa += b.amount
        if sw == 0:
            assert sa == self.amount
        return self


class ExpenseCreate(ExpenseCreateOrUpdate):
    event_id: int


class ExpenseUpdate(ExpenseCreateOrUpdate):
    id: int


class Expense(ExpenseCreate):
    id: int
    beneficiaries: list[ExpenseBeneficiary]
    model_config = ConfigDict(from_attributes=True)


class ExchangeRate(BaseModel):
    rate: float | None = None
    source: str | None = None


class PollVoteEdit(BaseModel):
    poll_id: int  # included for convenience
    option_id: int
    user_id: int | None = None
    quantity: int | None = None


class PollVote(BaseModel):
    option_id: int
    user_id: int
    created_at: datetime
    quantity: int | None = None

    model_config = ConfigDict(from_attributes=True)


class PollOptionCreateNoId(BaseModel):
    name: str
    description: str | None = None
    location: str | None = None
    url: str | None = None
    image_url: str | None = None
    price: float | None = None
    currency: Annotated[str, AfterValidator(check_currency_code)] | None = None

    start: datetime | None = None
    end: datetime | None = None

    quantity: int | None = None

    @model_validator(mode="after")
    def check_currency_if_price(self) -> "PollOptionCreateNoId":
        if self.price is not None:
            assert (
                self.currency is not None
            ), "If price is given, the currency should be given too"
        return self


class PollOptionCreate(PollOptionCreateNoId):
    poll_id: int


class PollOptionEdit(PollOptionCreateNoId):
    id: int


class PollOption(PollOptionCreate, PollOptionEdit):
    status: PollOptionStatus
    votes: list[PollVote] = []

    model_config = ConfigDict(from_attributes=True)


class PollOptionPatch(BaseModel):
    option_id: int
    poll_id: int | None = None
    status: PollOptionStatus


class PollCreate(BaseModel):
    event_id: int
    title: str
    poll_type: PollType = PollType.STANDARD
    multiple_choice: bool = True
    quantified: bool = False
    anonymous: bool = False

    options: list[PollOptionCreateNoId] = []


class PollPatch(BaseModel):
    poll_id: int
    event_id: int
    title: str | None = None
    open: bool | None = None
    multiple_choice: bool | None = None
    quantified: bool | None = None
    anonymous: bool | None = None


class Poll(PollCreate):
    id: int
    created_at: datetime
    creator_id: int
    opened_at: datetime | None = None
    closed_at: datetime | None = None
    options: list[PollOption] = []

    model_config = ConfigDict(from_attributes=True)


class PartialEvent(EventUpdate, EventCreate):
    """Only the information that one can see without joining the event."""

    users: list[User] = []
    event_users: list[UserEvent] = []
    cover: Media | None = None
    created_at: datetime

    model_config = ConfigDict(from_attributes=True)


class Event(PartialEvent):
    messages: list[Message] = []
    media: list[Media] = []
    expenses: list[Expense] = []
    polls: list[Poll] = []

    last_updated: datetime | None = None
    updated_by_id: int | None = None

    model_config = ConfigDict(from_attributes=True)


class SpecialMessage(BaseModel):
    # defaults are for incoming user messages
    sent_at: datetime
    text: str
    from_user: bool = True
    category: SpecialMessageType = SpecialMessageType.feedback


class UserWithEvents(User):
    events: list[Event] = []
    last_seen_special_chat: datetime | None = None
    special_messages: list[SpecialMessage] = []

    model_config = ConfigDict(from_attributes=True)
