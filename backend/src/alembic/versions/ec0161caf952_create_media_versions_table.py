"""create media_versions table

Revision ID: ec0161caf952
Revises: 
Create Date: 2023-07-12 13:38:40.849010

"""
from alembic import op
from sqlalchemy import BigInteger, Column, Enum, Float, ForeignKeyConstraint, Integer, String
from sqlalchemy.engine.reflection import Inspector
from src.models import MediaVersionType


# revision identifiers, used by Alembic.
revision = 'ec0161caf952'
down_revision = None
branch_labels = None
depends_on = None


def upgrade() -> None:
    conn = op.get_bind()
    inspector = Inspector.from_engine(conn)
    tables = inspector.get_table_names()

    if 'media_versions' not in tables:
        op.create_table(
            "media_versions",
            Column("id", Integer, primary_key=True),
            Column("media_id", Integer, nullable=False),
            Column("url", String, nullable=False),
            Column("size_bytes", BigInteger, nullable=False),
            Column("width", Float),
            Column("height", Float),
            Column("duration_ms", Integer),
            ForeignKeyConstraint(['media_id'], ['media.id'])
        )
        op.create_index("ix_media_versions_id", "media_versions", columns=["id"])
        op.create_index("ix_media_versions_media_id", "media_versions", columns=["media_id"])

        # if added on table create, alembic tries to create mediaVersionType twice and yields an error
        op.add_column('media_versions', Column("version", Enum(MediaVersionType), nullable=False))


def downgrade() -> None:
    op.drop_index("ix_media_versions_id")
    op.drop_index("ix_media_versions_media_id")
    op.drop_table("media_versions")
