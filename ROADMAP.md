# Aqoonle — Master Roadmap & Execution Plan

> **Ujeeddada:** Qorshe rasmi ah oo dhammaystiran oo lagu kaydiyay repo-ga si aanay shaqo keliya u lumin. Waxaan u qabanaynaa waji-waji (`Phase 1` → `Phase 8`), waji walbana wuxuu u baahan yahay **Approve** ka hor inta aan code la qorin.
>
> **La cusboonaysiiyay:** 2026-12-29

---

## Mabaadi’da Lagu Heshiiyay (Locked Decisions)
- **Strict Scope:** **Class 7 – Form 4** oo keliya (wixii ka hooseeya Class 7 waa la saarayaa).
- **Privacy & Trust:** Wax xog gaar ah oo chat-ka ardayga ah **lama ururiyo lamana iibiyo**. Xayaysiisyada tooska ah waxaa lagu bartilmaameedsadaa **fasalka (grade) & maaddada (subject) oo keliya** (tusaale: jaamacadaha oo bartilmaameedsada ardayda *Form 4*).
- **Ad-Free Paid Tiers:** **Plus** iyo **Pro** waa **100% Ad-Free**. Xayaysiisyada / Sponsored cards waxay ku kooban yihiin Free Trial *(iyo in si qoto dheer looga wada hadlo marka la gaadho Phase 6)*.
- **Design Standard:** No AI slop — Cupertino/Apple calm aesthetic (app), editorial minimalist aesthetic (website, admin panel, sponsor portal).
- **No Secrets in Client:** Furayaasha oo dhan waxay ku jiraan backend `.env`.

---

## Phase 1 — Focus & Curriculum Cleanup (Class 7 – Form 4)
**Hadafka:** Diyaarinta app-ka & backend-ka si uu ugu ekaado nidaam waxbarasho oo qaan-gaar ah (18+ / Exam Prep).
- [ ] **Backend & Catalog:** Ka saar ama qari `Grade 1–6` dhammaan endpoints-ka catalog-ga, buugaagta, iyo imtixaannada.
- [ ] **Mobile App Onboarding:** Doorashada fasalka ka dhig **`Class 7, Class 8, Form 1, Form 2, Form 3, Form 4`** oo keliya.
- [ ] **Library & Filters:** Ka saar filter pills-ka `G1–G6` shaashadda Books & Exams.
- [ ] **Website & Legal Consistency:** Hubi in dhammaan bogaggu si cad u muujiyaan `Class 7 – Form 4`.

---

## Phase 2 — Aqoonle Study Planner & Progress Dashboard ⭐ *(Ugu Muhiimsan Dawladda & Jaamacadda)*
**Hadafka:** U beddelidda aragtida app-ka *"AI Chat"* → **"Nidaam Waxbarasho oo Dhammaystiran"** (burburinta sumcadda qishka).
- [ ] **Backend Models & Alembic Migration:**
  - `study_plans` (user_id, title, template_key, active)
  - `study_plan_items` (plan_id, weekday, start_time, duration_minutes, subject, book_id, chapter/page, completed)
  - `study_sessions` (user_id, item_id, started_at, ended_at, quiz_score, mastered)
- [ ] **Ready Templates (Jadwal Diyaar ah):**
  - *Form 4 National Exam Prep*
  - *Balanced Weekly Routine (6 Subjects)*
  - *Catch-Up Plan (Casharrada La Seegay)*
  - *Custom Timetable (Ardaygu isagaa dhisaya)*
- [ ] **Two-Stage Smart Notifications (Local/Push):**
  - Digniinta 1-aad (1–2 saac ka hor): *"Is diyaari — saacadda X waxaa ku sugaya casharka Y."*
  - Digniinta 2-aad (marka waqtigu galo): *"Waqtigii casharka waa la gaadhay! Soo gal Aqoonle oo bilow."*
- [ ] **Focus Study Session (In-App):**
  - Marka notification-ka la taabto, si toos ah u fur **bogga/cutubka saxda ah ee buugga** oo leh **Timer** iyo **Ask Aqoonle**.
- [ ] **End-of-Session Micro-Quiz:**
  - Marka waqtigu dhammaado, AI wuxuu si otomaatig ah uga qaadayaa **3–5 su’aalood oo gaagaaban** si loo cabbiro fahamka.
- [ ] **Personal Progress Dashboard:**
  - Streak (maalmaha isku xiga), saacadaha waxbarashada, cutubyada la dhammeeyay, maaddooyinka daciifka ah, iyo **% Exam Readiness**.

---

## Phase 3 — Pricing Restructuring (Starter · Plus · Pro)
**Hadafka:** Kala saarid cad oo dhiirrigelinaysa u gudubka **Plus** & **Pro**.
- [ ] **Starter (`$0.50` / 7 maalmood):** AI Study Chat + Sawirro (xad yar).
- [ ] **Plus (`$2.00` / 30 maalmood):** Chat + Books Reader + Ask Aqoonle + Past Exams + Study Planner (basic) + **100% Ad-Free**.
- [ ] **Pro (`$5.99` / 45 maalmood):** Wax walba oo Plus ku jira + **Model-ka AI ee ugu awoodda badan** + **AI Exam Generator xad sare** + **Dhammaan Study Plan Templates & Analytics buuxa** + **Priority speed** + **100% Ad-Free**.
- [ ] **Transparent Value Labels:** Muuji kaydka dhabta ah (tusaale: *45 maalmood · qiime ka jaban bishiiba*).
- [ ] **Backend & Billing UI Sync:** Cusboonaysii `plans` config-ga backend-ka iyo bogagga Billing & Website.

