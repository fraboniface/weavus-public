import json
import random

from firebase_admin import messaging
from pydantic import BaseModel
from . import models, schemas
from .enums import Enum, NotificationAction, PollType
from .config import settings, SUPPORTED_LANGUAGES, DEFAULT_LANGUAGE


MESSAGES = {
    "en": {
        NotificationAction.EVENT_CREATED: lambda name: f"{name} invited you",
        NotificationAction.EVENT_UPDATED: lambda name: f"{name} updated the event",
        NotificationAction.EVENT_DELETED: lambda name: f"Event deleted by {name}",
        NotificationAction.NEW_MEDIA: lambda name,
        number: f"{name} added {number} elements to the gallery",
        NotificationAction.GROUP_CREATED: lambda name: f"{name} invited you",
        NotificationAction.GROUP_RENAMED: lambda name: f"{name} renamed the group",
        NotificationAction.POLL_CREATED: lambda name,
        poll: f"{name} created a {'list' if poll.poll_type == PollType.TODO else 'poll'}: {poll.title}",
        NotificationAction.POLL_DELETED: lambda name,
        poll: f"{name} deleted the {'list' if poll.poll_type == PollType.TODO else 'poll'} {poll.title}",
    },
    "fr": {
        NotificationAction.EVENT_CREATED: lambda name: f"{name} t'a invité·e",
        NotificationAction.EVENT_UPDATED: lambda name: f"{name} a mis à jour l'évènement",
        NotificationAction.EVENT_DELETED: lambda name: f"Evènement supprimé par {name}",
        NotificationAction.NEW_MEDIA: lambda name,
        number: f"{name} a ajouté {number} éléments à la galerie",
        NotificationAction.GROUP_CREATED: lambda name: f"{name} t'a ajouté·e",
        NotificationAction.GROUP_RENAMED: lambda name: f"{name} a renommé le groupe",
        NotificationAction.POLL_CREATED: lambda name,
        poll: f"{name} a créé {'une liste' if poll.poll_type == PollType.TODO else 'un sondage'} : {poll.title}",
        NotificationAction.POLL_DELETED: lambda name,
        poll: f"{name} a supprimé {'la liste' if poll.poll_type == PollType.TODO else 'le sondage'} {poll.title}",
    },
}


def generate_id(max: int = 10**6):
    return random.randint(0, max)


def dictify(pydantic_object: BaseModel):
    json_repr = pydantic_object.model_dump_json(exclude_none=True)
    d = json.loads(json_repr)
    return {k: str(v) for k, v in d.items()}


def subscribe_user_to_topic(language: str, token: str):
    if language in SUPPORTED_LANGUAGES:
        topic = language
    else:
        topic = DEFAULT_LANGUAGE
    messaging.subscribe_to_topic(token, topic)


def get_tokens_for_event(
    event: models.Event, excluded_ids: list[int], force_notify: bool = False
) -> list[str]:
    if not force_notify:
        for ue in event.event_users:
            if ue.hide_event or not ue.notifications:
                excluded_ids.append(ue.user_id)
    registration_tokens = [
        user.app_registration_token
        for user in event.users
        if user.id not in excluded_ids
    ]
    registration_tokens = [t for t in registration_tokens if t is not None and t != ""]
    return registration_tokens


def make_fcm_message(
    data: dict,
    tokens: list[str],
    title: str = "",
    body: str = "",
    tag: str = None,
    thread_id: str = None,
    priority: bool = True,
    silent: bool = False,
) -> messaging.MulticastMessage:
    android_priority = "high" if priority else "normal"
    apple_priority = "10" if priority else "5"
    apple_headers = {"apns-priority": apple_priority}
    if tag:
        apple_headers["apns-collapse-id"] = tag

    # we want to let the awesome_notifications extension modify visible notifications
    # so mutable_content should be true for visible notifications
    # content_available should be true for silent notifications
    # so if one is true, the other one is false
    content_available = silent
    mutable_content = not silent

    android = messaging.AndroidConfig(priority=android_priority)
    apple = messaging.APNSConfig(
        headers=apple_headers,
        payload=messaging.APNSPayload(
            aps=messaging.Aps(
                thread_id=thread_id,
                content_available=content_available,
                mutable_content=mutable_content,
            )
        ),
    )
    return messaging.MulticastMessage(
        notification=messaging.Notification(title=title, body=body),
        tokens=tokens,
        data=data,
        android=android,
        apns=apple,
    )


def send_fcm_message(
    message: messaging.MulticastMessage,
) -> messaging.MulticastMessage | None:
    if settings.testing:
        # during tests, returns the message to evaluate correctness
        return message

    if not message.tokens:
        return

    # production case
    response = messaging.send_each_for_multicast(message)
    # TODO: send to a proper logging service
    warning = False
    for r, token in zip(response.responses, message.tokens):
        if not r.success:
            warning = True
            print(r.exception)
            if isinstance(r, messaging.UnregisteredError):
                print(f"Token {token} is likely stale")
                # TODO: delete stale tokens
    if warning:
        print(f"{response.failure_count} messages could not be delivered")
    return None


