from datetime import datetime, timedelta, UTC
from fastapi import Response
import pytest
from src import database, models, schemas, security


class RedisMock:
    def __init__(self):
        self._d = {}
        self._expire_at = {}

    def exists(self, *names: list[str]):
        s = 0
        for name in names:
            s += name in self._d
        return s

    def expire(self, name: str, time: int):
        if name in self._d:
            self._expire_at[name] = datetime.now(UTC) + timedelta(seconds=time)

    def set(self, name: str, value: str):
        self._d[name] = value

    def get(self, name: str):
        self._check_expired(name)
        return self._d.get(name)

    def hset(
        self,
        name: str,
        key: str | None = None,
        value: str | None = None,
        mapping: dict | None = None,
        items: list | None = None,
    ):
        if name in self._d:
            d = self._d[name]
        else:
            d = {}
        original_length = len(d)
        if key and value:
            d[key] = value
        if mapping:
            d.update(mapping)
        if items:
            d.update(items)
        self._d[name] = d
        return len(d) - original_length

    def hexists(self, name: str, key: str):
        self._check_expired(name)
        mapping = self._d.get(name)
        if mapping:
            return key in mapping
        return False

    def hget(self, name: str, key: str):
        self._check_expired(name)
        mapping = self._d.get(name)
        if mapping:
            return mapping.get(key)

    def hgetall(self, name: str):
        self._check_expired(name)
        return self._d.get(name)

    def hlen(self, name: str):
        self._check_expired(name)
        mapping = self._d.get(name)
        if mapping:
            return len(mapping)

    def _check_expired(self, name: str):
        expire_at = self._expire_at.get(name)
        if expire_at:
            if expire_at < datetime.now(UTC):
                del self._d[name]


@pytest.fixture()
def db():
    session = database.SessionLocal()
    try:
        yield session
    finally:
        session.rollback()
        session.close()


def make_user(data: dict):
    username = data["username"]
    firstname = data["firstname"]
    lastname = data["lastname"]
    app_token = f"apptoken_{username}"
    return models.User(
        firstname=firstname,
        lastname=lastname,
        username=username,
        created_at=datetime.now(UTC),
        language="fr",
        preferred_currency="EUR",
        app_registration_token=app_token,
        app_registration_token_timestamp=datetime.now(UTC),
        refresh_token=security.create_refresh_token(),
    )


def make_event(data: dict):
    title = data["title"]
    start = data.get("start")
    end = data.get("end")
    public_id = security.create_refresh_token()
    return models.Event(
        title=title,
        public_id=public_id,
        public_id_uuid=public_id,
        is_group=False,
        start=start,
        end=end,
        currency="EUR",
        created_at=datetime.now(UTC),
        creator_id=data.get("organizer_id"),
    )


def make_user_event(user_id: int, event_id: int, is_organizer: bool):
    if is_organizer:
        return models.UserEvent(
            user_id=user_id,
            event_id=event_id,
            is_organizer=True,
            last_seen_info=datetime.now(UTC),
            invitation_reply=True,
        )
    else:
        return models.UserEvent(user_id=user_id, event_id=event_id)


def make_media(event_id: int = 1):
    mv = schemas.MediaVersionCreate(url="someurl", size_bytes=1024)
    return schemas.MediaCreate(
        event_id=event_id,
        public_id=security.create_refresh_token(),
        media_type=models.MediaType.image,
        taken_at=datetime.now(),
        versions=[mv],
    )


def assess_user_event_invited(ue: models.UserEvent):
    assert not ue.is_organizer
    assert ue.invitation_reply is None
    assert ue.reply_date is None
    assert ue.last_seen_info is None
    assert ue.last_seen_chat is None
    assert ue.last_seen_gallery is None


def assess_user_event_admin(ue: models.UserEvent):
    assert ue.is_organizer
    assert ue.invitation_reply
    assert ue.reply_date is None
    assert ue.last_seen_info
    assert ue.last_seen_chat is None
    assert ue.last_seen_gallery is None


def assess_user(evaluated, reference, refresh_token: str = None):
    assert evaluated.username == reference.username
    assert evaluated.firstname == reference.firstname
    assert evaluated.lastname == reference.lastname
    assert evaluated.app_registration_token == reference.app_registration_token
    assert datetime.utcnow() - evaluated.created_at < timedelta(seconds=1)
    assert datetime.utcnow() - evaluated.app_registration_token_timestamp < timedelta(
        seconds=1
    )
    if refresh_token:
        assert evaluated.refresh_token == refresh_token


def assess_user_basics(evaluated, reference):
    assert evaluated.id == reference.id
    assert evaluated.username == reference.username
    assert evaluated.firstname == reference.firstname
    assert evaluated.lastname == reference.lastname


def assess_event(evaluated, reference):
    assert evaluated.title == reference.title
    assert evaluated.start == reference.start
    assert evaluated.end == reference.end
    assert evaluated.description == reference.description
    assert evaluated.location == reference.location
    assert evaluated.is_group == reference.is_group


def assess_media_version(evaluated, reference):
    assert evaluated.url == reference.url
    assert evaluated.size_bytes == reference.size_bytes
    assert evaluated.width == reference.width
    assert evaluated.height == reference.height
    assert evaluated.duration_ms == reference.duration_ms


def assess_expense(evaluated, reference, update: bool = False):
    assert evaluated.title == reference.title
    assert evaluated.amount == reference.amount
    assert evaluated.payer_id == reference.payer_id
    assert evaluated.currency == reference.currency
    assert evaluated.expense_type == reference.expense_type
    assert evaluated.date == reference.date
    if update:
        assert evaluated.id == reference.id
    else:
        assert evaluated.event_id == reference.event_id
    evaluated_bdict = _beneficiaries_to_dict(evaluated.beneficiaries)
    reference_bdict = _beneficiaries_to_dict(reference.beneficiaries)
    assert set(evaluated_bdict.keys()) == set(reference_bdict.keys())
    for k, v in evaluated_bdict.items():
        assert reference_bdict[k] == v


def assess_auth_response(response: Response, username: str, status: int = 200):
    assert response.status_code == status
    redata = response.json()
    assert "access_token" in redata
    assert "refresh_token" in redata
    assert "token_type" in redata
    assert redata["token_type"] == "Bearer"
    assert security.decode_token(redata["access_token"]) == username


def user_to_dict(user: schemas.User):
    d = user.model_dump()
    d["created_at"] = str(d["created_at"])
    return d


def _beneficiaries_to_dict(beneficiaries: list[schemas.ExpenseBeneficiaryCreate]):
    return {b.user_id: b.weight for b in beneficiaries}
