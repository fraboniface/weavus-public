from datetime import datetime
from fastapi.testclient import TestClient
from sqlalchemy import select
import ulid
from src import models, schemas, security
from src.crud.media import create_media, delete_media
from src.main import app
from . import utils
from .utils import db


client = TestClient(app)

# later we can simplify this by simply adding a few rows in table media
# before the tests


def test_get_media_inexistent(db):
    event_id = 1
    m = utils.make_media(event_id)
    db_media = create_media(db, m, author_id=2)
    assert len(db.execute(select(models.Media)).unique().all()) == 1

    bad_media_id = 100
    token = security.create_access_token("123")
    response = client.get(
        f"/media/{bad_media_id}", headers={"Authorization": f"Bearer {token}"}
    )
    try:
        assert response.status_code == 404
    finally:
        delete_media(db, db_media)


def test_get_media_no_access(db):
    event_id = 1
    m = utils.make_media(event_id)
    db_media = create_media(db, m, author_id=2)
    assert len(db.execute(select(models.Media)).unique().all()) == 1

    token = security.create_access_token("789")
    response = client.get(
        f"/media/{db_media.id}",
        headers={"Authorization": f"Bearer {token}"},
    )
    try:
        assert response.status_code == 403
    finally:
        delete_media(db, db_media)


def test_get_media_get(db):
    event_id = 1
    author_id = 2
    m = utils.make_media(event_id)
    db_media = create_media(db, m, author_id=author_id)
    assert len(db.execute(select(models.Media)).unique().all()) == 1

    token = security.create_access_token("123")
    response = client.get(
        f"/media/{db_media.id}",
        headers={"Authorization": f"Bearer {token}"},
    )
    try:
        assert response.status_code == 200
        rem = schemas.Media(**response.json())
        assert len(rem.versions) == len(m.versions)
        assert rem.id == db_media.id
        assert rem.author_id == author_id
        assert rem.versions[0].size_bytes == m.versions[0].size_bytes
    finally:
        delete_media(db, db_media)


def test_get_media_post(db):
    event_id = 1
    author_id = 2
    m = utils.make_media(event_id)
    db_media = create_media(db, m, author_id=author_id)
    assert len(db.execute(select(models.Media)).unique().all()) == 1

    token = security.create_access_token("123")
    response = client.post(
        "/get-media",
        headers={"Authorization": f"Bearer {token}"},
        json={"media_id": db_media.id},
    )
    try:
        assert response.status_code == 200
        rem = schemas.Media(**response.json())
        assert len(rem.versions) == len(m.versions)
        assert rem.id == db_media.id
        assert rem.author_id == author_id
        assert rem.versions[0].size_bytes == m.versions[0].size_bytes
    finally:
        delete_media(db, db_media)


def test_post_media_event_inexistent():
    public_id = ulid.ULID()
    data = {
        "event_id": 5,
        "public_id": public_id.hex,
        "media_type": "image",
        "taken_at": str(datetime.now()),
        "versions": [
            {
                "url": f"url/to/image/{public_id}_small.extension",
                "size_bytes": 1024,
                "version": "small",
            },
            {
                "url": f"url/to/image/{public_id}_version.extension",
                "size_bytes": 2048,
                "version": "original",
            },
        ],
    }
    token = security.create_access_token("123")
    response = client.post(
        "/media", headers={"Authorization": f"Bearer {token}"}, json=data
    )
    assert response.status_code == 404


def test_post_media_no_access():
    public_id = ulid.ULID()
    data = {
        "event_id": 1,
        "media_type": "image",
        "public_id": public_id.hex,
        "taken_at": str(datetime.now()),
        "versions": [
            {
                "url": f"url/to/image/{public_id}_small.extension",
                "size_bytes": 1024,
                "version": "small",
            },
            {
                "url": f"url/to/image/{public_id}_version.extension",
                "size_bytes": 2048,
                "version": "original",
            },
        ],
    }
    token = security.create_access_token("789")
    response = client.post(
        "/media", headers={"Authorization": f"Bearer {token}"}, json=data
    )
    assert response.status_code == 403


def test_post_media():
    public_id = ulid.ULID()
    data = {
        "event_id": 1,
        "media_type": "image",
        "taken_at": str(datetime.now()),
        "public_id": public_id.hex,
        "versions": [
            {
                "url": f"url/to/image/{public_id}_small.extension",
                "size_bytes": 1024,
                "version": "small",
            },
            {
                "url": f"url/to/image/{public_id}_version.extension",
                "size_bytes": 2048,
                "version": "original",
            },
        ],
    }
    token = security.create_access_token("123")
    response = client.post(
        "/media", headers={"Authorization": f"Bearer {token}"}, json=data
    )
    assert response.status_code == 201
    rem = schemas.Media(**response.json())
    try:
        assert rem.event_id == data["event_id"]
        assert rem.public_id.hex == data["public_id"]
        assert rem.author_id == 1
        vmap = {d["version"]: d for d in data["versions"]}
        for mv in rem.versions:
            v = vmap[mv.version.name]
            assert mv.url == v["url"]
            assert mv.size_bytes == v["size_bytes"]
    finally:
        client.delete(
            "/media",
            headers={"Authorization": f"Bearer {token}"},
            params={"media_id": rem.id},
        )
