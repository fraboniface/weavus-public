"""adapt table media to media versions

Revision ID: cc75bcfcee0d
Revises: ec0161caf952
Create Date: 2023-07-13 10:20:48.951792

"""
from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql
from ulid import ULID

# revision identifiers, used by Alembic.
revision = 'cc75bcfcee0d'
down_revision = 'ec0161caf952'
branch_labels = None
depends_on = None

def get_id(url: str):
    key = url.split('/')[-1]
    string_id = key.split('.')[0]
    ulid = ULID.from_str(string_id)
    return ulid.to_uuid()


def upgrade() -> None:
    op.add_column('media', sa.Column('public_id', postgresql.UUID(as_uuid=True)))

    conn = op.get_bind()
    for media_id, url in conn.execute(sa.text('select id, url from media')):
        public_id = get_id(url)
        conn.execute(sa.text(f"update media set public_id = '{public_id}' where id = {media_id}"))

    op.alter_column('media', 'public_id', nullable=True)
    op.create_index(op.f('ix_media_public_id'), 'media', ['public_id'], unique=False)

    op.drop_column('media', 'size_bytes')
    op.drop_column('media', 'duration_ms')
    op.drop_column('media', 'height')
    op.drop_column('media', 'width')
    op.drop_column('media', 'url')


def downgrade() -> None:
    op.add_column('media', sa.Column('url', sa.VARCHAR(), autoincrement=False, nullable=False))
    op.add_column('media', sa.Column('width', postgresql.DOUBLE_PRECISION(precision=53), autoincrement=False, nullable=True))
    op.add_column('media', sa.Column('height', postgresql.DOUBLE_PRECISION(precision=53), autoincrement=False, nullable=True))
    op.add_column('media', sa.Column('duration_ms', sa.INTEGER(), autoincrement=False, nullable=True))
    op.add_column('media', sa.Column('size_bytes', sa.BIGINT(), autoincrement=False, nullable=False))
    op.drop_index(op.f('ix_media_public_id'), table_name='media')
    op.drop_column('media', 'public_id')
