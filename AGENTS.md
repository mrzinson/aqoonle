# AGENTS.md — Project Brief for the AI Coding Assistant

> **READ THIS ENTIRE FILE AT THE START OF EVERY SESSION before writing any code.**
> If something here conflicts with your habits or defaults, this file wins.
> If something is missing or ambiguous, **ask the owner. Do not guess.**

---

## 1. What we are building

**[APP_NAME]** is a real, production mobile app for Somali students (millions of potential users). It has three core parts:

1. **AI Study Chat** — a student asks a question and gets an answer grounded in the official curriculum textbooks (RAG), with a tappable source ("Biology Grade 9, page 45"). If the books don't contain the answer, it falls back to the internet and clearly says so.
2. **Book Reader (inside the app)** — students read the curriculum books page by page *inside the app*. Never send the user to a browser or external site.
3. **Past Exams (inside the app)** — students practice past government/national exams by year and subject: one question at a time, then score, correct answers, and explanations.

Target: **iOS and Android from one codebase**, but the design language is **iOS-native, modern, calm, premium**. It must look like an app Apple would feature, not like a template.

The owner is building this alone with AI assistance. Quality, security, and simplicity matter more than clever code.

---

## 2. Non-negotiable rules for the AI assistant

1. **No AI slop.** Follow Section 8 (Design) strictly. If a screen looks like a generic generated app, redo it.
2. **No VPS, no servers to manage.** Everything runs on managed/hosted services. Do not write Docker Compose files that run databases locally, do not suggest SSH/VPS setup.
3. **The database is already online** (Hostinger MySQL). Nothing is installed locally. Never install MySQL/MariaDB locally and never create a local DB container.
4. **Secrets live only in `.env`.** Never hardcode keys, passwords, or URLs with credentials. Never print secrets in logs. Never ask the owner to paste secrets into chat. Only create `.env.example` (empty values) and read from `.env`. `.env` must be in `.gitignore`.
5. **The Flutter app never talks directly to MySQL, Gemini, Qdrant, or R2.** It only talks to our backend API. The app contains **zero secrets**.
6. **Small steps.** Before a big feature, write a short plan (files to touch, screens, endpoints) and wait for approval. After finishing, say what changed and what the owner must do (e.g. which `.env` keys to add).
7. **Check before adding a dependency.** Verify on pub.dev / PyPI that it is actively maintained and compatible with the current Flutter/Python version. Prefer fewer dependencies.
8. **Keep code clean:** `dart format`, `flutter analyze` with zero warnings; backend uses type hints and passes `ruff`.
9. **Do not change the design system** (tokens, theme, base components) without asking.
10. **Never leave template leftovers** (default counter app, lorem ipsum, placeholder "Welcome" screens, sample Material widgets).

---

## 3. Tech stack

| Layer | Choice | Notes |
|---|---|---|
| Mobile app | **Flutter (Dart)** | Cupertino-first UI. iOS + Android. |
| State management | **Riverpod** | Feature-first structure. |
| Navigation | **go_router** | Native-feeling transitions, swipe-back on iOS. |
| HTTP | **dio** | SSE/stream support for chat. |
| Local storage | **drift** (SQLite) for offline books/exams, **flutter_secure_storage** for tokens | |
| PDF (original pages) | **pdfx** (or similar maintained package) | Used only for the optional "View original PDF" button. |
| Backend API | **Python + FastAPI** (async) | Stateless. Deployed on a **managed** platform (see Open Decisions). |
| Main database | **Hostinger MySQL** (already live, remote) | App data only. Charset `utf8mb4`. |
| Vector database | **Qdrant Cloud** (hosted, free tier to start) | Chunk embeddings for chat search. |
| AI | **Google Gemini API** | Chat generation + embeddings. Backend only. |
| File storage | **Cloudflare R2** (S3-compatible) | PDFs and book assets. Never store PDFs in MySQL. |
| Auth | **Firebase Authentication** (Google, Apple, email) | Backend verifies ID tokens. See Open Decisions. |
| Cache / rate limit | **Redis (hosted, e.g. Upstash)** | Optional at MVP, required before launch. |

### Packages and tools the owner must have installed locally
- Flutter SDK (stable channel), Android Studio (Android SDK + emulator)
- Xcode on a Mac if iOS builds are needed (otherwise test on Android first)
- Python 3.12+ and `uv` or `pip`
- Git
- (Nothing else. **No MySQL, no Docker database, no Redis, no Qdrant locally.**)

