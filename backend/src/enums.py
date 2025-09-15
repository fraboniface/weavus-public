from enum import Enum


class MessageType(Enum):
    TEXT = "text"
    IMAGE = "image"
    VIDEO = "video"
    AUDIO = "audio"
    DELETED = "deleted"


class MediaType(Enum):
    image = "image"
    video = "video"
    audio = "audio"


class MediaVersionType(Enum):
    original = "original"
    light = "light"
    small = "small"
    cover = "cover"
    cover_thumbnail = "cover_thumbnail"


class ExpenseType(Enum):
    EXPENSE = "expense"
    INCOME = "income"
    TRANSFER = "transfer"


class NotificationAction(Enum):
    EVENT_CREATED = "event_created"
    EVENT_UPDATED = "event_updated"
    EVENT_DELETED = "event_deleted"
    EVENT_TITLE_MODIFIED = "event_title_modified"
    EVENT_DATES_MODIFIED = "event_dates_modified"
    EVENT_LOCATION_MODIFIED = "event_location_modified"
    GROUP_CREATED = "group_created"
    GROUP_RENAMED = "group_renamed"
    NEW_MESSAGE = "new_message"
    MESSAGE_DELETED = "message_deleted"
    MESSAGE_MODIFIED = "message_modified"
    MESSAGE_REACTION_ADDED = "message_reaction_added"
    MESSAGE_REACTION_DELETED = "message_reaction_deleted"
    NEW_MEDIA = "new_media"
    POLL_CREATED = "poll_created"
    POLL_PATCHED = "poll_patched"
    POLL_DELETED = "poll_deleted"
    POLL_OPTION_CREATED = "poll_option_created"
    POLL_OPTION_EDITED = "poll_option_edited"
    POLL_OPTION_PATCHED = "poll_option_patched"
    POLL_OPTION_DELETED = "poll_option_deleted"
    POLL_VOTE_CREATED = "poll_vote_created"
    POLL_VOTE_EDITED = "poll_vote_edited"
    POLL_VOTE_DELETED = "poll_vote_deleted"


class Participation(Enum):
    INITIAL = "initial"
    YES = "yes"
    NO = "no"
    MAYBE = "maybe"


class PollType(Enum):
    DATE = "date"
    STANDARD = "standard"
    COMPARISON = "comparison"
    TODO = "todo"


class PollOptionStatus(Enum):
    INITIAL = "initial"
    DISCARDED = "discarded"
    SELECTED = "selected"


class SpecialMessageType(Enum):
    intro = "intro"
    announcement = "announcement"
    feedback = "feedback"
