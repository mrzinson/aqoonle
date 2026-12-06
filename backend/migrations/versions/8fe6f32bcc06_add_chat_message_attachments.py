"""add_chat_message_attachments

Revision ID: 8fe6f32bcc06
Revises: 4ec0464e0fae
Create Date: 2026-12-06 23:08:43.142667

"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import mysql

# revision identifiers, used by Alembic.
revision: str = '8fe6f32bcc06'
down_revision: Union[str, None] = '4ec0464e0fae'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.add_column('chat_messages', sa.Column('attachments', sa.JSON(), nullable=True))


def downgrade() -> None:
    op.drop_column('chat_messages', 'attachments')
