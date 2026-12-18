"""add_exam_cover_and_pdf_urls

Revision ID: c3b9f1a2d4e5
Revises: 14887a413ec8
Create Date: 2026-12-18 11:25:00.000000

"""
from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

# revision identifiers, used by Alembic.
revision: str = "c3b9f1a2d4e5"
down_revision: str | None = "14887a413ec8"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.add_column("exams", sa.Column("cover_url", sa.String(length=512), nullable=True))
    op.add_column("exams", sa.Column("pdf_url", sa.String(length=512), nullable=True))


def downgrade() -> None:
    op.drop_column("exams", "pdf_url")
    op.drop_column("exams", "cover_url")