---

## 4. Architecture

```
Flutter app (iOS/Android)
        │  HTTPS (JSON + SSE streaming)
        ▼
FastAPI backend  ──►  Hostinger MySQL   (users, books, pages, exams, questions, chats)
        │        ──►  Qdrant Cloud      (embeddings of book chunks)
        │        ──►  Gemini API        (embeddings + answers + optional web grounding)
        │        ──►  Cloudflare R2     (PDF files)
        └────────►    Redis             (cache, rate limits)
```

Why a backend is mandatory: putting MySQL credentials or the Gemini key inside the app would leak them to anyone who unpacks the app. The backend is a thin, secure layer.

### Repository layout
```
/
├── AGENTS.md
├── .env.example
├── .gitignore
├── app/                      # Flutter
│   └── lib/
│       ├── core/             # theme, tokens, router, network, storage, l10n
│       ├── shared/           # reusable widgets (buttons, cards, list rows, skeletons)
│       └── features/
│           ├── onboarding/   # language, grade (fasal), subjects
│           ├── auth/
│           ├── home/
│           ├── chat/
│           ├── library/      # book list + search
│           ├── reader/       # page reader
│           ├── exams/        # pick exam, quiz, results
│           └── profile/      # settings, dark mode, offline downloads
├── backend/
│   ├── app/
│   │   ├── api/v1/           # routers
│   │   ├── core/             # config (pydantic-settings), security, rate limit
│   │   ├── db/               # SQLAlchemy models, session
│   │   ├── services/         # rag, gemini, qdrant, storage
│   │   └── prompts/          # tutor system prompt as .md files
│   └── migrations/           # Alembic
└── ingestion/                # scripts: PDF → pages → chunks → embeddings
```

---

## 5. Database (Hostinger MySQL)

- It is **already hosted and running**. We only connect with credentials from `.env`.
- Use **Alembic migrations** for every schema change. Never edit the live schema by hand.
- Use **utf8mb4** everywhere (Somali characters, Arabic, emoji-safe).
- **Keep connection pools small** (e.g. pool size 5, overflow 5). Hostinger plans limit simultaneous connections; many instances × big pools will break it.
- Remote access must be enabled by the owner in hPanel (Remote MySQL section) and the backend host's IP allowed. If the backend host has changing IPs, **tell the owner**; do not silently open the DB to the whole internet.
- Prefer a separate DB for development vs production if the plan allows. Ask the owner.
- Add indexes on every column used for filtering (`grade`, `subject`, `book_id`, `exam_id`, `user_id`).

### Core tables (adjust via migrations, ask before large changes)
- `users` — id, firebase_uid, name, email, grade, language, created_at
- `books` — id, title, grade, subject, language, cover_url, pdf_url, page_count
- `pages` — id, book_id, page_number, text, (unique: book_id + page_number)
- `exams` — id, year, grade, subject, title, duration_minutes
- `questions` — id, exam_id, number, text, options (JSON), correct_option, explanation, image_url, `verified` (bool)
- `exam_attempts` — id, user_id, exam_id, score, answers (JSON), started_at, finished_at
- `chat_threads` — id, user_id, title, created_at
- `chat_messages` — id, thread_id, role, content, sources (JSON), created_at
- `bookmarks`, `notes`, `highlights` — later

Only `verified = 1` questions are shown in the app.

---

## 6. AI chat (RAG) behavior

**Models (Gemini):** never hardcode model names. Read `GEMINI_CHAT_MODEL` and `GEMINI_EMBED_MODEL` from `.env`. Check the official Gemini API docs for the current model names before coding. Default to a fast "Flash"-tier model for chat (speed matters), embeddings must be multilingual.

**Flow for every question:**
1. Embed the question (query task type).
2. Search Qdrant with a **metadata filter** on the student's `grade` (and `subject` if known).
3. Optionally combine with keyword search, then take the top ~5 chunks.
4. Send chunks + question to Gemini with the tutor system prompt (`backend/app/prompts/tutor.md`).
5. **Stream** the answer to the app (Server-Sent Events). First words must appear in under ~1 second.
6. Return **sources** (book title, page number, book_id) with the answer.
7. If retrieval confidence is low, use Gemini's Google Search grounding, and mark the answer in the UI as *"From the internet — not from your textbooks."*

