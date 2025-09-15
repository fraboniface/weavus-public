from datetime import datetime
from sqlalchemy import select
from sqlalchemy.orm import Session
from .. import models, schemas


def get_media(db: Session, media_id: int) -> models.Media | None:
    return db.get(models.Media, media_id)


def get_multiple_media(db: Session, media_ids: list[int]) -> list[models.Media]:
    stmt = select(models.Media).filter(models.Media.id.in_(media_ids))
    return db.execute(stmt).unique().scalars().all()


def create_media(
    db: Session, media: schemas.MediaCreate, author_id: int
) -> models.Media:
    db_media = models.Media(
        author_id=author_id,
        uploaded_at=datetime.utcnow(),
        **{k: v for k, v in vars(media).items() if k != "versions"},
    )
    db_media.media_type = models.MediaType(media.media_type).name
    db.add(db_media)
    db.commit()
    db.refresh(db_media)

    for version in media.versions:
        dbv = models.MediaVersion(media_id=db_media.id, **vars(version))
        db.add(dbv)

    db.commit()
    db.refresh(db_media)
    return db_media


def delete_media(db: Session, media: models.Media) -> None:
    db.delete(media)
    db.commit()
