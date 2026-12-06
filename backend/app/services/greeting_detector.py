import re

_PUNCT_RE = re.compile(r"[^\w\s\u0600-\u06FF]", re.UNICODE)
_SPACE_RE = re.compile(r"\s+")

_GREETING_PHRASES: frozenset[str] = frozenset(
    {
        # English
        "hi",
        "hii",
        "hiii",
        "hello",
        "hey",
        "heyy",
        "yo",
        "sup",
        "good morning",
        "good afternoon",
        "good evening",
        "good night",
        "morning",
        "how are you",
        "whats up",
        "what is up",
        "thanks",
        "thank you",
        "ok",
        "okay",
        # Somali
        "asc",
        "asalamu calaykum",
        "asalaamu calaykum",
        "assalamu calaykum",
        "assalamu alaikum",
        "asalaamu alaykum",
        "asalamu alaykum",
        "salam",
        "salaam",
        "wcs",
        "wc",
        "wacalaykum",
        "wacalaykuma salaam",
        "subax wanaagsan",
        "galab wanaagsan",
        "habeen wanaagsan",
        "maalin wanaagsan",
        "nabadeey",
        "haye",
        "hayeh",
        "see tahay",
        "sidee tahay",
        "sidee tihiin",
        "iska warran",
        "iska waran",
        "waran",
        "mahadsanid",
        "waad mahadsan tahay",
        "haa",
        "maya",
        # Arabic
        "السلام عليكم",
        "وعليكم السلام",
        "مرحبا",
        "مرحباً",
        "اهلا",
        "أهلا",
        "أهلاً",
        "صباح الخير",
        "مساء الخير",
        "كيف حالك",
        "سلام",
        "شكرا",
        "شكراً",
    }
)


def _normalize_text(text: str) -> str:
    cleaned = _PUNCT_RE.sub(" ", text.lower())
    return _SPACE_RE.sub(" ", cleaned).strip()


def is_greeting_only(text: str) -> bool:
    """
    Returns True ONLY when the entire message is a greeting/phatic expression
    in Somali, English, or Arabic (or a short combination like "asc sidee tahay").
    Returns False if the message includes a real question or study topic.
    """
    norm = _normalize_text(text)
    if not norm:
        return False

    if norm in _GREETING_PHRASES:
        return True

    # Allow combined greetings like "asc haye", "hi how are you", "asalaamu calaykum sidee tahay"
    words = norm.split()
    if len(words) > 6:
        return False

    idx = 0
    while idx < len(words):
        matched = False
        for span in (3, 2, 1):
            if idx + span <= len(words):
                candidate = " ".join(words[idx : idx + span])
                if candidate in _GREETING_PHRASES:
                    idx += span
                    matched = True
                    break
        if not matched:
            return False
    return True


def derive_temporary_title(message: str, max_len: int = 48) -> str:
    """Derives a clean temporary title from a direct question or topic."""
    single_line = _SPACE_RE.sub(" ", message.strip()).strip()
    if not single_line:
        return "New Chat"
    if len(single_line) <= max_len:
        return single_line
    truncated = single_line[:max_len].rsplit(" ", 1)[0].strip()
    return (truncated or single_line[:max_len]).rstrip(".,;:!?") + "..."
