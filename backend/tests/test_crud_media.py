from datetime import datetime
import pytest
from src.crud.media import create_media, delete_media
from src import models, schemas, security
from .utils import db
from . import utils


def test_create_media_no_version(db):
    event_id = 2
    author_id = 2
    token = security.create_refresh_token()
    m = schemas.MediaBase(
        event_id=event_id,
        public_id=token,
        media_type=models.MediaType.image,
        taken_at=datetime.now(),
    )
    with pytest.raises(AttributeError):
        create_media(db, m, author_id)


def test_create_media(db):
    event_id = 2
    author_id = 2
    token = security.create_refresh_token()
    mv1 = schemas.MediaVersionCreate(
        url="someurl", size_bytes=1024, version=models.MediaVersionType.small
    )
    mv2 = schemas.MediaVersionCreate(
        url="otherurl", size_bytes=1024 * 8, width=1080, height=720
    )
    m = schemas.MediaCreate(
        event_id=event_id,
        public_id=token,
        media_type=models.MediaType.image,
        taken_at=datetime.now(),
        versions=[mv1, mv2],
    )
    media = create_media(db, m, author_id)
    event = db.get(models.Event, event_id)
    try:
        assert len(event.media) == 1
        assert event.media[0] == media
        assert media.public_id == token
        assert not media.in_message
        assert len(media.versions) == 2
        for v in media.versions:
            if v.version == models.MediaVersionType.small:
                utils.assess_media_version(v, mv1)
            else:
                assert v.version == models.MediaVersionType.original
                utils.assess_media_version(v, mv2)
    finally:
        delete_media(db, media)
