"""add sms_receipts table for auto-pay verification

Revision ID: e7f1c3a9b201
Revises: d4a8e2b7c910
Create Date: 2026-12-29 14:00:00.000000
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "e7f1c3a9b201"
down_revision: str | None = "d4a8e2b7c910"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "sms_receipts",
        sa.Column("id", sa.BigInteger(), autoincrement=True, nullable=False),
        sa.Column("tx_ref", sa.String(length=64), nullable=True),
        sa.Column("sms_hash", sa.String(length=64), nullable=False),
        sa.Column("provider", sa.String(length=30), nullable=False),
        sa.Column("currency", sa.String(length=10), nullable=False),
        sa.Column("amount", sa.Float(), nullable=False),
        sa.Column("sender_phone_last9", sa.String(length=12), nullable=False),
        sa.Column("sender_name", sa.String(length=140), nullable=True),
        sa.Column("sender_header", sa.String(length=64), nullable=False),
        sa.Column("raw_text", sa.Text(), nullable=False),
        sa.Column("received_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("status", sa.String(length=20), nullable=False),
        sa.Column("matched_payment_id", sa.BigInteger(), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.ForeignKeyConstraint(["matched_payment_id"], ["payment_requests.id"], ondelete="SET NULL"),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index(op.f("ix_sms_receipts_tx_ref"), "sms_receipts", ["tx_ref"], unique=True)
    op.create_index(op.f("ix_sms_receipts_sms_hash"), "sms_receipts", ["sms_hash"], unique=True)
    op.create_index(op.f("ix_sms_receipts_provider"), "sms_receipts", ["provider"], unique=False)
    op.create_index(op.f("ix_sms_receipts_sender_phone_last9"), "sms_receipts", ["sender_phone_last9"], unique=False)
    op.create_index(op.f("ix_sms_receipts_status"), "sms_receipts", ["status"], unique=False)
    op.create_index(op.f("ix_sms_receipts_matched_payment_id"), "sms_receipts", ["matched_payment_id"], unique=False)


def downgrade() -> None:
    op.drop_index(op.f("ix_sms_receipts_matched_payment_id"), table_name="sms_receipts")
    op.drop_index(op.f("ix_sms_receipts_status"), table_name="sms_receipts")
    op.drop_index(op.f("ix_sms_receipts_sender_phone_last9"), table_name="sms_receipts")
    op.drop_index(op.f("ix_sms_receipts_provider"), table_name="sms_receipts")
    op.drop_index(op.f("ix_sms_receipts_sms_hash"), table_name="sms_receipts")
    op.drop_index(op.f("ix_sms_receipts_tx_ref"), table_name="sms_receipts")
    op.drop_table("sms_receipts")