**Tutor rules (put in the system prompt):**
- Answer in the **same language the student wrote in** (usually Somali, sometimes English/Arabic).
- Explain simply, step by step, like a good teacher. Use the book's terms.
- If the answer is not in the books or search, say so honestly. **Never invent facts or page numbers.**
- Keep answers focused; offer a follow-up question at most.

**Cost/speed controls (required before launch):** per-user rate limits, semantic/exact cache for repeated questions, max output length, retry with backoff, timeouts, and graceful fallback messages.

**Embedding hygiene:** store the embedding model name and dimension in each Qdrant payload so we can re-embed later. Use the same model for documents and queries.

---

## 7. Ingestion pipeline (`/ingestion`)

Run by the owner/AI as scripts, not part of the live API. Must be **idempotent and resumable**.

1. Upload PDF to R2.
2. Extract **per-page text** (PyMuPDF). If a page has little/no text (scanned), OCR it (Gemini vision or OCR tool).
3. Save pages into `pages`.
4. Chunk text (~400–600 tokens, small overlap, **never lose the page number**).
5. Embed chunks with Gemini (document task type).
6. Upsert into Qdrant with payload: `book_id, title, grade, subject, page_number, chunk_id, embed_model`.
7. **Exams:** OCR output is unreliable for numbering and options. Import questions into a reviewable JSON/CSV, **human-verify**, then insert with `verified = 1`.

---

## 8. DESIGN — the most important section

### Goal
The app must feel like a **native iPhone app**: calm, spacious, typographic, precise. Think Apple Notes, Apple Books, Apple Health, Things 3. Premium through restraint, not decoration.

### Use Cupertino, not Material
- Root: `CupertinoApp` (with a custom theme from our tokens).
- Use `CupertinoPageScaffold`, `CupertinoSliverNavigationBar` (large titles that collapse on scroll), `CupertinoTabScaffold`/`CupertinoTabBar` (or a custom blurred tab bar), `CupertinoListSection.insetGrouped`, `CupertinoSearchTextField`, `CupertinoSwitch`, `showCupertinoModalPopup`, `CupertinoActivityIndicator`.
- iOS-style page transitions and **swipe-back gesture** everywhere.
- Do **not** use Material `AppBar`, `FloatingActionButton`, `Drawer`, default `ElevatedButton`, Material ripple, or Material dialogs.
- On Android keep the same look (consistency is intentional), but respect back-button behavior.

### Navigation
Bottom tab bar with 4–5 tabs: **Home · Chat · Library · Exams · Profile**. Each tab keeps its own navigation stack and scroll position.

### Design tokens (single source of truth in `app/lib/core/theme/`)
All colors, spacing, radii, text styles, and durations live in token files. **Widgets never hardcode colors, font sizes, or spacing numbers.**

- **Color:** neutral backgrounds + **one accent color** (owner chooses; keep it in `app_colors.dart`). Semantic tokens: `background`, `secondaryBackground`, `groupedBackground`, `label`, `secondaryLabel`, `tertiaryLabel`, `separator`, `accent`, `success`, `warning`, `destructive`. Use iOS system-color logic for light/dark.
- **Dark mode from day one.** Every screen must be designed and checked in both light and dark. Follow the system setting, allow manual override.
- **Typography:** system font on iOS (SF Pro). On Android bundle **Inter** to match. Use an iOS-like scale: Large Title 34 · Title 22 · Headline 17 semibold · Body 17 · Callout 16 · Subhead 15 · Footnote 13 · Caption 12. Reading text uses line-height ~1.45–1.55. Support **Dynamic Type** (respect system text scaling).
- **Spacing:** 4-pt grid (4, 8, 12, 16, 20, 24, 32, 40). Screen side padding 16–20. Generous whitespace.
- **Corners:** continuous "squircle" corners where possible (`RoundedSuperellipseBorder` in recent Flutter, `ContinuousRectangleBorder` as fallback). Cards ~14–16, buttons ~12–14, sheets ~20–28.
- **Elevation:** almost none. Separate content with grouped backgrounds, thin separators, and spacing. If a shadow is needed, make it very soft and low-opacity.
- **Blur:** use `BackdropFilter` blur on navigation/tab bars and floating input bars only, not everywhere.
- **Icons:** `cupertino_icons` (SF Symbols look). If an icon is missing, use **one** extra consistent set. Never mix several. **No emojis as UI icons.**
- **Motion:** 200–350 ms, ease-out or gentle spring. Subtle and purposeful. Use skeleton loaders (shimmer) for content, spinners only for short actions. Light haptics on key actions (answer selected, send message). Respect "reduce motion".
- **Touch targets:** at least 44×44 pt.
- **Accessibility:** AA contrast, semantic labels, works at large text sizes, no information by color alone.
- **RTL-safe layout:** use `EdgeInsetsDirectional`/`AlignmentDirectional` (Arabic content may appear).

