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
    .lang-bar { background: rgba(255,255,255,0.08) !important; }
    .lang-btn { color: #E4E4E7 !important; }
  }
  .wrap { max-width: 760px; margin: 0 auto; }
  .topbar {
    display: flex; align-items: center; justify-content: space-between;
    flex-wrap: wrap; gap: 12px; margin-bottom: 18px;
  }
  .nav-links { display: flex; gap: 14px; font-size: 14px; font-weight: 600; }
  .nav-links a { color: #E8541E; text-decoration: none; }
  .lang-bar {
    display: inline-flex; padding: 4px; border-radius: 999px;
    background: rgba(0,0,0,0.06); gap: 4px;
  }
  .lang-btn {
    border: none; background: transparent; padding: 7px 14px; border-radius: 999px;
    font-size: 13px; font-weight: 600; cursor: pointer; color: #1D1D1F;
  }
  .lang-btn.active {
    background: #E8541E; color: #FFFFFF !important;
  }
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
  .hidden { display: none; }
</style>
"""

_LANG_SCRIPT = """
<script>
  function setLang(lang) {
    document.querySelectorAll('[data-lang]').forEach(el => {
      el.classList.toggle('hidden', el.getAttribute('data-lang') !== lang);
    });
    document.querySelectorAll('[data-lang-btn]').forEach(btn => {
      btn.classList.toggle('active', btn.getAttribute('data-lang-btn') === lang);
    });
    try { localStorage.setItem('aqoonle_legal_lang', lang); } catch (e) {}
  }
  (function () {
    var saved = 'en';
    try { saved = localStorage.getItem('aqoonle_legal_lang') || 'en'; } catch (e) {}
    setLang(saved);
  })();
</script>
"""


def _topbar(active: str) -> str:
    return f"""
    <div class="topbar">
      <div class="nav-links">
        <a href="/privacy"{' style="text-decoration:underline"' if active == 'privacy' else ''}>Privacy Policy</a>
        <a href="/terms"{' style="text-decoration:underline"' if active == 'terms' else ''}>Terms of Use</a>
        <a href="/delete-account"{' style="text-decoration:underline"' if active == 'delete' else ''}>Delete Account</a>
      </div>
      <div class="lang-bar">
        <button type="button" class="lang-btn active" data-lang-btn="en" onclick="setLang('en')">English</button>
        <button type="button" class="lang-btn" data-lang-btn="so" onclick="setLang('so')">Af-Soomaali</button>
      </div>
    </div>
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
    {_topbar('privacy')}
    <div class="card">
      <div data-lang="en">
        <h1>Aqoonle Privacy Policy</h1>
        <p class="muted">Effective date: December 20, 2026</p>

        <h2>1. Introduction</h2>
        <p>Aqoonle is an educational platform providing curriculum textbooks, past examination practice, AI-assisted learning and study tools for Somali learners aged 18 and above.</p>
        <p>Aqoonle is independently owned and operated by Hamze Mohamuud Ali (Zinson), based in Somaliland.</p>
        <p>This Privacy Policy explains how we collect, use, store, share and protect your personal information when you use Aqoonle.</p>

        <h2>2. Information we collect</h2>
        <p>We may collect the following information depending on the features you use.</p>
        <ul>
          <li><strong>Account information:</strong> Your name, email address, phone number and authentication information.</li>
          <li><strong>Learning profile:</strong> Your age, grade, curriculum, region, language and study preferences.</li>
          <li><strong>AI conversations:</strong> Questions, messages, uploaded images, AI responses and conversation history.</li>
          <li><strong>Study activity:</strong> Books accessed, examination answers, scores, practice sessions and learning progress.</li>
          <li><strong>Payment information:</strong> Payment phone numbers, payment provider, selected plan, amount, payment status and transaction information you submit.</li>
          <li><strong>Technical information:</strong> Information needed to operate and secure the service, such as IP addresses, request information and error logs.</li>
        </ul>
        <p>We ask you to avoid uploading identity documents, private photographs, passwords or other sensitive information to AI conversations.</p>

        <h2>3. How we use your information</h2>
        <p>We use information to:</p>
        <ul>
          <li>Create and secure your account.</li>
          <li>Personalize your curriculum and learning experience.</li>
          <li>Provide AI explanations and examination practice.</li>
          <li>Save your conversations and study progress.</li>
          <li>Process and verify payments.</li>
          <li>Prevent fraud, abuse and unauthorized access.</li>
          <li>Maintain and improve Aqoonle.</li>
          <li>Respond to support requests.</li>
        </ul>
        <p>We use personal information only for purposes related to providing, protecting and improving the service, subject to applicable law.</p>

        <h2>4. AI processing</h2>
        <p>When you use AI features, your questions, relevant conversation context and uploaded images may be sent to Google Gemini to generate answers.</p>
        <p>Aqoonle may use relevant textbook material to provide explanations grounded in educational content.</p>
        <p>Some answers may use Google Search to obtain additional information. Relevant search queries may be processed by Google.</p>
        <p>Google processes information according to the terms applicable to the service being used. Data handling may differ between paid and unpaid Gemini services.</p>
        <p>AI responses can contain mistakes. Check important information against official textbooks and examination guidance.</p>

        <h2>5. Improving Aqoonle</h2>
        <p>Aqoonle provides an optional setting for using eligible study interactions to improve its own service.</p>
        <p>This setting is initially enabled. You can disable it in Settings.</p>
        <p>When enabled, eligible interactions may be reviewed or analyzed to improve answer quality, educational relevance and platform performance.</p>
        <p>Disabling the setting stops future optional use for this purpose. It does not prevent processing necessary to answer your questions, maintain your account or provide requested features.</p>
        <p>This setting controls Aqoonle’s own improvement activities. Google’s processing is governed by its applicable service terms.</p>
        <p>Where required by law, we will obtain separate consent before using personal information for optional improvement activities.</p>

        <h2>6. Service providers</h2>
        <p>Aqoonle uses third-party providers to deliver its services. Depending on the feature, these may include:</p>
        <ul>
          <li><strong>Google:</strong> AI processing, search grounding and Google Sign-In.</li>
          <li><strong>Meta / WhatsApp:</strong> Phone verification and support communications.</li>
          <li><strong>Render:</strong> Backend hosting.</li>
          <li><strong>Hostinger:</strong> Database hosting.</li>
          <li><strong>Cloudflare:</strong> Storage of book files and related assets.</li>
          <li><strong>Qdrant Cloud:</strong> Search of indexed educational content.</li>
          <li><strong>Telegram:</strong> Administrative review of payment requests when this method is used.</li>
          <li><strong>Payment providers:</strong> Processing payments through the provider you select.</li>
        </ul>
        <p>We may share the information necessary for these services to perform their functions. Payment review may involve sharing your contact number and payment details with the administrative notification service.</p>
        <p>Information may be processed or stored outside Somaliland, depending on the service provider.</p>

        <h2>7. Advertising</h2>
        <p>Aqoonle may introduce advertising in the future.</p>
        <p>Our intended approach is to display advertisements relevant to the page or educational subject being viewed.</p>
        <p>We do not intend to sell personal information or provide advertisers with your private conversations, phone number, email address or examination results.</p>
        <p>If advertising introduces new data processing, we will update this policy and provide any notices and choices required by applicable law before introducing those practices.</p>

        <h2>8. Data retention</h2>
        <p>We generally retain your account information, conversations and learning records while your account remains active or until you delete the relevant information.</p>
        <p>When you delete your account, we will delete associated personal information except where limited retention is necessary for legal obligations, payment disputes, fraud prevention or security.</p>
        <p>Any information retained for these purposes will be limited to what is necessary and kept only as long as justified.</p>

        <h2>9. Your choices and rights</h2>
        <p>You may:</p>
        <ul>
          <li>Access and update available account information.</li>
          <li>Clear your chat history.</li>
          <li>Disable optional Aqoonle improvement processing.</li>
          <li>Request information about your personal data.</li>
          <li>Request correction or deletion of personal data.</li>
          <li>Delete your account.</li>
        </ul>
        <p>To exercise a right or raise a privacy concern, contact us using the details below. Additional rights may apply under the laws governing your location.</p>

        <h2>10. Account deletion</h2>
        <p>You may request account deletion through Settings or contact Aqoonle directly (see <a href="/delete-account" style="color:#E8541E;">Account Deletion</a>).</p>
        <p>Deleting your account removes your profile and associated study information, including chat history and examination records, subject to the limited retention described above.</p>
        <p>Account deletion may be permanent. You should save any information you wish to keep before deleting your account.</p>

        <h2>11. Age restriction</h2>
        <p>Aqoonle is intended exclusively for individuals aged 18 and above.</p>
        <p>Individuals under 18 must not create accounts or use the platform.</p>
        <p>We may restrict or close accounts when we have reasonable grounds to believe the age requirement has been violated. If you believe an account was restricted in error, contact us for review.</p>

        <h2>12. Security</h2>
        <p>We use reasonable technical and organizational measures to protect personal information, including access controls and secure communication where supported by our systems.</p>
        <p>No online service can guarantee complete security. Protect your account credentials and report suspicious activity promptly.</p>

        <h2>13. Policy changes</h2>
        <p>We may update this Privacy Policy as Aqoonle develops or legal requirements change.</p>
        <p>The updated policy will show its effective date. We will provide notice of significant changes where appropriate or legally required.</p>

        <h2>14. Contact</h2>
        <p>For privacy questions, requests or complaints, contact:</p>
        <ul>
          <li><strong>Owner:</strong> Hamze Mohamuud Ali (Zinson)</li>
          <li><strong>Email:</strong> <a href="mailto:aqoonlea@gmail.com" style="color:#E8541E;">aqoonlea@gmail.com</a></li>
          <li><strong>WhatsApp:</strong> +252659119779</li>
        </ul>
      </div>

      <div data-lang="so" class="hidden">
        <h1>Siyaasadda Asturnaanta Aqoonle</h1>
        <p class="muted">Taariikhda dhaqan-galka: December 20, 2026</p>

        <h2>1. Hordhac</h2>
        <p>Aqoonle waa madal waxbarasho oo bixisa buugaagta manhajka, tababarka imtixaannadii hore, sharaxaadda AI iyo qalab waxbarasho oo loogu talagalay dadka Soomaaliyeed ee da’doodu tahay 18 sano iyo wixii ka weyn.</p>
        <p>Aqoonle waxaa si gaar ah u leh una maamula Hamze Mohamuud Ali (Zinson), oo ku sugan Somaliland.</p>
        <p>Siyaasaddani waxay sharxaysaa xogta aan ururinno, sida aan u isticmaalno, u kaydinno, u wadaagno una ilaalinno.</p>

        <h2>2. Xogta aan ururinno</h2>
        <p>Waxaan ururin karnaa xogta soo socota iyadoo ku xiran adeegyada aad isticmaasho.</p>
        <ul>
          <li><strong>Xogta akoonka:</strong> Magaca, email-ka, lambarka telefoonka iyo xogta xaqiijinta gelitaanka.</li>
          <li><strong>Xogta waxbarashada:</strong> Da’da, fasalka, manhajka, gobolka, luqadda iyo doorashooyinka waxbarashada.</li>
          <li><strong>Wadahadallada AI:</strong> Su’aalaha, farriimaha, sawirrada la geliyo, jawaabaha AI iyo taariikhda wadahadallada.</li>
          <li><strong>Hawlaha waxbarashada:</strong> Buugaagta la akhriyey, jawaabaha imtixaannada, dhibcaha iyo horumarka waxbarashada.</li>
          <li><strong>Xogta lacag-bixinta:</strong> Lambarka lacagta laga soo diray, adeegga lacag-bixinta, qorshaha la doortay, lacagta iyo xaaladda lacag-bixinta.</li>
          <li><strong>Xogta farsamada:</strong> Xogta lagama maarmaanka u ah shaqaynta iyo amniga adeegga, sida IP address, xogta codsiyada iyo diiwaanka khaladaadka.</li>
        </ul>
        <p>Fadlan ha gelin AI Chat sawirro gaar ah, dukumenti aqoonsi, passwords ama xog kale oo xasaasi ah.</p>

        <h2>3. Sida xogta loo isticmaalo</h2>
        <p>Waxaan xogta u isticmaalnaa:</p>
        <ul>
          <li>Abuurista iyo sugidda akoonka.</li>
          <li>Habaynta manhajka iyo waayo-aragnimada waxbarashada.</li>
          <li>Bixinta sharaxaadda AI iyo tababarka imtixaannada.</li>
          <li>Kaydinta wadahadallada iyo horumarka waxbarashada.</li>
          <li>Xaqiijinta lacag-bixinta.</li>
          <li>Ka hortagga khiyaanada iyo isticmaalka aan la oggolayn.</li>
          <li>Hagaajinta Aqoonle.</li>
          <li>Ka jawaabidda codsiyada taageerada.</li>
        </ul>
        <p>Xogta waxaa loo isticmaalaa ujeeddooyinka la xiriira bixinta, ilaalinta iyo hagaajinta adeegga iyadoo la raacayo sharciga khuseeya.</p>

        <h2>4. Isticmaalka AI</h2>
        <p>Markaad isticmaasho AI, su’aalahaaga, qaybaha wadahadalka ee loo baahan yahay iyo sawirrada aad geliso waxaa loo diri karaa Google Gemini si jawaab loo sameeyo.</p>
        <p>Aqoonle wuxuu adeegsan karaa macluumaadka buugaagta manhajka si sharaxaadda loo saleeyo casharrada.</p>
        <p>Jawaabaha qaarkood waxay adeegsan karaan Google Search si loo helo macluumaad dheeraad ah. Raadinta la xiriirta su’aasha waxaa farsamayn kara Google.</p>
        <p>Habka Google u maamulo xogta wuxuu ku xiran yahay shuruudaha adeegga la isticmaalayo. Adeegyada Gemini ee lacagta leh iyo kuwa bilaashka ah waxay yeelan karaan habab xog maamul oo kala duwan.</p>
        <p>AI mararka qaarkood wuu qaldami karaa. Hubi macluumaadka muhiimka ah adigoo eegaya buugaagta iyo tilmaamaha rasmiga ah ee imtixaannada.</p>

        <h2>5. Hagaajinta Aqoonle</h2>
        <p>Aqoonle wuxuu leeyahay dejin ikhtiyaari ah oo xogta hawlaha waxbarashada ee ku habboon loo isticmaalo hagaajinta adeegga Aqoonle.</p>
        <p>Dejintani marka hore way shidan tahay. Waxaad ka damin kartaa Settings.</p>
        <p>Markay shidan tahay, xogta ku habboon waxaa dib loo eegi karaa ama loo falanqayn karaa hagaajinta tayada jawaabaha iyo adeegga waxbarashada.</p>
        <p>Markaad damiso, isticmaalka ikhtiyaariga ah ee mustaqbalka ee ujeeddadan wuu joogsadaa. Xogta lagama maarmaanka u ah bixinta adeegga aad codsatay weli waa la farsamayn karaa.</p>
        <p>Dejintani waxay khusaysaa hagaajinta Aqoonle. Habka Google u maamulo xogta waxaa go’aamiya shuruudaha adeeggiisa.</p>
        <p>Marka sharcigu dalbado, waxaan heli doonnaa oggolaansho gaar ah ka hor isticmaalka xogta ee hagaajinta ikhtiyaariga ah.</p>

        <h2>6. Adeegyada dhinacyada kale</h2>
        <p>Aqoonle wuxuu adeegsan karaa adeegyada soo socda:</p>
        <ul>
          <li><strong>Google:</strong> AI, raadinta iyo Google Sign-In.</li>
          <li><strong>Meta / WhatsApp:</strong> Xaqiijinta telefoonka iyo taageerada.</li>
          <li><strong>Render:</strong> Martigelinta backend-ka.</li>
          <li><strong>Hostinger:</strong> Kaydinta database-ka.</li>
          <li><strong>Cloudflare:</strong> Kaydinta buugaagta iyo faylasha la xiriira.</li>
          <li><strong>Qdrant Cloud:</strong> Raadinta macluumaadka waxbarashada ee la diiwaangeliyey.</li>
          <li><strong>Telegram:</strong> Ogeysiisyada maamulka iyo dib u eegista lacag-bixinta.</li>
          <li><strong>Adeegyada lacag-bixinta:</strong> Farsamaynta lacagta iyadoo la adeegsanayo adeegga aad dooratay.</li>
        </ul>
        <p>Waxaan la wadaagi karnaa adeeg-bixiyeyaashan xogta lagama maarmaanka u ah shaqadooda. Dib u eegista lacag-bixintu waxay ku jiri kartaa gudbinta lambarkaaga iyo faahfaahinta lacag-bixinta adeegga ogeysiisyada maamulka.</p>
        <p>Xogta waxaa lagu farsamayn karaa ama lagu kaydin karaa meelo ka baxsan Somaliland.</p>

        <h2>7. Xayeysiiska</h2>
        <p>Aqoonle wuxuu mustaqbalka soo bandhigi karaa xayeysiis.</p>
        <p>Waxaan qorshaynaynaa xayeysiis ku salaysan bogga ama maaddada aad akhrinayso.</p>
        <p>Ma qorshaynayno iibinta xogtaada shakhsiga ah ama u gudbinta xayeysiiyeyaasha wadahadalladaada gaarka ah, telefoonkaaga, email-kaaga ama natiijooyinka imtixaannada.</p>
        <p>Haddii xayeysiisku keeno hab cusub oo xogta loo isticmaalo, waxaan cusboonaysiin doonnaa siyaasaddan, waxaanan bixin doonnaa ogeysiisyada iyo doorashooyinka sharcigu dalbado.</p>

        <h2>8. Muddada kaydinta</h2>
        <p>Xogta akoonka, wadahadallada iyo diiwaanka waxbarashada guud ahaan waa la haynayaa inta akoonkaagu shaqaynayo ama ilaa aad xogta tirtirto.</p>
        <p>Marka akoonka la tirtiro, xogta shakhsiga ah ee la xiriirta waa la tirtirayaa. Xog kooban ayaa la hayn karaa haddii ay lagama maarmaan u tahay waajibaad sharci, muran lacag-bixineed, ka hortagga khiyaanada ama amniga.</p>
        <p>Xogtaas waxaa la haynayaa inta baahidaasi jirto oo keliya.</p>

        <h2>9. Xuquuqdaada</h2>
        <p>Waxaad awood u leedahay inaad:</p>
        <ul>
          <li>Eegto oo saxdo xogta akoonka ee la heli karo.</li>
          <li>Tirtirto taariikhda chat-ka.</li>
          <li>Damiso isticmaalka ikhtiyaariga ah ee xogta hagaajinta Aqoonle.</li>
          <li>Codsato macluumaad ku saabsan xogtaada.</li>
          <li>Codsato sixid ama tirtirid xogtaada.</li>
          <li>Tirtirto akoonkaaga.</li>
        </ul>
        <p>Waxaad sidoo kale nagala soo xiriiri kartaa wixii su’aal ama cabasho asturnaan ah.</p>

        <h2>10. Tirtiridda akoonka</h2>
        <p>Waxaad akoonka ka tirtiri kartaa Settings ama waxaad codsi u diri kartaa Aqoonle (eeg <a href="/delete-account" style="color:#E8541E;">Tirtiridda Akoonka</a>).</p>
        <p>Tirtiridda akoonku waxay meesha ka saartaa xogta profile-ka iyo xogta waxbarashada ee la xiriirta, oo ay ku jiraan chat history iyo diiwaanka imtixaannada, iyadoo la raacayo xaaladaha kaydinta kooban ee kor ku xusan.</p>
        <p>Tirtiriddu waxay noqon kartaa mid joogto ah. Kaydi wixii aad rabto inaad haysato ka hor intaadan tirtirin akoonka.</p>

        <h2>11. Xadka da’da</h2>
        <p>Aqoonle waxaa loogu talagalay dadka 18 sano iyo wixii ka weyn.</p>
        <p>Qofka ka yar 18 sano ma samaysan karo akoon mana isticmaali karo adeegga.</p>
        <p>Waxaan xannibi karnaa ama xiri karnaa akoonnada marka ay jirto sabab macquul ah oo muujinaysa in xadka da’da la jebiyey. Haddii xannibaaddu khalad tahay, nala soo xiriir si dib loogu eego.</p>

        <h2>12. Amniga</h2>
        <p>Waxaan adeegsannaa habab farsamo iyo maamul oo macquul ah si aan u ilaalinno xogtaada, oo ay ku jiraan xakamaynta gelitaanka iyo xiriir sugan halka nidaamku taageerayo.</p>
        <p>Adeeg online ah ma dammaanad qaadi karo amni boqolkiiba boqol ah. Ilaali xogta gelitaankaaga, noona soo sheeg dhaqdhaqaaq kasta oo shaki leh.</p>

        <h2>13. Isbeddellada siyaasadda</h2>
        <p>Siyaasaddan waa la cusboonaysiin karaa marka adeegga ama shuruudaha sharci isbeddelaan.</p>
        <p>Nooca cusub wuxuu muujin doonaa taariikhda dhaqan-galka. Isbeddellada waaweyn waxaa laga bixin doonaa ogeysiis marka ay habboon tahay ama sharcigu dalbado.</p>

        <h2>14. Xiriirka</h2>
        <p>Su’aalaha iyo codsiyada asturnaanta waxaad kala xiriiri kartaa:</p>
        <ul>
          <li><strong>Milkiilaha:</strong> Hamze Mohamuud Ali (Zinson)</li>
          <li><strong>Email:</strong> <a href="mailto:aqoonlea@gmail.com" style="color:#E8541E;">aqoonlea@gmail.com</a></li>
          <li><strong>WhatsApp:</strong> +252659119779</li>
        </ul>
      </div>
    </div>
  </div>
  {_LANG_SCRIPT}
</body>
</html>"""
    return HTMLResponse(content=html)


@router.get("/terms", response_class=HTMLResponse)
async def terms_of_use() -> HTMLResponse:
    html = f"""<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>Aqoonle — Terms of Use</title>
  {_BASE_STYLE}
</head>
<body>
  <div class="wrap">
    {_topbar('terms')}
    <div class="card">
      <div data-lang="en">
        <h1>Aqoonle Terms of Use</h1>
        <p class="muted">Effective date: December 20, 2026</p>

        <h2>1. Acceptance of terms</h2>
        <p>By creating an account or using Aqoonle, you agree to these Terms of Use and acknowledge the Privacy Policy.</p>
        <p>If you do not agree, you must not use the service.</p>
        <p>Aqoonle is owned and operated by Hamze Mohamuud Ali (Zinson).</p>

        <h2>2. Eligibility</h2>
        <p>You must be at least 18 years old to create an account or use Aqoonle.</p>
        <p>You must provide accurate information when registering, including your age.</p>
        <p>Providing a false age or attempting to bypass eligibility controls violates these Terms. We may restrict or terminate accounts that violate this requirement.</p>

        <h2>3. Educational purpose</h2>
        <p>Aqoonle provides educational tools including curriculum textbooks, study materials, AI explanations, past examination practice and generated practice examinations.</p>
        <p>The service is intended for learning, revision and independent practice.</p>
        <p>Aqoonle does not guarantee examination results, academic success or acceptance by any educational institution.</p>

        <h2>4. Account responsibilities</h2>
        <p>You are responsible for maintaining the confidentiality of your account credentials and for activity conducted through your account.</p>
        <p>You must not impersonate another person, use another person’s account without permission or share access in a way that compromises account security.</p>
        <p>Report unauthorized access to Aqoonle promptly.</p>

        <h2>5. Academic honesty and cheating</h2>
        <p>Aqoonle supports learning and academic honesty. You must not use Aqoonle to:</p>
        <ul>
          <li>Cheat in an active examination, test or assessment where outside assistance is prohibited.</li>
          <li>Submit AI-generated answers as your own independent work when your institution requires original work or prohibits AI assistance.</li>
          <li>Obtain or distribute stolen, confidential or unauthorized examination materials.</li>
          <li>Impersonate another student or assist someone in bypassing examination rules.</li>
          <li>Manipulate scores, results or records to misrepresent academic performance.</li>
        </ul>
        <p>You may use Aqoonle for practice questions, explanations and revision when permitted by the rules of your institution. You are responsible for following the academic policies that apply to your studies.</p>

        <h2>6. Prohibited conduct</h2>
        <p>Aqoonle must be used responsibly and lawfully. You must not use the service to:</p>
        <ul>
          <li>Commit, plan or facilitate illegal activities.</li>
          <li>Harass, threaten, bully, exploit or discriminate against others.</li>
          <li>Generate or distribute sexually exploitative, abusive or otherwise unlawful material.</li>
          <li>Promote violence or use the service to harm others.</li>
          <li>Conduct scams, fraud, identity theft or deceptive activities.</li>
          <li>Attempt unauthorized access to accounts, systems or databases.</li>
          <li>Interfere with the service, evade restrictions or misuse its resources.</li>
          <li>Upload content you have no right to use or share.</li>
        </ul>
        <p>These restrictions apply to messages, images, uploaded content and other interactions with Aqoonle.</p>

        <h2>7. AI-generated content</h2>
        <p>AI responses are generated automatically and may be incomplete, inaccurate or unsuitable for a particular question.</p>
        <p>Verify important answers using official textbooks, qualified teachers or official examination guidance.</p>
        <p>Aqoonle may restrict requests that violate safety rules or these Terms. You remain responsible for how you use AI-generated content.</p>

        <h2>8. Books and educational materials</h2>
        <p>Aqoonle provides access to educational materials for reading and study.</p>
        <p>Educational materials may belong to their respective rights holders. Access through Aqoonle does not transfer ownership of those materials to you.</p>
        <p>You must respect applicable copyright and licensing conditions. You must not redistribute, sell, publicly republish or commercially exploit protected materials without the necessary permission.</p>

        <h2>9. Paid plans and payments</h2>
        <p>Some features may require payment. The price, duration, included features and applicable limits of a plan will be presented before purchase.</p>
        <p>Paid plans do not renew automatically under the current payment model. You must make a new payment to renew access after the plan expires.</p>
        <p>Payment requests may be reviewed and verified before access is activated. Provide accurate payment information and keep your transaction confirmation.</p>

        <h2>10. Refunds</h2>
        <p>Payments are generally non-refundable once the purchased service has been correctly activated.</p>
        <p>If you believe you were charged twice, paid without receiving access or experienced a verified payment error, contact Aqoonle for review.</p>
        <p>We will assess the issue and provide an appropriate remedy where required. Nothing in these Terms limits refund rights that cannot legally be excluded or applicable rights under the payment platform’s rules.</p>

        <h2>11. Advertising</h2>
        <p>Aqoonle may introduce advertisements in the future, including advertisements related to the educational content being viewed.</p>
        <p>Advertising practices involving personal information will be described in the Privacy Policy.</p>

        <h2>12. Service restrictions and termination</h2>
        <p>We may restrict or terminate an account when there is a reasonable basis to believe it has violated these Terms, engaged in fraud or threatened the security of the service.</p>
        <p>The action may depend on the seriousness and frequency of the violation. If you believe a restriction was made in error, you may contact us to request a review.</p>
        <p>You may stop using Aqoonle or delete your account at any time.</p>

        <h2>13. Availability and liability</h2>
        <p>We aim to provide a reliable educational service. Maintenance, network problems and third-party outages may temporarily interrupt access.</p>
        <p>To the extent permitted by applicable law, Aqoonle does not guarantee uninterrupted service or the accuracy of every AI response.</p>
        <p>These Terms do not exclude liability or consumer rights that applicable law requires us to retain.</p>

        <h2>14. Privacy</h2>
        <p>Our <a href="/privacy" style="color:#E8541E;">Privacy Policy</a> explains how we handle personal information, including account data, study history, AI interactions and payment information. Read it before using the service.</p>

        <h2>15. Governing law</h2>
        <p>These Terms are governed by the applicable laws of Somaliland, subject to any mandatory laws that apply to you or the service.</p>
        <p>If a dispute arises, you may first contact Aqoonle to seek a resolution. Nothing in this section removes your right to use legal remedies available under applicable law.</p>

        <h2>16. Changes to these Terms</h2>
        <p>We may update these Terms as the platform develops. We will publish the updated version with its effective date and provide notice of significant changes where appropriate or required by law.</p>
        <p>If a change requires your agreement, we will request it before applying the change to your use of the service.</p>

        <h2>17. Contact</h2>
        <p>For questions, payment issues, account restrictions or other concerns, contact:</p>
        <ul>
          <li><strong>Owner:</strong> Hamze Mohamuud Ali (Zinson)</li>
          <li><strong>Email:</strong> <a href="mailto:aqoonlea@gmail.com" style="color:#E8541E;">aqoonlea@gmail.com</a></li>
          <li><strong>WhatsApp:</strong> +252659119779</li>
        </ul>
      </div>

      <div data-lang="so" class="hidden">
        <h1>Shuruudaha Isticmaalka Aqoonle</h1>
        <p class="muted">Taariikhda dhaqan-galka: December 20, 2026</p>

        <h2>1. Oggolaanshaha shuruudaha</h2>
        <p>Markaad samaysato akoon ama isticmaasho Aqoonle, waxaad oggolaanaysaa Shuruudahan Isticmaalka, waxaadna xaqiijinaysaa inaad akhriday ama heshay Siyaasadda Asturnaanta.</p>
        <p>Haddii aadan oggolayn shuruudahan, waa inaadan isticmaalin adeegga.</p>
        <p>Aqoonle waxaa leh una maamula Hamze Mohamuud Ali (Zinson).</p>

        <h2>2. Da’da la oggol yahay</h2>
        <p>Waa inaad tahay qof 18 sano ama ka weyn si aad u samaysato akoon ama u isticmaasho Aqoonle.</p>
        <p>Waa inaad bixisaa xog sax ah markaad isdiiwaangelinayso, oo ay ku jirto da’daadu.</p>
        <p>Sheegashada da’ been ah ama isku dayga ka gudbidda xannibaadaha da’du waxay jebinayaan shuruudahan. Waxaan xannibi karnaa ama xiri karnaa akoonnada jebiya xeerkan.</p>

        <h2>3. Ujeeddada waxbarashada</h2>
        <p>Aqoonle wuxuu bixiyaa buugaagta manhajka, agab waxbarasho, sharaxaad AI, tababarka imtixaannadii hore iyo imtixaanno tababar oo la soo saaro.</p>
        <p>Adeegga waxaa loogu talagalay barashada, dib u akhrinta casharrada iyo tababarka qofka.</p>
        <p>Aqoonle ma dammaanad qaado natiijo imtixaan, guul waxbarasho ama aqbalaad dugsi ama jaamacad.</p>

        <h2>4. Mas’uuliyadda akoonka</h2>
        <p>Waxaad mas’uul ka tahay ilaalinta xogta gelitaanka akoonkaaga iyo hawlaha lagu qabto akoonkaaga.</p>
        <p>Ma oggola inaad qof kale iska dhigto, isticmaasho akoon qof kale adigoon fasax haysan ama la wadaagto gelitaanka si dhaawacaysa amniga akoonka. Noo soo sheeg haddii aad aragto gelitaan aanad oggolaan.</p>

        <h2>5. Daacadnimada waxbarashada iyo qishka</h2>
        <p>Aqoonle wuxuu taageeraa waxbarashada iyo daacadnimada aqooneed. Waxaa si cad loo mamnuucay inaad Aqoonle u isticmaasho:</p>
        <ul>
          <li>Qishka imtixaan ama qiimayn socota marka caawimo dibadeed aan la oggolayn.</li>
          <li>Gudbinta jawaabo AI sameeyey adigoo u sheeganaya shaqo aad adigu madax-bannaan u qabatay, marka dugsiga ama jaamacaddu mamnuucdo isticmaalka AI ama dalbato shaqo asal ah.</li>
          <li>Helidda ama faafinta imtixaanno la xaday, sir ah ama aan fasax loo haysan.</li>
          <li>Iska dhigista arday kale ama ka caawinta qof inuu jebiyo xeerarka imtixaanka.</li>
          <li>Beddelidda dhibcaha ama diiwaanka si loo muujiyo natiijo been ah.</li>
        </ul>
        <p>Waxaad Aqoonle u isticmaali kartaa su’aalaha tababarka, sharaxaadda casharrada iyo diyaarinta imtixaannada marka xeerarka goobtaada waxbarasho oggol yihiin. Adiga ayaa mas’uul ka ah raacista xeerarka waxbarashadaada.</p>

        <h2>6. Ficillada mamnuuca ah</h2>
        <p>Aqoonle waa in loo isticmaalo si masuuliyad iyo sharci waafaqsan. Waxaa mamnuuc ah inaad adeegga u isticmaasho:</p>
        <ul>
          <li>Fulinta, qorshaynta ama fududaynta falal sharci darro ah.</li>
          <li>Dhibaataynta, hanjabaadda, cagajuglaynta, ku takri falka ama takooridda dadka.</li>
          <li>Samaynta ama faafinta waxyaabo galmo ahaan dadka uga faa’iidaysanaya, waxyaabo xadgudub ah ama sharci darro ah.</li>
          <li>Dhiirrigelinta rabshadaha ama waxyeellaynta dadka.</li>
          <li>Khiyaano, lacag dhac, xatooyo aqoonsi ama marin habaabin.</li>
          <li>Gelitaanka akoonno, nidaamyo ama database aanad fasax u haysan.</li>
          <li>Carqaladaynta adeegga, ka gudbidda xannibaadaha ama ku takri falka kheyraadkiisa.</li>
          <li>Gelinta xog ama sawirro aanad xaq u lahayn inaad isticmaasho ama wadaagto.</li>
        </ul>
        <p>Mamnuuciddani waxay khusaysaa farriimaha, sawirrada iyo dhammaan hababka aad ula falgasho Aqoonle.</p>

        <h2>7. Jawaabaha AI</h2>
        <p>Jawaabaha AI si otomaatig ah ayaa loo sameeyaa. Waxay noqon karaan kuwo aan dhammaystirnayn, khaldan ama aan ku habboonayn su’aal gaar ah.</p>
        <p>Hubi jawaabaha muhiimka ah adigoo adeegsanaya buugaagta rasmiga ah, macallimiin aqoon leh ama tilmaamaha imtixaannada.</p>
        <p>Aqoonle wuxuu xaddidi karaa codsiyada jebiya xeerarka badbaadada ama shuruudahan. Waxaad mas’uul ka tahay sida aad u isticmaasho jawaabaha AI.</p>

        <h2>8. Buugaagta iyo agabka waxbarashada</h2>
        <p>Aqoonle wuxuu kuu oggolaanayaa akhriska iyo isticmaalka agabka waxbarashada. Agabka qaarkood waxaa laga yaabaa inay leeyihiin dad ama hay’ado xuquuq u leh. Helitaanka agabka Aqoonle kuma siinayo lahaanshaha agabkaas.</p>
        <p>Waa inaad ilaalisaa xuquuqda daabacaadda iyo shuruudaha ruqsadaha. Ma qaybin kartid, ma iibin kartid, mana daabici kartid agab xuquuqdiisu dhowran tahay adigoon helin oggolaanshaha loo baahan yahay.</p>

        <h2>9. Qorshayaasha lacagta leh</h2>
        <p>Adeegyada qaarkood waxay u baahan karaan lacag. Qiimaha, muddada, adeegyada ku jira iyo xadka qorshaha waxaa lagu soo bandhigi doonaa ka hor iibsashada.</p>
        <p>Qorshayaasha hadda jira iskood uma cusboonaadaan. Marka muddadu dhammaato waa inaad mar kale bixisaa lacag si aad u cusboonaysiiso.</p>
        <p>Codsiyada lacag-bixinta waa la hubin karaa ka hor furitaanka adeegga. Bixi xog sax ah, kaydina caddeynta lacag-bixinta.</p>

        <h2>10. Lacag celinta</h2>
        <p>Guud ahaan lacagta lama celiyo marka adeegga la iibsaday si sax ah loo furay.</p>
        <p>Haddii lacag laba jeer lagaa qaaday, aad bixisay lacag oo adeeggu kuu furmi waayey ama uu jiro khalad lacag-bixineed oo la xaqiijiyey, nala soo xiriir si arrinta loo baaro.</p>
        <p>Waxaan qiimayn doonnaa xaaladda, waxaana bixin doonnaa xal ku habboon marka loo baahdo. Shuruudahani ma meesha ka saarayaan xuquuqda lacag celinta ee sharcigu waajibinayo ama xuquuqda ka dhalata xeerarka adeegga lacag-bixinta.</p>

        <h2>11. Xayeysiiska</h2>
        <p>Aqoonle wuxuu mustaqbalka soo bandhigi karaa xayeysiis, oo ay ku jiraan xayeysiisyo la xiriira maaddada ama bogga waxbarasho ee aad joogto.</p>
        <p>Hab kasta oo xayeysiis loogu isticmaalo xog shakhsiyadeed waxaa lagu sharxi doonaa Siyaasadda Asturnaanta.</p>

        <h2>12. Xannibaadda iyo xiritaanka akoonka</h2>
        <p>Waxaan xannibi karnaa ama xiri karnaa akoon marka ay jirto sabab macquul ah oo muujinaysa jebinta shuruudahan, khiyaano ama khatar ku wajahan amniga adeegga.</p>
        <p>Tallaabada la qaadayo waxay ku xirnaan kartaa culayska iyo soo noqnoqoshada jebinta. Haddii aad u malaynayso in akoonkaaga si khalad ah loo xannibay, waxaad codsan kartaa dib u eegis.</p>
        <p>Waxaad joojin kartaa isticmaalka Aqoonle ama tirtiri kartaa akoonkaaga wakhti kasta.</p>

        <h2>13. Helitaanka adeegga iyo mas’uuliyadda</h2>
        <p>Waxaan ku dadaalaynaa in Aqoonle noqdo adeeg waxbarasho oo la isku halayn karo. Dayactir, dhibaato internet ama cilad adeeg-bixiye ayaa si ku meel gaar ah u joojin kara adeegga.</p>
        <p>Inta sharcigu oggol yahay, Aqoonle ma dammaanad qaadayo in adeeggu mar walba shaqaynayo ama jawaab kasta oo AI sax tahay. Qodobkani ma meesha ka saarayo xuquuqda macaamilka ama mas’uuliyadda uu sharcigu waajibinayo.</p>

        <h2>14. Asturnaanta</h2>
        <p><a href="/privacy" style="color:#E8541E;">Siyaasadda Asturnaantu</a> waxay sharxaysaa sida aan u maamulno xogta akoonka, taariikhda waxbarashada, wadahadallada AI iyo xogta lacag-bixinta. Fadlan akhri siyaasaddaas ka hor isticmaalka adeegga.</p>

        <h2>15. Sharciga khuseeya</h2>
        <p>Shuruudahan waxaa lagu maamulayaa shuruucda khuseeya ee Somaliland, iyadoo la ilaalinayo sharciyada kale ee khasabka ah ee ku khuseeya adiga ama adeegga.</p>
        <p>Haddii muran dhaco, waxaad marka hore la xiriiri kartaa Aqoonle si xal loo raadiyo. Qodobkani kaa qaadi maayo xaqa aad u leedahay xal sharci oo kuu bannaan.</p>

        <h2>16. Isbeddellada shuruudaha</h2>
        <p>Shuruudahan waa la cusboonaysiin karaa marka Aqoonle horumaro. Nooca cusub waxaa lagu daabici doonaa taariikhda dhaqan-galkiisa. Isbeddellada waaweyn waxaa laga bixin doonaa ogeysiis marka ay habboon tahay ama sharcigu dalbado.</p>
        <p>Haddii isbeddelku u baahan yahay oggolaanshahaaga, waan ku weydiin doonnaa ka hor inta aan lagu dabaqin isticmaalkaaga.</p>

        <h2>17. Xiriirka</h2>
        <p>Su’aalaha, arrimaha lacag-bixinta, xannibaadda akoonka ama cabashooyinka waxaad kala xiriiri kartaa:</p>
        <ul>
          <li><strong>Milkiilaha:</strong> Hamze Mohamuud Ali (Zinson)</li>
          <li><strong>Email:</strong> <a href="mailto:aqoonlea@gmail.com" style="color:#E8541E;">aqoonlea@gmail.com</a></li>
          <li><strong>WhatsApp:</strong> +252659119779</li>
        </ul>
      </div>
    </div>
  </div>
  {_LANG_SCRIPT}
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
    {_topbar('delete')}
    <div class="card">
      <div data-lang="en">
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
        <a class="cta" href="https://wa.me/252659119779?text=Fadlan%20tirtir%20akoonkayga%20Aqoonle">
          Request Deletion via WhatsApp (+252659119779)
        </a>

        <h2>What Data Is Permanently Deleted</h2>
        <ul>
          <li>Your user profile (name, email, phone number, grade, and curriculum preferences).</li>
          <li>All saved AI chat threads, messages, and uploaded study images.</li>
          <li>All past exam attempts, AI exam sessions, and subscription records.</li>
        </ul>
      </div>

      <div data-lang="so" class="hidden">
        <h1>Tirtir Akoonkaaga Aqoonle</h1>
        <p class="muted">Tilmaamaha tirtiridda joogtada ah ee akoonka iyo xogta Aqoonle.</p>

        <h2>Habka 1aad: Isla App-ka Gudihiisa (Degdeg)</h2>
        <ul>
          <li>Fur app-ka <strong>Aqoonle</strong> oo gal akoonkaaga.</li>
          <li>Tag bogga <strong>Profile / Settings</strong>.</li>
          <li>Taabo <strong>History &amp; Data</strong> → <strong>Delete Account</strong> kadibna xaqiiji.</li>
        </ul>

        <h2>Habka 2aad: Codso Tirtirid App-ka La’aantiis</h2>
        <p>
          Haddii aad app-ka tirtirtay ama aadan geli karin, fariin noogu soo dir lambarkaaga ama email-kaaga diiwaangashan, waxaanan si joogto ah u tirtiri doonaa akoonkaaga 24 saacadood gudahood.
        </p>
        <a class="cta" href="https://wa.me/252659119779?text=Fadlan%20tirtir%20akoonkayga%20Aqoonle">
          Codso Tirtiridda WhatsApp (+252659119779)
        </a>

        <h2>Xogta Si Joogto ah Loo Tirtirayo</h2>
        <ul>
          <li>Profile-kaaga (magaca, email-ka, lambarka telefoonka, fasalka iyo manhajka).</li>
          <li>Dhammaan wadahadallada AI ee kaydsan, farriimaha iyo sawirrada la diray.</li>
          <li>Diiwaanka imtixaannada, imtixaannada AI iyo xogta qorshaha.</li>
        </ul>
      </div>
    </div>
  </div>
  {_LANG_SCRIPT}
</body>
</html>"""
    return HTMLResponse(content=html)
