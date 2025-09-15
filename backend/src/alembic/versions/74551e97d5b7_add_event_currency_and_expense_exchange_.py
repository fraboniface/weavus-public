"""Add event currency and expense exchange rate

Revision ID: 74551e97d5b7
Revises: b50cdf9cc1a8
Create Date: 2024-07-22 18:24:04.029596

"""

from alembic import op
import sqlalchemy as sa


# revision identifiers, used by Alembic.
revision = "74551e97d5b7"
down_revision = "b50cdf9cc1a8"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.add_column(
        "users",
        sa.Column(
            "preferred_currency",
            sa.CHAR(length=3),
            nullable=False,
            server_default="EUR",
        ),
    )
    op.add_column(
        "events",
        sa.Column("currency", sa.CHAR(length=3), nullable=False, server_default="EUR"),
    )
    op.add_column("expenses", sa.Column("exchange_rate", sa.Float(), nullable=True))
    op.alter_column(
        "expenses",
        "currency",
        type_=sa.CHAR(length=3),
        postgresql_using="currency::text",
    )
    op.alter_column(
        "poll_options",
        "currency",
        type_=sa.CHAR(length=3),
        postgresql_using="currency::text",
    )
    op.execute("DROP TYPE currency;")


def downgrade() -> None:
    op.drop_column("users", "preferred_currency")
    op.drop_column("expenses", "exchange_rate")
    op.drop_column("events", "currency")

    op.execute("CREATE TYPE currency AS ENUM ('EUR', 'USD', 'GBP');")
    op.alter_column(
        "expenses",
        "currency",
        type_=sa.Enum("EUR", "USD", "GBP", name="currency"),
        postgresql_using="currency::currency",
    )
    op.alter_column(
        "poll_options",
        "currency",
        type_=sa.Enum("EUR", "USD", "GBP", name="currency"),
        postgresql_using="currency::currency",
    )