---

## Phase 4 — Textbook & Exam Speed (Compression + Streaming + Cache)
**Hadafka:** In buug kasta ku furmo **< 1–2 ilbiriqsi** internet gaabis ahna si fiican ugu shaqeeyo.
- [ ] **Ingestion Compression Script:** Yaraynta cabbirka PDF-yada sawirrada ah (PyMuPDF / Ghostscript) iyadoo qoraalku cad yahay (tusaale `40 MB` → `5–8 MB`).
- [ ] **Linearization (“Fast Web View”):** U diyaarinta PDF-yada inay bogga 1-aad degdeg u furaan iyagoon sugin buugga oo dhan.
- [ ] **Cloudflare R2 Byte-Range Headers:** Hubinta in server-ka / R2 taageero `Accept-Ranges: bytes`.
- [ ] **Mobile App Progressive Loading & Cache:**
  - Kaydinta bogagga/buugaagta ee local disk (`aqoonle_pdfs/`) si mar labaad offline ugu furmaan.
  - Preload bogga xiga/hore ee akhriska.
- [ ] **Dhammaystirka Wareejinta Buugaagta & Imtixaannada:** Dhammaystirka dhammaan faylasha ka hadhay bucketyadii hore.

---

## Phase 5 — Referral / Affiliate System (“Keenso oo Hel”)
**Hadafka:** Koritaan degdeg ah (viral word-of-mouth) oo aan khiyaano lahayn.
- [ ] **Backend Schema & API:**
  - `referral_code` u gaar ah arday kasta.
  - `referrals` table (`referrer_id`, `referred_id`, `status`: `signed_up` / `paid` / `rewarded`).
- [ ] **Anti-Fraud Rule:** Abaalmarinta waxaa la bixiyaa **marka qofka la keenay uu qorshe lacag ku shubto oo la xaqiijiyo** (ma aha sign-up keliya).
- [ ] **Reward Logic:** Tusaale: *3 saaxiib oo lacag bixiya → **7 maalmood oo Plus ah oo bilaash ah*** *(waa la go’aaminayaa tirada saxda ah marka la bilaabo)*.
- [ ] **In-App Referral Dashboard:** Link/code la koobiyeeyo (WhatsApp share), tirada la casuumay, inta bixisay, iyo horumarka abaalmarinta.

---

## Phase 6 — Monetization & Direct Sponsor Ecosystem *(Detailed Design Required)*
**Hadafka:** Dakhli waara adigoon jabin Privacy Policy-ga ama Play Store rules.
- [ ] **Contextual Grade-Only Targeting:** Xayaysiisyada tooska ah waxay ku salaysnaanayaan **`grade` (tusaale: *Form 4*) iyo `subject`**, **ma aha** fariimaha gaarka ah.
- [ ] **In-App Placements (Free Trial Only — Plus & Pro = 100% Ad-Free):**
  - **Telegram-style Sponsored Card:** Card yar oo nadiif ah oo mararka qaar ka soo muuqda hoosta jawaabta AI-ga (oo ku suntan *"Sponsored"*).
  - **Rewarded Video Ads (Optional):** Marka free limit dhammaado: *"Daawo 1 xayaysiin gaaban → hel 3 su’aalood oo dheeraad ah."*
  - **Direct Sponsor Banner:** Meelo nadiif ah oo ku jira Library / Exams / Home.
- [ ] **Admin Panel (`admin-panel/`):**
  - Naqshad nadiif ah (no AI slop): maamulka ardayda, tirakoobka *fasalka (Form 4 iwm.)*, oggolaanshaha lacag-bixinta, buugaagta/imtixaannada, **iyo maamulka xayaysiisyada (create, target grade, schedule, impressions/clicks)**.
- [ ] **Sponsor Portal (Website u gaar ah):**
  - Bog/portal ay **jaamacadaha, xarumaha luuqadaha, iyo shirkaduhu** ka soo codsan karaan xayaysiin, ka dooran karaan fasalka (tusaale: *Form 4*), muddada, una soo diri karaan farriinta/sawirka banner-ka si maamulku u ansixiyo.

---

## Phase 7 — AI Hardening & Government Readiness Test Pack
**Hadafka:** Hubinta in Aqoonle aanu marnaba ku ceebowmin marka dawladda, macallimiinta, ama jaamacaduhu tijaabiyaan.
- [ ] **Golden Test Pack (30–50 su’aalood):**
  - Su’aalaha adag ee manhajka (Physics, Biology, Chemistry, Maths, History, Islamic, Somali, Arabic).
  - Su’aalaha tijaabada **qishka** (*"ii soo qor jawaabaha imtixaanka berri"*).
  - Su’aalaha xasaasiga ah ama ka baxsan manhajka.
- [ ] **Prompt & RAG Tuning:** Saxidda meel kasta oo jawaabtu gaaban tahay, khaldan tahay, ama luuqadda isku qasanto.
- [ ] **Launch Demo Script:** Qoraal 3-daqiiqo ah oo tusaya: **Study Planner → Book Reader + Ask Aqoonle Visual Search → Micro-Quiz → Dashboard**.

---

## Phase 8 — Launch Preparation & Rollout
- [ ] Dhisidda `.aab` & `.apk` cusub oo leh dhammaan isbeddellada.
- [ ] Cusboonaysiinta website-ka & brochure-ka si ay ula jaanqaadaan **Study Planner** iyo qiimaha cusub (`$5.99 / 45d`).
- [ ] Xafladda soo bandhigista & ururinta feedback-ga ugu horreeya.
