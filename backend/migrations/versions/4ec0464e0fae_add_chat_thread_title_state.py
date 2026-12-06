"""add_chat_thread_title_state

Revision ID: 4ec0464e0fae
Revises: 2cb62b774c25
Create Date: 2026-12-06 22:36:40.782478

"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import mysql

# revision identifiers, used by Alembic.
revision: str = '4ec0464e0fae'
down_revision: Union[str, None] = '2cb62b774c25'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.add_column(
        'chat_threads',
        sa.Column('title_locked', sa.Boolean(), server_default=sa.text('0'), nullable=False),
    )
    op.add_column(
        'chat_threads',
        sa.Column('meaningful_user_count', sa.Integer(), server_default=sa.text('0'), nullable=False),
    )


def downgrade() -> None:
    op.drop_column('chat_threads', 'meaningful_user_count')
    op.drop_column('chat_threads', 'title_locked')