### Screen guidelines

**Onboarding:** short (3 steps max): language → grade (fasal) → optional subjects. Clean, one decision per screen, a single primary button. No carousel of generic illustrations.

**Home:** greeting with the student's name, "Continue reading" card (last book + page), quick access to Chat and Exams, recent activity. Calm, not a dashboard of widgets.

**Chat:**
- Empty state: a few tappable suggested questions based on the student's grade/subjects.
- User message: accent-colored bubble, right aligned.
- AI message: **no bubble**, full-width text with proper Markdown (lists, bold, math-friendly), streaming smoothly.
- Under each AI answer: **source chips** (e.g. `Biology G9 · p.45`). Tapping opens the Reader at that exact page.
- Internet-sourced answers get a clear, subtle label.
- Floating input bar at the bottom with blur, multi-line growth, send button that appears when text exists.
- Long-press a message: Copy, Share, Regenerate.

**Library:** grouped by subject for the student's grade; book covers in a clean grid or inset list; search; download-for-offline control.

**Reader (in-app, never external):**
- Page text rendered beautifully (adjustable font size, themes: white / sepia / dark).
- Swipe or tap to change pages, page indicator, jump to page, search in book, bookmark.
- Optional "View original PDF" button for diagrams/figures.
- Opens at a given page when launched from a chat source.

**Exams:**
- Pick year → subject → start. One question per screen, large readable type, progress bar on top.
- Answer options as clean grouped rows with clear selected/correct/wrong states.
- Results: score summary, then a reviewable list with correct answers and explanations. Optional "Ask AI to explain this question" button that opens Chat with the question pre-filled.

**Profile/Settings:** inset grouped lists, dark mode, language, text size, offline downloads, account deletion, sign out.

**Every screen needs designed loading, empty, error, and offline states.** No blank screens, no raw error text.

### Anti-slop checklist (reject your own work if any of these appear)
- Purple/blue gradient backgrounds, rainbow gradients, neon glows
- Material look (AppBar, FAB, Material cards with heavy shadows)
- Cards inside cards inside cards; borders on everything
- Glassmorphism on every surface
- Everything centered; no clear hierarchy
- Emoji used as icons, or random stock illustrations
- More than one accent color; inconsistent spacing or radius
- Hardcoded colors/sizes in widgets
- Placeholder copy ("Welcome to our amazing app!", lorem ipsum)
- Huge bold headers on every section; ALL CAPS labels
- Spinners everywhere instead of skeletons
- Generic, repeated "AI sparkle" icons

### Process for every new screen
1. State the layout plan in a few lines (hierarchy, components, states).
2. Build with tokens and shared components only.
3. Check: light + dark, small phone (≈375 pt wide), large text size, loading/empty/error states.
4. Fix before reporting done.

---

## 9. Flutter code conventions

- **Feature-first** folders; each feature has `data/` (repository, DTOs), `domain/` (models), `presentation/` (screens, widgets, providers).
- Business logic in providers/repositories, **not in widgets**.
- Small, `const`-friendly widgets; extract reusable ones to `shared/`.
- Typed errors (`Failure` classes) mapped to friendly UI messages (in Somali/English via l10n).
- **Localization:** all user-visible strings in ARB files. Default Somali (`so`), also English (`en`). Note: Flutter's built-in widgets do not ship Somali strings, so add a custom localization delegate that falls back to English for built-in Material/Cupertino texts.
- API base URL passed via `--dart-define=API_BASE_URL=...` (not a secret). No other config in the app.
- Handle offline gracefully: cached books/exams readable without internet; chat shows a clear offline state.
- Performance: lazy lists (`ListView.builder`/slivers), cache images, avoid rebuilding whole screens.

## 10. Backend conventions

