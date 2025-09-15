"""Add fields for managing rights and other things

Revision ID: 9a62f0a6edd4
Revises: 74551e97d5b7
Create Date: 2024-08-28 18:31:34.071260

"""

from alembic import op
import sqlalchemy as sa
from sqlalchemy.sql import table


# revision identifiers, used by Alembic.
revision = "9a62f0a6edd4"
down_revision = "74551e97d5b7"
branch_labels = None
depends_on = None

users_events = table("users_events")


def upgrade() -> None:
    op.add_column(
        "events",
        sa.Column(
            "all_day", sa.Boolean(), nullable=False, server_default=sa.sql.false()
        ),
    )
    op.add_column(
        "events",
        sa.Column(
            "centralized", sa.Boolean(), nullable=False, server_default=sa.sql.true()
        ),
    )
    op.add_column(
        "events",
        sa.Column(
            "guests_can_invite",
            sa.Boolean(),
            nullable=False,
            server_default=sa.sql.false(),
        ),
    )
    op.add_column(
        "events",
        sa.Column(
            "guests_can_see_guests",
            sa.Boolean(),
            nullable=False,
            server_default=sa.sql.true(),
        ),
    )
    op.add_column(
        "events",
        sa.Column(
            "guests_can_send_messages",
            sa.Boolean(),
            nullable=False,
            server_default=sa.sql.true(),
        ),
    )

    op.add_column(
        "media",
        sa.Column(
            "show_in_gallery",
            sa.Boolean(),
            nullable=False,
            server_default=sa.sql.true(),
        ),
    )
    op.add_column("media", sa.Column("description", sa.String(), nullable=True))
    op.add_column(
        "messages",
        sa.Column(
            "modified", sa.Boolean(), nullable=False, server_default=sa.sql.false()
        ),
    )
    op.add_column(
        "polls",
        sa.Column(
            "anonymous", sa.Boolean(), nullable=False, server_default=sa.sql.false()
        ),
    )

    # these columns must be filled depending on users_events.invitation_reply
    participation_type = sa.Enum("INITIAL", "YES", "NO", "MAYBE", name="participation")
    participation_type.create(op.get_bind(), checkfirst=True)
    op.add_column(
        "users_events",
        sa.Column(
            "participation",
            participation_type,
            nullable=True,
        ),
    )
    op.add_column(
        "users_events", sa.Column("notifications", sa.Boolean(), nullable=True)
    )
    op.add_column("users_events", sa.Column("hide_event", sa.Boolean(), nullable=True))

    op.execute("""
        UPDATE events
        SET all_day = TRUE
        WHERE start::time = '00:00:00' AND ("end" IS NULL OR "end"::time = '23:59:00')
    """)

    op.execute("""
        UPDATE users_events
        SET participation = 'YES',
            notifications = TRUE,
            hide_event = FALSE
        WHERE invitation_reply = TRUE
    """)

    op.execute("""
        UPDATE users_events
        SET participation = 'NO',
            notifications = FALSE,
            hide_event = TRUE
        WHERE invitation_reply = FALSE
    """)

    op.execute("""
        UPDATE users_events
        SET participation = 'MAYBE',
            notifications = TRUE,
            hide_event = FALSE
        WHERE invitation_reply IS NULL AND last_seen_info IS NOT NULL
    """)

    op.execute("""
        UPDATE users_events
        SET participation = 'INITIAL',
            notifications = TRUE,
            hide_event = FALSE
        WHERE invitation_reply IS NULL AND last_seen_info IS NULL
    """)

    # Alter the columns to be non-nullable
    op.alter_column("users_events", "participation", nullable=False)
    op.alter_column("users_events", "notifications", nullable=False)
    op.alter_column("users_events", "hide_event", nullable=False)


def downgrade() -> None:
    op.drop_column("users_events", "hide_event")
    op.drop_column("users_events", "notifications")
    op.drop_column("users_events", "participation")
    op.drop_column("polls", "anonymous")
    op.drop_column("messages", "modified")
    op.drop_column("media", "description")
    op.drop_column("media", "show_in_gallery")
    op.drop_column("events", "guests_can_send_messages")
    op.drop_column("events", "guests_can_see_guests")
    op.drop_column("events", "guests_can_invite")
    op.drop_column("events", "centralized")
    op.drop_column("events", "all_day")

    participation_type = sa.Enum("INITIAL", "YES", "NO", "MAYBE", name="participation")
    participation_type.drop(op.get_bind())
