import React, { useState } from 'react';
import { PhoneMockup } from '../components/PhoneMockup';
import { Reveal } from '../components/Reveal';
import { Lightbox } from '../components/Lightbox';
import { AqoonleBrainSection } from '../components/AqoonleBrainSection';
import { APP_SCREENS } from '../data/screenshots';
import { useApp } from '../context/AppContext';

const FEATURE_BLOCKS = [
  {
    screenId: 'ask-visual',
    eyebrowSo: 'Ask Aqoonle · Visual Search',
    eyebrowEn: 'Ask Aqoonle · Visual Search',
    titleSo: 'Ku wareeji fartaada, faham casharka isla markiiba',
    titleEn: 'Circle any part of the book for instant clarity',
    bodySo:
      'Marka ardaygu joogo bogga buugga, wuxuu farta ku wareejin karaa jaantus, xisaab, ama su’aal adag. Aqoonle wuxuu isla markiiba jarayaa qaybtaas wuxuuna bixiyaa sharaxaad Af-Soomaali ah oo boggaas ku salaysan.',
    bodyEn:
      'Students can draw right over a textbook diagram, formula, or question. Aqoonle crops that exact area and provides a clear, page-grounded explanation.',
    pointsSo: [
      'U shaqeeya sida visual search-ka casriga ah',
      'Jawaabo toos uga imaanaya cutubka & bogga uu ardaygu joogo',
      'Lagu daray fariin qoraal ama caption gaar ah',
    ],
    pointsEn: [
      'Real-time circle-to-ask directly inside the PDF reader',
      'Grounded directly in the active textbook chapter and page',
      'Supports optional follow-up captions and questions',
    ],
  },
  {
    screenId: 'ai-chat-light',
    eyebrowSo: 'AI Study Chat',
    eyebrowEn: 'AI Study Chat',
    titleSo: 'Macallin joogto ah oo luuqaddaada ku jawaabaya',
    titleEn: 'An always-on tutor that speaks your language',
    bodySo:
      'Ardaygu wuxuu ku hadli karaa Af-Soomaali, English ama Carabi. Aqoonle wuxuu adeegsadaa habka RAG si uu u soo bandhigo jawaabo habaysan oo leh miisas, sharaxaad tallaabo-tallaabo ah, iyo calaamadda buugga laga soo qaatay.',
    bodyEn:
      'Ask in Somali, English, or Arabic. Powered by curriculum RAG, Aqoonle delivers structured responses with tables, step-by-step reasoning, and Textbooks Only grounding.',
    pointsSo: [
      'Textbooks Only mode si looga fogaado jawaabo khaldan',
      'Taageera sawirrada waraaqaha imtixaanka iyo layliyada',
      'Dark Mode & Light Mode oo indhaha u roon',
    ],
    pointsEn: [
      'Textbooks Only toggle to keep answers strictly on-syllabus',
      'Upload photos of homework or printed exam sheets',
      'Calm Light and Dark modes built for long study sessions',
    ],
  },
  {
    screenId: 'books-library',
    eyebrowSo: 'Digital Library & Reader',
    eyebrowEn: 'Digital Library & Reader',
    titleSo: 'Dhammaan buugaagta manhajka oo gacantaada ku jira',
    titleEn: 'Official curriculum textbooks in your pocket',
    bodySo:
      'Buugaagta waxaa loo kala habbeeyay fasal (Class 7 ilaa Form 4) iyo maaddo. Ardaygu wuxuu hal mar ku soo dejisan karaa buugga si uu offline ugu akhriyo xitaa marka internet-ku maqan yahay.',
    bodyEn:
      'Organized cleanly by grade (Class 7 – Form 4) and subject. Save any textbook once and read smoothly offline inside the app.',
    pointsSo: [
      'Manhajka Somaliland iyo Somalia Federal oo kala saaran',
      'Offline storage management oo dhab ah',
      'Raadin degdeg ah oo magaca buugga iyo maaddada ah',
    ],
    pointsEn: [
      'Strict separation for Somaliland and Somalia Federal curricula',
      'Real offline PDF caching and storage cleanup',
      'Fast filtering by grade level and subject',
    ],
  },
  {
    screenId: 'ai-exam-gen',
    eyebrowSo: 'Past Exams & AI Exam Generator',
    eyebrowEn: 'Past Exams & AI Exam Generator',
    titleSo: 'Diyaar-garowga imtixaanka shahaadiga ah oo la fududeeyay',
    titleEn: 'National exam preparation, reimagined',
    bodySo:
      'Ardaydu waxay ku tababaran karaan imtixaannadii hore ee qaranka (2021–2025) ama waxay samaysan karaan imtixaan cusub oo ku salaysan mawduuca ay daciifka ku yihiin — leh saacad, dhibco degdeg ah, iyo dib-u-eegis.',
    bodyEn:
      'Practice official past national exams (2021–2025) or build a custom AI-generated quiz targeting any weak topic with instant scoring and review.',
    pointsSo: [
      'Su’aalo MCQ, Run/Been, iyo Qoraal isku dhafan',
      'Dooro heerka adkaanta: Fudud, Dhex, ama Adag',
      'Ku celi su’aalihii kaa khaldamay hal taabasho',
    ],
    pointsEn: [
      'Supports MCQ, True/False, and structured written questions',
      'Choose difficulty: Easy, Medium, or Hard',
      'One-tap retry for every missed question',
    ],
  },
  {
    screenId: 'settings-screen',
    eyebrowSo: 'Privacy, Security & Craft',
    eyebrowEn: 'Privacy, Security & Craft',
    titleSo: 'Naqshad nadiif ah, ammaan sare iyo xakamayn buuxda',
    titleEn: 'Native craft, PIN security, and full data control',
    bodySo:
      'Aqoonle waxaa loo dhisay si ardaygu dareemo kalsooni: 4-digit Liquid Glass App Lock, beddelidda password-ka, soo dejinta xogta waxbarasho (Export JSON), iyo tirtiridda akoonka wakhti kasta.',
    bodyEn:
      'Built for student trust with a lightweight Liquid Glass 4-digit PIN lock, password management, JSON study data export, and full in-app account deletion.',
    pointsSo: [
      'Auto-lock timer: Degdeg, 1 daqiiqo, ama 5 daqiiqo',
      'Gelitaan degdeg ah: Phone, Email, Google & WhatsApp Bot',
      'Qorshayaal macquul ah: Starter, Plus & Pro (Zaad, eDahab, EVC Plus)',
    ],
    pointsEn: [
      'Auto-lock timer: Immediately, 1 minute, or 5 minutes',
      'Fast sign-in: Phone, Email, Google, and WhatsApp Bot',
      'Local mobile money support: Zaad, eDahab, and EVC Plus',
    ],
  },
];

