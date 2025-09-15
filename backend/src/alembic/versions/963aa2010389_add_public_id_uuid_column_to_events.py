"""Add public_id_uuid column to events

Revision ID: 963aa2010389
Revises: 959ee0218222
Create Date: 2024-01-25 15:57:20.200370

"""

from alembic import op
import sqlalchemy as sa
from ulid import ULID


# revision identifiers, used by Alembic.
revision = "963aa2010389"
down_revision = "959ee0218222"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.add_column("events", sa.Column("public_id_uuid", sa.UUID()))

    conn = op.get_bind()
    for event_id, public_id in conn.execute(
        sa.text("select id, public_id from events;")
    ):
        public_id_uuid = ULID.from_str(public_id).to_uuid()
        conn.execute(
            sa.text(
                f"update events set public_id_uuid = '{public_id_uuid}' where id = {event_id}"
            )
        )

    op.alter_column("events", "public_id_uuid", nullable=False)

    op.drop_constraint("events_public_id_key", "events", type_="unique")
    op.create_index(
        op.f("ix_events_public_id_uuid"), "events", ["public_id_uuid"], unique=True
    )
    op.drop_constraint("users_username_key", "users", type_="unique")
    op.create_index(op.f("ix_users_username"), "users", ["username"], unique=True)


def downgrade() -> None:
    op.drop_index(op.f("ix_users_username"), table_name="users")
    op.create_unique_constraint("users_username_key", "users", ["username"])
    op.drop_index(op.f("ix_events_public_id_uuid"), table_name="events")
    op.create_unique_constraint("events_public_id_key", "events", ["public_id"])
    op.drop_column("events", "public_id_uuid")
