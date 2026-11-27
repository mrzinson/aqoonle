# Aqoonle — Backend API (FastAPI)

Stateless REST & Streaming API built with Python, FastAPI, SQLAlchemy 2 (async), and Alembic.

## Responsibilities
- **Authentication**: WhatsApp Verification Webhook (`A+V...`) & Firebase Auth (Google/Email ID token verification).
- **Curriculum API**: Books, pages, and exams filtered by curriculum (`somaliland`, `somalia_federal`, `puntland`).
- **AI RAG Service**:
  - Embedding queries with Google Gemini API.
  - Vector similarity search with Qdrant Cloud.
  - Streaming SSE responses grounded in textbooks with precise source chips.
  - Google Search fallback when textbooks do not contain the answer.
- **Exams Service**: Year/subject exam questions (`verified = 1`), scoring, and explanations.

## Deployment
- **Target**: Render Web Service (Managed, Dockerized).
- **Database**: Remote Hostinger MySQL (`utf8mb4`).
- **Storage**: Cloudflare R2 for PDFs and book assets.
