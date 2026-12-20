from fastapi import APIRouter
from fastapi.responses import HTMLResponse

router = APIRouter(tags=["Legal & Play Store"])

_BASE_STYLE = """
<style>
  :root { color-scheme: light dark; }
  body {
    font-family: -apple-system, BlinkMacSystemFont, "SF Pro Text", "Inter", system-ui, sans-serif;
    margin: 0; padding: 32px 20px; line-height: 1.65;
    background: #F5F5F7; color: #1D1D1F;
  }
  @media (prefers-color-scheme: dark) {
    body { background: #0B0B0F; color: #F5F5F7; }
    .card { background: #16161C !important; border-color: rgba(255,255,255,0.12) !important; }
    .muted { color: #A1A1AA !important; }
  }
  .wrap { max-width: 740px; margin: 0 auto; }
  .card {
    background: #FFFFFF; border: 1px solid rgba(0,0,0,0.08);
    border-radius: 20px; padding: 28px;
  }
  h1 { margin: 0 0 8px; font-size: 28px; letter-spacing: -0.02em; }
  h2 { margin: 24px 0 8px; font-size: 18px; color: #E8541E; }
  .muted { color: #6E6E73; font-size: 14px; margin-bottom: 20px; }
  ul { padding-left: 20px; }
  li { margin-bottom: 6px; }
  .cta {
    display: inline-block; margin-top: 12px; padding: 11px 20px;
    background: #E8541E; color: #FFFFFF; text-decoration: none;
    border-radius: 999px; font-weight: 600; font-size: 15px;
  }
</style>
"""


@router.get("/privacy", response_class=HTMLResponse)
async def privacy_policy() -> HTMLResponse:
    html = f"""<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>Aqoonle — Privacy Policy</title>
  {_BASE_STYLE}
</head>
<body>
  <div class="wrap">
    <div class="card">
      <h1>Aqoonle Privacy Policy</h1>
      <p class="muted">Effective Date: December 20, 2026 · Developer: Aqoonle (Xamze Maxamuud Cali)</p>
      <p>
        Aqoonle is an educational study companion built for Somali students (Grades 1–8 and Form 1–4).
        We respect your privacy and collect only the information needed to provide curriculum textbooks,
        past national exams, and AI study assistance.
      </p>

      <h2>1. Information We Collect</h2>
      <ul>
        <li><strong>Account &amp; Profile:</strong> Name, phone number (for WhatsApp verification) or email address (for email or Google Sign-In), selected curriculum, state, grade level, and age.</li>
        <li><strong>Study Activity:</strong> AI Study Chat messages, uploaded homework/exam photos, and exam practice results.</li>
        <li><strong>Subscription &amp; Billing Records:</strong> Plan tier and payment confirmation metadata for manual Zaad, eDahab, or EVC Plus top-ups.</li>
      </ul>

      <h2>2. How We Use Your Information</h2>
      <ul>
        <li>Authenticate your account securely and remember your curriculum and grade level.</li>
        <li>Deliver curriculum-matched textbooks, past exams, and AI explanations (including analyzing photos you explicitly attach).</li>
        <li>Prevent abuse and manage your plan usage.</li>
      </ul>

      <h2>3. Data Sharing &amp; Security</h2>
      <ul>
        <li>All data transmitted between the Aqoonle app and our servers is encrypted in transit via HTTPS/TLS.</li>
        <li>We never sell your personal information to advertisers or third parties.</li>
        <li>AI prompts and attached study photos are processed solely to generate your study responses.</li>
      </ul>

      <h2>4. Data Retention &amp; Account Deletion</h2>
      <p>
        You can permanently delete your account and all associated data at any time inside the app
        (<em>Profile → History &amp; Data → Delete Account</em>) or via our
        <a href="/delete-account" style="color:#E8541E;">Account Deletion page</a>.
      </p>

      <h2>5. Contact Us</h2>
      <p>
        If you have any questions about this Privacy Policy, contact us via WhatsApp or phone at
        <strong>+252637930329</strong>.
      </p>
    </div>
  </div>
</body>
</html>"""
    return HTMLResponse(content=html)


@router.get("/delete-account", response_class=HTMLResponse)
async def delete_account_page() -> HTMLResponse:
    html = f"""<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>Aqoonle — Delete Account &amp; Data</title>
  {_BASE_STYLE}
</head>
<body>
  <div class="wrap">
    <div class="card">
      <h1>Delete Your Aqoonle Account</h1>
      <p class="muted">Permanent account and data removal instructions for Aqoonle users.</p>

      <h2>Option 1: Delete Immediately Inside the App (Recommended)</h2>
      <ul>
        <li>Open the <strong>Aqoonle</strong> app and sign in.</li>
        <li>Open the <strong>Profile / Settings</strong> screen.</li>
        <li>Tap <strong>History &amp; Data</strong> → <strong>Delete Account</strong> and confirm.</li>
      </ul>

      <h2>Option 2: Request Deletion Without the App</h2>
      <p>
        If you already uninstalled Aqoonle or cannot access the app, message our support team with your
        registered phone number or email address and we will permanently delete your account within 24 hours.
      </p>
      <a class="cta" href="https://wa.me/252637930329?text=Fadlan%20tirtir%20akoonkayga%20Aqoonle">
        Request Deletion via WhatsApp (+252637930329)
      </a>

      <h2>What Data Is Permanently Deleted</h2>
      <ul>
        <li>Your user profile (name, email, phone number, grade, and curriculum preferences).</li>
        <li>All saved AI chat threads, messages, and uploaded study images.</li>
        <li>All past exam attempts, AI exam sessions, and subscription records.</li>
      </ul>
    </div>
  </div>
</body>
</html>"""
    return HTMLResponse(content=html)
