import 'package:flutter/cupertino.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/ios_grouped_card.dart';

class LegalSection {
  final String heading;
  final List<String> paragraphs;

  const LegalSection({required this.heading, required this.paragraphs});
}

class BilingualLegalDocumentView extends StatefulWidget {
  final String enTitle;
  final String soTitle;
  final String enEffectiveDate;
  final String soEffectiveDate;
  final List<LegalSection> enSections;
  final List<LegalSection> soSections;

  const BilingualLegalDocumentView({
    super.key,
    required this.enTitle,
    required this.soTitle,
    required this.enEffectiveDate,
    required this.soEffectiveDate,
    required this.enSections,
    required this.soSections,
  });

  @override
  State<BilingualLegalDocumentView> createState() =>
      _BilingualLegalDocumentViewState();
}

class _BilingualLegalDocumentViewState
    extends State<BilingualLegalDocumentView> {
  String _lang = 'en';

  @override
  Widget build(BuildContext context) {
    final isSo = _lang == 'so';
    final title = isSo ? widget.soTitle : widget.enTitle;
    final effective = isSo ? widget.soEffectiveDate : widget.enEffectiveDate;
    final sections = isSo ? widget.soSections : widget.enSections;
    final accent = AppColors.primary(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.s16),
          child: CupertinoSlidingSegmentedControl<String>(
            groupValue: _lang,
            children: const {
              'en': Padding(
                padding: EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                child: Text(
                  'English',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                ),
              ),
              'so': Padding(
                padding: EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                child: Text(
                  'Af-Soomaali',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                ),
              ),
            },
            onValueChanged: (val) {
              if (val != null) setState(() => _lang = val);
            },
          ),
        ),
        IosCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTypography.title2(context)),
              const SizedBox(height: AppSpacing.s4),
              Text(effective, style: AppTypography.footnote(context)),
              const SizedBox(height: AppSpacing.s16),
              for (final sec in sections) ...[
                Text(
                  sec.heading,
                  style:
                      AppTypography.headline(context).copyWith(color: accent),
                ),
                const SizedBox(height: AppSpacing.s4),
                for (final p in sec.paragraphs) ...[
                  Text(p, style: AppTypography.subhead(context)),
                  const SizedBox(height: AppSpacing.s8),
                ],
                const SizedBox(height: AppSpacing.s8),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

const List<LegalSection> privacyPolicyEn = [
  LegalSection(
    heading: '1. Introduction',
    paragraphs: [
      'Aqoonle is an educational platform providing curriculum textbooks, past examination practice, AI-assisted learning and study tools for Somali learners aged 18 and above.',
      'Aqoonle is independently owned and operated by Hamze Mohamuud Ali (Zinson), based in Somaliland.',
      'This Privacy Policy explains how we collect, use, store, share and protect your personal information when you use Aqoonle.',
    ],
  ),
  LegalSection(
    heading: '2. Information we collect',
    paragraphs: [
      '• Account information: Your name, email address, phone number and authentication information.',
      '• Learning profile: Your age, grade, curriculum, region, language and study preferences.',
      '• AI conversations: Questions, messages, uploaded images, AI responses and conversation history.',
      '• Study activity: Books accessed, examination answers, scores, practice sessions and learning progress.',
      '• Payment information: Payment phone numbers, payment provider, selected plan, amount, payment status and transaction information you submit.',
      '• Technical information: IP addresses, request information and error logs.',
      'We ask you to avoid uploading identity documents, private photographs, passwords or other sensitive information to AI conversations.',
    ],
  ),
  LegalSection(
    heading: '3. How we use your information',
    paragraphs: [
      'We use information to create and secure your account, personalize your curriculum and learning experience, provide AI explanations and examination practice, save your conversations and study progress, process and verify payments, prevent fraud and abuse, maintain and improve Aqoonle, and respond to support requests.',
      'We use personal information only for purposes related to providing, protecting and improving the service, subject to applicable law.',
    ],
  ),
  LegalSection(
    heading: '4. AI processing',
    paragraphs: [
      'When you use AI features, your questions, relevant conversation context and uploaded images may be sent to Google Gemini to generate answers.',
      'Aqoonle may use relevant textbook material to provide explanations grounded in educational content. Some answers may use Google Search to obtain additional information.',
      'Google processes information according to the terms applicable to the service being used. Data handling may differ between paid and unpaid Gemini services.',
      'AI responses can contain mistakes. Check important information against official textbooks and examination guidance.',
    ],
  ),
  LegalSection(
    heading: '5. Improving Aqoonle',
    paragraphs: [
      'Aqoonle provides an optional setting for using eligible study interactions to improve its own service. This setting is initially enabled. You can disable it in Settings.',
      'Disabling the setting stops future optional use for this purpose. It does not prevent processing necessary to answer your questions, maintain your account or provide requested features.',
      'This setting controls Aqoonle’s own improvement activities. Google’s processing is governed by its applicable service terms.',
    ],
  ),
  LegalSection(
    heading: '6. Service providers',
    paragraphs: [
      'Aqoonle uses third-party providers to deliver its services: Google (AI processing, search grounding, Google Sign-In), Meta / WhatsApp (phone verification & support), Render (backend hosting), Hostinger (database hosting), Cloudflare (book files & assets), Qdrant Cloud (indexed educational search), Telegram (administrative payment review), and selected payment providers.',
      'Information may be processed or stored outside Somaliland, depending on the service provider.',
    ],
  ),
  LegalSection(
    heading: '7. Advertising',
    paragraphs: [
      'Aqoonle may introduce advertising in the future. Our intended approach is to display advertisements relevant to the page or educational subject being viewed.',
      'We do not intend to sell personal information or provide advertisers with your private conversations, phone number, email address or examination results.',
    ],
  ),
  LegalSection(
    heading: '8. Data retention',
    paragraphs: [
      'We generally retain your account information, conversations and learning records while your account remains active or until you delete the relevant information.',
      'When you delete your account, we will delete associated personal information except where limited retention is necessary for legal obligations, payment disputes, fraud prevention or security.',
    ],
  ),
  LegalSection(
    heading: '9. Your choices and rights',
    paragraphs: [
      'You may access and update available account information, clear your chat history, disable optional Aqoonle improvement processing, request information about or correction/deletion of personal data, and delete your account.',
    ],
  ),
  LegalSection(
    heading: '10. Account deletion',
    paragraphs: [
      'You may request account deletion through Settings → History & Data or contact Aqoonle directly. Deleting your account removes your profile, chat history and examination records, subject to the limited retention described above.',
      'Account deletion may be permanent. Save any information you wish to keep before deleting your account.',
    ],
  ),
  LegalSection(
    heading: '11. Age restriction',
    paragraphs: [
      'Aqoonle is intended exclusively for individuals aged 18 and above. Individuals under 18 must not create accounts or use the platform.',
      'We may restrict or close accounts when we have reasonable grounds to believe the age requirement has been violated.',
    ],
  ),
  LegalSection(
    heading: '12. Security',
    paragraphs: [
      'We use reasonable technical and organizational measures to protect personal information, including access controls and secure communication. No online service can guarantee complete security.',
    ],
  ),
  LegalSection(
    heading: '13. Policy changes',
    paragraphs: [
      'We may update this Privacy Policy as Aqoonle develops or legal requirements change. The updated policy will show its effective date.',
    ],
  ),
  LegalSection(
    heading: '14. Contact',
    paragraphs: [
      'Owner: Hamze Mohamuud Ali (Zinson)\nEmail: aqoonlea@gmail.com\nWhatsApp: +252659119779',
    ],
  ),
];

const List<LegalSection> privacyPolicySo = [
  LegalSection(
    heading: '1. Hordhac',
    paragraphs: [
      'Aqoonle waa madal waxbarasho oo bixisa buugaagta manhajka, tababarka imtixaannadii hore, sharaxaadda AI iyo qalab waxbarasho oo loogu talagalay dadka Soomaaliyeed ee da’doodu tahay 18 sano iyo wixii ka weyn.',
      'Aqoonle waxaa si gaar ah u leh una maamula Hamze Mohamuud Ali (Zinson), oo ku sugan Somaliland.',
      'Siyaasaddani waxay sharxaysaa xogta aan ururinno, sida aan u isticmaalno, u kaydinno, u wadaagno una ilaalinno.',
    ],
  ),
  LegalSection(
    heading: '2. Xogta aan ururinno',
    paragraphs: [
      '• Xogta akoonka: Magaca, email-ka, lambarka telefoonka iyo xogta xaqiijinta gelitaanka.',
      '• Xogta waxbarashada: Da’da, fasalka, manhajka, gobolka, luqadda iyo doorashooyinka waxbarashada.',
      '• Wadahadallada AI: Su’aalaha, farriimaha, sawirrada la geliyo, jawaabaha AI iyo taariikhda wadahadallada.',
      '• Hawlaha waxbarashada: Buugaagta la akhriyey, jawaabaha imtixaannada, dhibcaha iyo horumarka waxbarashada.',
      '• Xogta lacag-bixinta: Lambarka lacagta laga soo diray, adeegga lacag-bixinta, qorshaha la doortay, lacagta iyo xaaladda lacag-bixinta.',
      '• Xogta farsamada: IP address, xogta codsiyada iyo diiwaanka khaladaadka.',
      'Fadlan ha gelin AI Chat sawirro gaar ah, dukumenti aqoonsi, passwords ama xog kale oo xasaasi ah.',
    ],
  ),
  LegalSection(
    heading: '3. Sida xogta loo isticmaalo',
    paragraphs: [
      'Waxaan xogta u isticmaalnaa abuurista iyo sugidda akoonka, habaynta manhajka, bixinta sharaxaadda AI iyo tababarka imtixaannada, kaydinta wadahadallada, xaqiijinta lacag-bixinta, ka hortagga khiyaanada, hagaajinta Aqoonle, iyo ka jawaabidda codsiyada taageerada.',
    ],
  ),
  LegalSection(
    heading: '4. Isticmaalka AI',
    paragraphs: [
      'Markaad isticmaasho AI, su’aalahaaga, qaybaha wadahadalka ee loo baahan yahay iyo sawirrada aad geliso waxaa loo diri karaa Google Gemini si jawaab loo sameeyo.',
      'Aqoonle wuxuu adeegsan karaa macluumaadka buugaagta manhajka, jawaabaha qaarkoodna waxay adeegsan karaan Google Search.',
      'AI mararka qaarkood wuu qaldami karaa. Hubi macluumaadka muhiimka ah adigoo eegaya buugaagta iyo tilmaamaha rasmiga ah ee imtixaannada.',
    ],
  ),
  LegalSection(
    heading: '5. Hagaajinta Aqoonle',
    paragraphs: [
      'Aqoonle wuxuu leeyahay dejin ikhtiyaari ah oo xogta hawlaha waxbarashada ee ku habboon loo isticmaalo hagaajinta adeegga Aqoonle. Dejintani marka hore way shidan tahay, waxaadna ka damin kartaa Settings.',
      'Markaad damiso, isticmaalka ikhtiyaariga ah ee mustaqbalka wuu joogsadaa. Xogta lagama maarmaanka u ah bixinta adeegga aad codsatay weli waa la farsamayn karaa.',
    ],
  ),
  LegalSection(
    heading: '6. Adeegyada dhinacyada kale',
    paragraphs: [
      'Aqoonle wuxuu adeegsan karaa: Google (AI, raadinta & Google Sign-In), Meta / WhatsApp (xaqiijinta telefoonka & taageerada), Render (martigelinta backend-ka), Hostinger (kaydinta database-ka), Cloudflare (kaydinta buugaagta & faylasha), Qdrant Cloud (raadinta macluumaadka waxbarashada), Telegram (dib u eegista lacag-bixinta), iyo adeegyada lacag-bixinta.',
      'Xogta waxaa lagu farsamayn karaa ama lagu kaydin karaa meelo ka baxsan Somaliland.',
    ],
  ),
  LegalSection(
    heading: '7. Xayeysiiska',
    paragraphs: [
      'Aqoonle wuxuu mustaqbalka soo bandhigi karaa xayeysiis ku salaysan bogga ama maaddada aad akhrinayso.',
      'Ma qorshaynayno iibinta xogtaada shakhsiga ah ama u gudbinta xayeysiiyeyaasha wadahadalladaada gaarka ah, telefoonkaaga, email-kaaga ama natiijooyinka imtixaannada.',
    ],
  ),
  LegalSection(
    heading: '8. Muddada kaydinta',
    paragraphs: [
      'Xogta akoonka, wadahadallada iyo diiwaanka waxbarashada guud ahaan waa la haynayaa inta akoonkaagu shaqaynayo ama ilaa aad tirtirto.',
      'Marka akoonka la tirtiro, xogta shakhsiga ah waa la tirtirayaa marka laga reebo xog kooban oo loogu baahdo waajibaad sharci, muran lacag-bixineed ama amni.',
    ],
  ),
  LegalSection(
    heading: '9. Xuquuqdaada',
    paragraphs: [
      'Waxaad awood u leedahay inaad eegto oo saxdo xogta akoonka, tirtirto taariikhda chat-ka, damiso isticmaalka ikhtiyaariga ah ee hagaajinta Aqoonle, codsato sixid ama tirtirid xogtaada, oo aad tirtirto akoonkaaga.',
    ],
  ),
  LegalSection(
    heading: '10. Tirtiridda akoonka',
    paragraphs: [
      'Waxaad akoonka ka tirtiri kartaa Settings → History & Data ama waxaad codsi u diri kartaa Aqoonle. Tirtiriddu waxay meesha ka saartaa profile-ka, chat history iyo diiwaanka imtixaannada.',
      'Tirtiriddu waa mid joogto ah; kaydi wixii aad rabto ka hor intaadan tirtirin akoonka.',
    ],
  ),
  LegalSection(
    heading: '11. Xadka da’da',
    paragraphs: [
      'Aqoonle waxaa loogu talagalay dadka 18 sano iyo wixii ka weyn. Qofka ka yar 18 sano ma samaysan karo akoon mana isticmaali karo adeegga.',
    ],
  ),
  LegalSection(
    heading: '12. Amniga',
    paragraphs: [
      'Waxaan adeegsannaa habab farsamo iyo maamul oo macquul ah si aan u ilaalinno xogtaada. Ilaali xogta gelitaankaaga, noona soo sheeg dhaqdhaqaaq kasta oo shaki leh.',
    ],
  ),
  LegalSection(
    heading: '13. Isbeddellada siyaasadda',
    paragraphs: [
      'Siyaasaddan waa la cusboonaysiin karaa marka adeegga ama shuruudaha sharci isbeddelaan. Nooca cusub wuxuu muujin doonaa taariikhda dhaqan-galka.',
    ],
  ),
  LegalSection(
    heading: '14. Xiriirka',
    paragraphs: [
      'Milkiilaha: Hamze Mohamuud Ali (Zinson)\nEmail: aqoonlea@gmail.com\nWhatsApp: +252659119779',
    ],
  ),
];

const List<LegalSection> termsOfUseEn = [
  LegalSection(
    heading: '1. Acceptance of terms',
    paragraphs: [
      'By creating an account or using Aqoonle, you agree to these Terms of Use and acknowledge the Privacy Policy. If you do not agree, you must not use the service.',
      'Aqoonle is owned and operated by Hamze Mohamuud Ali (Zinson).',
    ],
  ),
  LegalSection(
    heading: '2. Eligibility',
    paragraphs: [
      'You must be at least 18 years old to create an account or use Aqoonle. You must provide accurate information when registering, including your age.',
      'Providing a false age or attempting to bypass eligibility controls violates these Terms. We may restrict or terminate accounts that violate this requirement.',
    ],
  ),
  LegalSection(
    heading: '3. Educational purpose',
    paragraphs: [
      'Aqoonle provides educational tools including curriculum textbooks, study materials, AI explanations, past examination practice and generated practice examinations intended for learning, revision and independent practice.',
      'Aqoonle does not guarantee examination results, academic success or acceptance by any educational institution.',
    ],
  ),
  LegalSection(
    heading: '4. Account responsibilities',
    paragraphs: [
      'You are responsible for maintaining the confidentiality of your account credentials and for activity conducted through your account. You must not impersonate another person or share access in a way that compromises account security.',
    ],
  ),
  LegalSection(
    heading: '5. Academic honesty and cheating',
    paragraphs: [
      'You must not use Aqoonle to cheat in an active examination/assessment where outside assistance is prohibited, submit AI-generated answers as your own original work when prohibited, obtain/distribute stolen or confidential exam materials, impersonate another student, or manipulate scores/records.',
      'You may use Aqoonle for practice, explanations and revision when permitted by your institution.',
    ],
  ),
  LegalSection(
    heading: '6. Prohibited conduct',
    paragraphs: [
      'You must not use Aqoonle to commit or facilitate illegal activities, harass or threaten others, generate or distribute unlawful or sexually exploitative material, promote violence, conduct scams or fraud, attempt unauthorized access to systems/databases, interfere with the service, or upload content you have no right to share.',
    ],
  ),
  LegalSection(
    heading: '7. AI-generated content',
    paragraphs: [
      'AI responses are generated automatically and may be incomplete or inaccurate. Verify important answers using official textbooks, qualified teachers or official examination guidance.',
      'You remain responsible for how you use AI-generated content.',
    ],
  ),
  LegalSection(
    heading: '8. Books and educational materials',
    paragraphs: [
      'Access through Aqoonle does not transfer ownership of educational materials to you. You must respect applicable copyright and licensing conditions and must not redistribute, sell, or commercially exploit protected materials without permission.',
    ],
  ),
  LegalSection(
    heading: '9. Paid plans and payments',
    paragraphs: [
      'Some features require payment. Paid plans do not renew automatically under the current payment model; you must make a new payment to renew access after expiration.',
      'Payment requests may be reviewed and verified before access is activated. Keep your transaction confirmation.',
    ],
  ),
  LegalSection(
    heading: '10. Refunds',
    paragraphs: [
      'Payments are generally non-refundable once the purchased service has been correctly activated. If you were charged twice, paid without receiving access, or experienced a verified payment error, contact Aqoonle for review.',
    ],
  ),
  LegalSection(
    heading: '11. Advertising',
    paragraphs: [
      'Aqoonle may introduce advertisements in the future, including advertisements related to the educational content being viewed. Advertising practices involving personal information will be described in the Privacy Policy.',
    ],
  ),
  LegalSection(
    heading: '12. Service restrictions and termination',
    paragraphs: [
      'We may restrict or terminate an account when there is a reasonable basis to believe it has violated these Terms, engaged in fraud or threatened the security of the service. You may stop using Aqoonle or delete your account at any time.',
    ],
  ),
  LegalSection(
    heading: '13. Availability and liability',
    paragraphs: [
      'Maintenance, network problems and third-party outages may temporarily interrupt access. To the extent permitted by applicable law, Aqoonle does not guarantee uninterrupted service or the accuracy of every AI response.',
    ],
  ),
  LegalSection(
    heading: '14. Privacy',
    paragraphs: [
      'Our Privacy Policy explains how we handle personal information, including account data, study history, AI interactions and payment information. Read it before using the service.',
    ],
  ),
  LegalSection(
    heading: '15. Governing law',
    paragraphs: [
      'These Terms are governed by the applicable laws of Somaliland, subject to any mandatory laws that apply to you or the service.',
    ],
  ),
  LegalSection(
    heading: '16. Changes to these Terms',
    paragraphs: [
      'We may update these Terms as the platform develops and publish the updated version with its effective date.',
    ],
  ),
  LegalSection(
    heading: '17. Contact',
    paragraphs: [
      'Owner: Hamze Mohamuud Ali (Zinson)\nEmail: aqoonlea@gmail.com\nWhatsApp: +252659119779',
    ],
  ),
];

const List<LegalSection> termsOfUseSo = [
  LegalSection(
    heading: '1. Oggolaanshaha shuruudaha',
    paragraphs: [
      'Markaad samaysato akoon ama isticmaasho Aqoonle, waxaad oggolaanaysaa Shuruudahan Isticmaalka, waxaadna xaqiijinaysaa inaad akhriday Siyaasadda Asturnaanta. Haddii aadan oggolayn, waa inaadan isticmaalin adeegga.',
      'Aqoonle waxaa leh una maamula Hamze Mohamuud Ali (Zinson).',
    ],
  ),
  LegalSection(
    heading: '2. Da’da la oggol yahay',
    paragraphs: [
      'Waa inaad tahay qof 18 sano ama ka weyn si aad u samaysato akoon ama u isticmaasho Aqoonle, waana inaad bixisaa xog sax ah markaad isdiiwaangelinayso.',
      'Sheegashada da’ been ah waxay jebisaa shuruudahan, waxaana xiri karnaa akoonka.',
    ],
  ),
  LegalSection(
    heading: '3. Ujeeddada waxbarashada',
    paragraphs: [
      'Aqoonle wuxuu bixiyaa buugaagta manhajka, sharaxaad AI, iyo tababarka imtixaannada loogu talagalay barashada iyo dib u akhrinta casharrada. Aqoonle ma dammaanad qaado natiijo imtixaan ama aqbalaad dugsi/jaamacad.',
    ],
  ),
  LegalSection(
    heading: '4. Mas’uuliyadda akoonka',
    paragraphs: [
      'Waxaad mas’uul ka tahay ilaalinta xogta gelitaanka akoonkaaga. Ma oggola inaad qof kale iska dhigto ama isticmaasho akoon qof kale adigoon fasax haysan.',
    ],
  ),
  LegalSection(
    heading: '5. Daacadnimada waxbarashada iyo qishka',
    paragraphs: [
      'Waxaa mamnuuc ah inaad Aqoonle u isticmaasho qishka imtixaan socda, gudbinta jawaabo AI sidii shaqo asal ah marka dugsigu mamnuuco, helidda/faafinta imtixaanno sir ah, iska dhigista arday kale, ama beddelidda dhibcaha.',
      'Waxaad u isticmaali kartaa tababar iyo dib u akhris marka xeerarka waxbarashadaadu oggol yihiin.',
    ],
  ),
  LegalSection(
    heading: '6. Ficillada mamnuuca ah',
    paragraphs: [
      'Waxaa mamnuuc ah inaad adeegga u isticmaasho falal sharci darro ah, dhibaatayn ama hanjabaad, waxyaabo galmo ama xadgudub ah, dhiirrigelinta rabshadaha, khiyaano/lacag dhac, gelitaanka nidaamyo aanad fasax u haysan, carqaladaynta adeegga, ama gelinta xog aanad xaq u lahayn.',
    ],
  ),
  LegalSection(
    heading: '7. Jawaabaha AI',
    paragraphs: [
      'Jawaabaha AI si otomaatig ah ayaa loo sameeyaa waxayna noqon karaan kuwo khaldan ama aan dhammaystirnayn. Hubi jawaabaha muhiimka ah adigoo adeegsanaya buugaagta rasmiga ah iyo macallimiinta.',
    ],
  ),
  LegalSection(
    heading: '8. Buugaagta iyo agabka waxbarashada',
    paragraphs: [
      'Helitaanka agabka Aqoonle kuma siinayo lahaanshaha agabkaas. Ma qaybin kartid, ma iibin kartid, mana daabici kartid agab xuquuqdiisu dhowran tahay adigoon fasax haysan.',
    ],
  ),
  LegalSection(
    heading: '9. Qorshayaasha lacagta leh',
    paragraphs: [
      'Qorshayaasha hadda jira iskood uma cusboonaadaan; marka muddadu dhammaato waa inaad mar kale bixisaa lacag. Codsiyada lacag-bixinta waa la hubin karaa ka hor furitaanka adeegga.',
    ],
  ),
  LegalSection(
    heading: '10. Lacag celinta',
    paragraphs: [
      'Guud ahaan lacagta lama celiyo marka adeegga si sax ah loo furay. Haddii lacag laba jeer lagaa qaaday ama uu jiro khalad lacag-bixineed oo la xaqiijiyey, nala soo xiriir si loo baaro.',
    ],
  ),
  LegalSection(
    heading: '11. Xayeysiiska',
    paragraphs: [
      'Aqoonle wuxuu mustaqbalka soo bandhigi karaa xayeysiis la xiriira maaddada aad joogto. Hab kasta oo xog shakhsiyadeed loogu isticmaalo waxaa lagu sharxi doonaa Siyaasadda Asturnaanta.',
    ],
  ),
  LegalSection(
    heading: '12. Xannibaadda iyo xiritaanka akoonka',
    paragraphs: [
      'Waxaan xannibi karnaa ama xiri karnaa akoonka jebinaya shuruudahan ama khatar ku ah amniga adeegga. Adiguna waad tirtiri kartaa akoonkaaga wakhti kasta.',
    ],
  ),
  LegalSection(
    heading: '13. Helitaanka adeegga iyo mas’uuliyadda',
    paragraphs: [
      'Dayactir, dhibaato internet ama cilad adeeg-bixiye ayaa si ku meel gaar ah u joojin kara adeegga. Inta sharcigu oggol yahay, Aqoonle ma dammaanad qaadayo in adeeggu mar walba shaqaynayo.',
    ],
  ),
  LegalSection(
    heading: '14. Asturnaanta',
    paragraphs: [
      'Siyaasadda Asturnaantu waxay sharxaysaa sida aan u maamulno xogta akoonka, taariikhda waxbarashada, wadahadallada AI iyo lacag-bixinta.',
    ],
  ),
  LegalSection(
    heading: '15. Sharciga khuseeya',
    paragraphs: [
      'Shuruudahan waxaa lagu maamulayaa shuruucda khuseeya ee Somaliland, iyadoo la ilaalinayo sharciyada kale ee khasabka ah ee ku khuseeya.',
    ],
  ),
  LegalSection(
    heading: '16. Isbeddellada shuruudaha',
    paragraphs: [
      'Shuruudahan waa la cusboonaysiin karaa marka Aqoonle horumaro, nooca cusubna wuxuu muujin doonaa taariikhda dhaqan-galka.',
    ],
  ),
  LegalSection(
    heading: '17. Xiriirka',
    paragraphs: [
      'Milkiilaha: Hamze Mohamuud Ali (Zinson)\nEmail: aqoonlea@gmail.com\nWhatsApp: +252659119779',
    ],
  ),
];