def notify_event(
    event: models.Event,
    editor: schemas.User,
    action: NotificationAction,
    tokens: list[str],
):
    # we can't send the event itself as it would be larger than 4000 bytes (FCM limit)
    # so we just ping the client for it to sync the event
    payload = {
        "action": action.value,
        "event_id": str(event.id),
    }

    content = {
        "id": generate_id(),
        "notificationLayout": "Default",
        "category": "Event",
        "displayOnForeground": False,
        "displayOnBackground": True,
        "payload": payload,
    }
    if editor.profile_picture:
        content["largeIcon"] = editor.profile_picture

    localizations = {
        "fr": {
            "title": event.title,
            "body": MESSAGES["fr"][action](editor.fullname),
        },
        "en": {
            "title": event.title,
            "body": MESSAGES["en"][action](editor.fullname),
        },
    }
    data = {
        "content": json.dumps(content),
        "localizations": json.dumps(localizations),
    }

    message = make_fcm_message(
        title=event.title,
        body=MESSAGES["en"][action](editor.fullname),
        data=data,
        tokens=tokens,
        thread_id=f"event_{event.id}_updates",
        tag=f"{action.value}_{event.id}",
    )
    return send_fcm_message(message)


def send_chat_message(
    event: models.Event,
    message: schemas.Message,
    author: schemas.User,
    tokens: list[str],
):
    body = f'{author.firstname}: {message.text[:500] if message.text else "🌄"}'
    d = dictify(message)
    del d["reactions"]
    # naming a key message_type is forbidden by FCM
    d["message_type_app"] = d.pop("message_type")
    payload = {
        "action": NotificationAction.NEW_MESSAGE.value,
        **d,
    }
    content = {
        "id": generate_id(),
        "notificationLayout": "MessagingGroup",
        "category": "Message",
        "displayOnForeground": False,
        "displayOnBackground": True,
        "payload": payload,
    }
    if author.profile_picture:
        content["largeIcon"] = author.profile_picture
    data = {
        "content": json.dumps(content),
    }
    message = make_fcm_message(
        title=event.title,
        body=body,
        data=data,
        tokens=tokens,
        thread_id=f"event_{event.id}_chat",
    )
    return send_fcm_message(message)


def send_silent_message(
    data: dict,
    tokens: list[str],
):
    for k, v in data.items():
        if isinstance(v, Enum):
            data[k] = v.value
        if isinstance(v, int) or isinstance(v, float):
            data[k] = str(v)

    message = make_fcm_message(data=data, tokens=tokens, silent=True)
    return send_fcm_message(message)


def notify_media(
    event: models.Event,
    media_group: schemas.MediaGroup,
    author: schemas.User,
    tokens: list[str],
):
    action = NotificationAction.NEW_MEDIA
    num_media = len(media_group.media_ids)
    payload = {
        "action": action.value,
        "media_ids": str(media_group.media_ids),
        "event_id": str(media_group.event_id),
    }
    content = {
        "id": generate_id(),
        "notificationLayout": "Default",
        "category": "Social",
        "displayOnForeground": False,
        "displayOnBackground": True,
        "payload": payload,
    }
    localizations = {
        "fr": {
            "title": event.title,
            "body": MESSAGES["fr"][action](author.fullname, num_media),
        },
        "en": {
            "title": event.title,
            "body": MESSAGES["en"][action](author.fullname, num_media),
        },
    }
    data = {
        "content": json.dumps(content),
        "localizations": json.dumps(localizations),
    }

    message = make_fcm_message(
        title=event.title,
        body=MESSAGES["en"][action](author.fullname, num_media),
        data=data,
        tokens=tokens,
        thread_id=f"event_{event.id}_updates",
    )
    return send_fcm_message(message)


def notify_poll(
    event: models.Event,
    poll: models.Poll,
    author: schemas.User,
    action: NotificationAction,
    tokens: list[str],
):
    payload = {
        "action": action.value,
        "poll_id": str(poll.id),
        "event_id": str(event.id),
    }
    content = {
        "id": generate_id(),
        "notificationLayout": "Default",
        "category": "Social",
        "displayOnForeground": False,
        "displayOnBackground": True,
        "payload": payload,
    }
    localizations = {
        "fr": {
            "title": event.title,
            "body": MESSAGES["fr"][action](author.fullname, poll),
        },
        "en": {
            "title": event.title,
            "body": MESSAGES["en"][action](author.fullname, poll),
        },
    }
    data = {
        "content": json.dumps(content),
        "localizations": json.dumps(localizations),
    }

    message = make_fcm_message(
        title=event.title,
        body=MESSAGES["en"][action](author.fullname, poll),
        data=data,
        tokens=tokens,
        thread_id=f"event_{event.id}_updates",
    )
    return send_fcm_message(message)