- FastAPI, fully async, Pydantic v2 models, SQLAlchemy 2 (async) + Alembic.
- Config via `pydantic-settings` reading `.env`. Fail fast with a clear message if a required variable is missing.
- Versioned routes: `/v1/...`. Health check at `/health`.
- Auth dependency verifies the Firebase ID token on every protected route.
- Chat endpoint streams via SSE. Handle client disconnects.
- Rate limiting per user and per IP. Request timeouts. Consistent JSON error format.
- Stateless: no local disk state, no in-memory sessions (multiple instances will run).
- Log useful info, never secrets or full user content.
- Ship a `Dockerfile` so any managed host (Cloud Run, Render, Railway, etc.) can run it.

---

## 11. Environment variables

The owner fills `.env`. The AI maintains `.env.example` (keys only, empty values) and reads everything via config.

```
# --- App ---
APP_ENV=development

# --- Hostinger MySQL (already online) ---
DB_HOST=
DB_PORT=3306
DB_NAME=
DB_USER=
DB_PASSWORD=

# --- Gemini ---
GEMINI_API_KEY=
GEMINI_CHAT_MODEL=
GEMINI_EMBED_MODEL=

# --- Qdrant Cloud ---
QDRANT_URL=
QDRANT_API_KEY=

# --- Cloudflare R2 ---
R2_ACCOUNT_ID=
R2_ACCESS_KEY_ID=
R2_SECRET_ACCESS_KEY=
R2_BUCKET=
R2_PUBLIC_BASE_URL=

# --- Auth (Firebase) ---
FIREBASE_PROJECT_ID=
FIREBASE_SERVICE_ACCOUNT_PATH=

# --- Redis (optional at MVP, required before launch) ---
REDIS_URL=
```

Flutter app: only `API_BASE_URL` via `--dart-define`.

When a task needs a new variable, add it to `.env.example` and tell the owner exactly what to fill in.

---

## 12. Build order (do not skip ahead)

1. **Foundation:** Flutter project, Cupertino theme, tokens (light/dark), base shared components, router, l10n. *Show the owner the look before building features.*
2. **Backend skeleton:** FastAPI, config, DB connection to Hostinger, Alembic, health check.
3. **Auth + onboarding** (grade selection).
4. **Library + Reader** (books from API, page text, offline caching).
5. **Ingestion pipeline** with 2–3 sample books.
6. **Chat (RAG)** with streaming, sources, internet fallback.
7. **Exams** (list, quiz, results, explanations, "ask AI").
8. **Polish:** empty/error/offline states, accessibility, animations, rate limiting, caching.
9. **Release prep:** app icon, splash, privacy policy, in-app account deletion, store listings.

Store notes: Apple requires "Sign in with Apple" if other social logins are offered, and in-app account deletion. Content rights for the books must be confirmed by the owner before publishing.

---

## 13. Open decisions (ask the owner, do not decide alone)

- [x] App name and accent color (Decided: Aqoonle, Light #E8541E, Dark #FF7A45)
- [x] Backend hosting platform (Decided: Render web service + Hostinger MySQL)
- [x] Auth methods to enable (Decided: WhatsApp Verification Bot + Email / Google)
- [x] Curriculum / Regional breakdown (Decided: Somaliland vs Somalia Federal + States)
- [x] Multi-directory repository layout (Decided: backend, mobile-app, admin-panel, website)
- [ ] Default UI language(s) and which book languages exist
- [ ] Monetization (free, ads, subscription) — affects architecture
- [ ] Separate dev/production databases

## 14. Decisions log

_The AI appends short dated notes here whenever the owner makes a decision._

- **2026-11-27:**
  - **App Name:** Aqoonle.
  - **Accent Colors:** Light mode `#E8541E`, Dark mode `#FF7A45`.
  - **Backend Host:** Render (containerized web service, fully managed).
  - **Auth Methods:**
    1. Phone verification via WhatsApp bot: User enters phone number, app opens WhatsApp with pre-filled code `A+V...`. Backend webhook validates receipt and completes login.
    2. Email / Continue with Google.
  - **Curriculum Architecture:** Segmented at onboarding into:
    - Somaliland (exclusive curriculum books & exams).
    - Somalia Federal (broken down by federal member states e.g. Puntland, Galmudug, Banaadir, Hirshabelle, South West, Jubaland).
    - Strict metadata filtering across MySQL and Qdrant to prevent cross-curriculum leakage.
  - **Repository Structure:** Organised into 4 core folders: `backend/`, `mobile-app/`, `admin-panel/`, and `website/` (plus `ingestion/`).