export const FeaturesPage: React.FC = () => {
  const { t } = useApp();
  const [lightboxIdx, setLightboxIdx] = useState<number | null>(null);

  return (
    <div className="mx-auto max-w-7xl px-4 py-16 sm:px-6 lg:px-8 lg:py-24">
      <Reveal className="max-w-3xl">
        <p className="text-[13px] font-semibold uppercase tracking-wider text-[var(--accent)]">
          {t('Adeegyada Aqoonle', 'Platform Features')}
        </p>
        <h1 className="mt-3 text-[36px] font-bold leading-[1.08] tracking-[-0.03em] sm:text-[52px]">
          {t(
            'Qalab kasta waxaa loo dhisay fahamka dhabta ah.',
            'Every tool is built for genuine understanding.'
          )}
        </h1>
        <p className="mt-4 text-[17px] leading-relaxed text-[var(--fg-secondary)]">
          {t(
            'Laga bilaabo akhriska buugga ilaa tababarka imtixaanka — waa kuwan qaybaha ugu muhiimsan ee hadda ka dhex shaqaynaya Aqoonle.',
            'From reading official textbooks to practicing national exams — here is everything running inside Aqoonle today.'
          )}
        </p>
      </Reveal>

      <div className="mt-20 space-y-24 lg:space-y-32">
        {FEATURE_BLOCKS.map((block, i) => {
          const screenIdx = APP_SCREENS.findIndex((s) => s.id === block.screenId);
          const screen = APP_SCREENS[screenIdx];
          const reversed = i % 2 === 1;
          return (
            <div
              key={block.screenId}
              className="grid items-center gap-10 lg:grid-cols-12 lg:gap-16"
            >
              <Reveal
                className={`lg:col-span-6 ${reversed ? 'lg:order-2' : ''}`}
              >
                <p className="text-[13px] font-semibold uppercase tracking-wider text-[var(--accent)]">
                  {t(block.eyebrowSo, block.eyebrowEn)}
                </p>
                <h2 className="mt-3 text-[28px] font-bold leading-[1.15] tracking-[-0.025em] sm:text-[36px]">
                  {t(block.titleSo, block.titleEn)}
                </h2>
                <p className="mt-4 text-[16px] leading-relaxed text-[var(--fg-secondary)]">
                  {t(block.bodySo, block.bodyEn)}
                </p>
                <ul className="mt-6 space-y-3">
                  {(t(
                    block.pointsSo.join('|||'),
                    block.pointsEn.join('|||')
                  ).split('|||')).map((pt) => (
                    <li
                      key={pt}
                      className="flex items-start gap-3 text-[15px] text-[var(--fg)]"
                    >
                      <span className="mt-2 h-1.5 w-1.5 shrink-0 rounded-full bg-[var(--accent)]" />
                      <span>{pt}</span>
                    </li>
                  ))}
                </ul>
              </Reveal>

              <Reveal
                delay={0.08}
                className={`lg:col-span-6 ${reversed ? 'lg:order-1' : ''}`}
              >
                <div className="surface-subtle rounded-[2.2rem] p-8 sm:p-10">
                  {screen && (
                    <PhoneMockup
                      src={screen.src}
                      alt={t(screen.titleSo, screen.titleEn)}
                      className="max-w-[270px]"
                      onClick={() => setLightboxIdx(screenIdx)}
                    />
                  )}
                </div>
              </Reveal>
            </div>
          );
        })}
      </div>

      <AqoonleBrainSection />

      <Lightbox
        screens={APP_SCREENS}
        activeIndex={lightboxIdx}
        onClose={() => setLightboxIdx(null)}
        onChange={(idx) => setLightboxIdx(idx)}
      />
    </div>
  );
};
