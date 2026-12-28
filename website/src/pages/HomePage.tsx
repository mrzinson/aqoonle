import React, { useRef, useState } from 'react';
import { Link } from 'react-router-dom';
import { motion, useScroll, useTransform } from 'framer-motion';
import {
  ArrowRight,
  BookOpen,
  ClipboardCheck,
  MessageSquareText,
  Pause,
  Play,
  ScanSearch,
  Sparkles,
  Volume2,
  VolumeX,
} from 'lucide-react';
import { PhoneMockup } from '../components/PhoneMockup';
import { StoreBadges } from '../components/StoreBadges';
import { Reveal } from '../components/Reveal';
import { Lightbox } from '../components/Lightbox';
import { APP_SCREENS } from '../data/screenshots';
import { SITE } from '../data/site';
import { useApp } from '../context/AppContext';

const SWIPE_IDS = [
  'ask-visual',
  'ai-chat-dark',
  'books-library',
  'past-exams',
  'ai-exam-gen',
  'exam-results',
  'billing-plans',
];

const TICKER_SO = [
  'AI Study Chat',
  'Ask Aqoonle',
  'Buugaagta Manhajka',
  'Imtixaannadii Hore',
  'Visual Search',
  'Offline Reader',
  'Form Four',
  'Textbooks Only',
  'AI Exam Generator',
];

const TICKER_EN = [
  'AI Study Chat',
  'Ask Aqoonle',
  'Curriculum Textbooks',
  'Past National Exams',
  'Visual Search',
  'Offline Reader',
  'Form Four',
  'Textbooks Only',
  'AI Exam Generator',
];

export const HomePage: React.FC = () => {
  const { lang, t } = useApp();
  const [lightboxIdx, setLightboxIdx] = useState<number | null>(null);
  const demoVideoRef = useRef<HTMLVideoElement | null>(null);
  const [demoMuted, setDemoMuted] = useState(true);
  const [demoPaused, setDemoPaused] = useState(false);

  const toggleDemoMute = () => {
    const el = demoVideoRef.current;
    if (!el) return;
    el.muted = !demoMuted;
    setDemoMuted(!demoMuted);
  };

  const toggleDemoPlay = () => {
    const el = demoVideoRef.current;
    if (!el) return;
    if (el.paused) {
      void el.play();
      setDemoPaused(false);
    } else {
      el.pause();
      setDemoPaused(true);
    }
  };

  const heroRef = useRef<HTMLElement | null>(null);
  const { scrollYProgress: heroScroll } = useScroll({
    target: heroRef,
    offset: ['start start', 'end start'],
  });
  const leftPhoneY = useTransform(heroScroll, [0, 1], [0, -34]);
  const centerPhoneY = useTransform(heroScroll, [0, 1], [0, -14]);
  const rightPhoneY = useTransform(heroScroll, [0, 1], [0, 26]);
  const leftPhoneRot = useTransform(heroScroll, [0, 1], [-8, -12]);
  const rightPhoneRot = useTransform(heroScroll, [0, 1], [8, 12]);

  const demoRef = useRef<HTMLElement | null>(null);
  const { scrollYProgress: demoScroll } = useScroll({
    target: demoRef,
    offset: ['start end', 'center center'],
  });
  const demoScale = useTransform(demoScroll, [0, 1], [0.88, 1]);
  const demoOpacity = useTransform(demoScroll, [0, 0.45], [0.45, 1]);

  const swipeScreens = SWIPE_IDS.map((id) =>
    APP_SCREENS.find((s) => s.id === id)
  ).filter((s): s is NonNullable<typeof s> => Boolean(s));

  const tickerItems = lang === 'so' ? TICKER_SO : TICKER_EN;
  const fullTicker = [...tickerItems, ...tickerItems];
  const autoCarouselScreens = [...swipeScreens, ...swipeScreens];

  return (
    <div>
      {/* 1. EDITORIAL HERO — Fanned 3-Phone Composition */}
      <section ref={heroRef} className="relative overflow-hidden">
        <div className="mx-auto grid max-w-7xl items-center gap-12 px-4 pb-16 pt-12 sm:px-6 sm:pt-16 lg:grid-cols-12 lg:gap-6 lg:px-8 lg:pb-24 lg:pt-20">
          {/* Left editorial headline */}
          <div className="relative z-10 lg:col-span-6">
            <motion.p
              initial={{ opacity: 0, y: 10 }}
              animate={{ opacity: 1, y: 0 }}
              transition={{ duration: 0.45 }}
              className="text-[12px] font-semibold uppercase tracking-[0.18em] text-[var(--fg-tertiary)]"
            >
              {t(
                'Madal Waxbarasho · Google Play Testing',
                'Somali EdTech · Google Play Testing'
              )}
            </motion.p>

            <motion.h1
              initial={{ opacity: 0, y: 20 }}
              animate={{ opacity: 1, y: 0 }}
              transition={{ duration: 0.72, delay: 0.06, ease: [0.22, 1, 0.36, 1] }}
              className="font-display mt-4 text-[54px] font-normal leading-[0.98] tracking-[-0.02em] text-[var(--fg)] sm:text-[74px] lg:text-[86px]"
            >
              {lang === 'so' ? (
                <>
                  Halka ardaygu
                  <br />
                  <em className="italic text-[var(--accent)]">ku fahmo</em>
                  <br />
                  casharka.
                </>
              ) : (
                <>
                  Where every
                  <br />
                  student <em className="italic text-[var(--accent)]">truly</em>
                  <br />
                  understands.
                </>
              )}
            </motion.h1>

            <motion.p
              initial={{ opacity: 0, y: 16 }}
              animate={{ opacity: 1, y: 0 }}
              transition={{ duration: 0.65, delay: 0.16, ease: [0.22, 1, 0.36, 1] }}
              className="mt-6 max-w-md text-[16px] leading-relaxed text-[var(--fg-secondary)] sm:text-[17px]"
            >
              {t(
                'Buugaagta manhajka, AI sharaxaad bixiya oo bogga ku salaysan, iyo imtixaannadii qaranka — hal app oo nadiif ah.',
                'Curriculum textbooks, page-grounded AI explanations, and national exam practice — unified in one calm, native app.'
              )}
            </motion.p>

            <motion.div
              initial={{ opacity: 0, y: 14 }}
              animate={{ opacity: 1, y: 0 }}
              transition={{ duration: 0.6, delay: 0.24 }}
              className="mt-8"
            >
              <StoreBadges />
            </motion.div>

            <motion.div
              initial={{ opacity: 0 }}
              animate={{ opacity: 1 }}
              transition={{ duration: 0.6, delay: 0.32 }}
              className="mt-5 flex flex-wrap items-center gap-5 text-[14px] font-medium"
            >
              <a
                href="#live-demo"
                className="inline-flex items-center gap-1.5 text-[var(--fg)] underline decoration-[var(--border-strong)] underline-offset-4 transition hover:decoration-[var(--accent)]"
              >
                {t('Daawo Demo Video-ga', 'Watch the Live Demo')}
                <ArrowRight size={14} />
              </a>
              <Link
                to="/investors"
                className="inline-flex items-center gap-1.5 text-[var(--accent)] hover:underline"
              >
                {t('Bogga Maalgashadayaasha', 'For Investors')}
              </Link>
            </motion.div>
          </div>

          {/* Right fanned 3-phone editorial showcase */}
          <div className="relative flex min-h-[420px] items-center justify-center sm:min-h-[500px] lg:col-span-6 lg:min-h-[560px]">
            {/* Left angled phone */}
            <motion.div
              initial={{ opacity: 0, x: -24, y: 24 }}
              animate={{ opacity: 1, x: 0, y: 0 }}
              transition={{ duration: 0.85, delay: 0.14, ease: [0.22, 1, 0.36, 1] }}
              style={{ y: leftPhoneY, rotate: leftPhoneRot }}
              className="absolute left-[2%] top-[10%] z-0 w-[44%] max-w-[215px] origin-bottom sm:left-[6%] sm:max-w-[235px]"
            >
              <div className="rounded-[2.2rem] bg-[#141418] p-[7px] shadow-[0_28px_60px_-24px_rgba(0,0,0,0.5)] ring-1 ring-white/15">
                <img
                  src="/media/screens/screen-25.jpg"
                  alt="Aqoonle Books Library"
                  className="aspect-[9/19.2] w-full rounded-[1.8rem] object-cover object-top"
                />
              </div>
            </motion.div>

            {/* Right angled phone */}
            <motion.div
              initial={{ opacity: 0, x: 24, y: 28 }}
              animate={{ opacity: 1, x: 0, y: 0 }}
              transition={{ duration: 0.85, delay: 0.22, ease: [0.22, 1, 0.36, 1] }}
              style={{ y: rightPhoneY, rotate: rightPhoneRot }}
              className="absolute right-[2%] top-[12%] z-0 w-[44%] max-w-[215px] origin-bottom sm:right-[6%] sm:max-w-[235px]"
            >
              <div className="rounded-[2.2rem] bg-[#141418] p-[7px] shadow-[0_28px_60px_-24px_rgba(0,0,0,0.5)] ring-1 ring-white/15">
                <img
                  src="/media/screens/screen-15.jpg"
                  alt="Aqoonle Past National Exams"
                  className="aspect-[9/19.2] w-full rounded-[1.8rem] object-cover object-top"
                />
              </div>
            </motion.div>

            {/* Center primary phone */}
            <motion.div
              initial={{ opacity: 0, y: 34, scale: 0.94 }}
              animate={{ opacity: 1, y: 0, scale: 1 }}
              transition={{ duration: 0.9, delay: 0.08, ease: [0.22, 1, 0.36, 1] }}
              style={{ y: centerPhoneY }}
              className="relative z-10 w-[56%] max-w-[255px] sm:max-w-[280px]"
            >
              <PhoneMockup
                src="/media/screens/screen-18.jpg"
                alt="Ask Aqoonle Visual Search"
                onClick={() => setLightboxIdx(0)}
              />
            </motion.div>

            {/* Subtle floating context badges */}
            <motion.div
              initial={{ opacity: 0, y: 14 }}
              animate={{ opacity: 1, y: 0 }}
              transition={{ duration: 0.7, delay: 0.45 }}
              className="surface-card absolute bottom-[10%] left-[2%] z-20 hidden items-center gap-2.5 rounded-2xl px-3.5 py-2.5 sm:flex"
            >
              <span className="flex h-8 w-8 items-center justify-center rounded-xl bg-[var(--accent-soft)] text-[var(--accent)]">
                <ScanSearch size={15} />
              </span>
              <div className="leading-tight">
                <div className="text-[12px] font-semibold">Ask Aqoonle</div>
                <div className="text-[11px] text-[var(--fg-secondary)]">
                  {t('Bogga 38 · Physics', 'Page 38 · Physics')}
                </div>
              </div>
            </motion.div>

            <motion.div
              initial={{ opacity: 0, y: -12 }}
              animate={{ opacity: 1, y: 0 }}
              transition={{ duration: 0.7, delay: 0.55 }}
              className="surface-card absolute right-[2%] top-[10%] z-20 hidden items-center gap-2 rounded-full px-3.5 py-2 sm:flex"
            >
              <span className="h-2 w-2 rounded-full bg-[var(--accent)] animate-pulse" />
              <span className="text-[12px] font-semibold">
                {t('2025 Imtixaannadii', '2025 Past Exams')}
              </span>
            </motion.div>
          </div>
        </div>
      </section>

      {/* 2. HIGH-CONTRAST EDITORIAL TICKER STRIP */}
      <div className="overflow-hidden border-y border-[var(--border)] bg-[var(--fg)] py-4 text-[var(--bg)]">
        <div className="flex w-max animate-marquee-slow items-center gap-10">
          {fullTicker.map((label, idx) => (
            <span
              key={`${label}-${idx}`}
              className="inline-flex items-center gap-10 whitespace-nowrap"
            >
              <span className="font-display text-[22px] italic tracking-wide sm:text-[26px]">
                {label}
              </span>
              <span className="h-1.5 w-1.5 rounded-full bg-[var(--accent)]" />
            </span>
          ))}
        </div>
      </div>

      {/* 3. CENTERED LIVE DEMO VIDEO STAGE (scroll-linked!) */}
      <section
        id="live-demo"
        ref={demoRef}
        className="mx-auto max-w-7xl px-4 py-20 sm:px-6 lg:px-8 lg:py-28"
      >
        <Reveal className="mx-auto max-w-2xl text-center">
          <p className="text-[12px] font-semibold uppercase tracking-[0.18em] text-[var(--accent)]">
            {t('Daawo Shaqada Dhabta ah', 'Live Product Demo')}
          </p>
          <h2 className="font-display mt-3 text-[40px] leading-[1.04] tracking-[-0.02em] sm:text-[56px]">
            {t(
              'U arag sida uu u shaqeeyo.',
              'Watch Aqoonle in action.'
            )}
          </h2>
          <p className="mt-4 text-[16px] leading-relaxed text-[var(--fg-secondary)]">
            {t(
              'Muuqaal gaaban oo dhab ah oo muujinaya app-ka Aqoonle — si otomaatig ah u socda.',
              'A real, unedited walkthrough of Aqoonle running live — playing automatically below.'
            )}
          </p>
        </Reveal>

        <motion.div
          style={{ scale: demoScale, opacity: demoOpacity }}
          className="mx-auto mt-12 flex max-w-5xl flex-col items-center justify-center"
        >
          <div className="group relative w-full max-w-[330px] overflow-hidden rounded-[2rem] border border-[var(--border-strong)] bg-black shadow-[0_36px_90px_-30px_rgba(0,0,0,0.45)] sm:max-w-[370px]">
            <video
              ref={demoVideoRef}
              src={SITE.demoVideoUrl}
              poster="/media/screens/screen-18.jpg"
              autoPlay
              loop
              muted
              playsInline
              preload="metadata"
              className="block h-auto w-full object-contain"
              aria-label={t('Aqoonle live demo video', 'Aqoonle live demo video')}
            />
          </div>

          {/* Clean external controls bar below video so nothing covers the app UI */}
          <div className="mt-5 inline-flex items-center gap-2 rounded-full border border-[var(--border)] bg-[var(--bg-elevated)] px-3 py-1.5 shadow-sm">
            <span className="inline-flex items-center gap-1.5 px-2 text-[12px] font-semibold text-[var(--fg-secondary)]">
              <span className="h-1.5 w-1.5 rounded-full bg-[var(--accent)] animate-pulse" />
              {t('Demo dhab ah', 'Live Demo')}
            </span>
            <span className="h-4 w-px bg-[var(--border)]" />
            <button
              type="button"
              onClick={toggleDemoPlay}
              aria-label={demoPaused ? 'Play demo' : 'Pause demo'}
              className="inline-flex h-8 w-8 items-center justify-center rounded-full text-[var(--fg)] transition hover:bg-[var(--bg-grouped)]"
            >
              {demoPaused ? <Play size={15} /> : <Pause size={15} />}
            </button>
            <button
              type="button"
              onClick={toggleDemoMute}
              aria-label={demoMuted ? 'Unmute demo' : 'Mute demo'}
              className="inline-flex h-8 w-8 items-center justify-center rounded-full text-[var(--fg)] transition hover:bg-[var(--bg-grouped)]"
            >
              {demoMuted ? <VolumeX size={15} /> : <Volume2 size={15} />}
            </button>
          </div>

          <div className="mt-7 flex flex-wrap justify-center gap-x-8 gap-y-2 text-[13px] font-medium text-[var(--fg-secondary)]">
            <span className="inline-flex items-center gap-2">
              <Sparkles size={14} className="text-[var(--accent)]" />
              {t('Visual Search buugga dhexdiisa', 'In-book Visual Search')}
            </span>
            <span className="inline-flex items-center gap-2">
              <MessageSquareText size={14} className="text-[var(--accent)]" />
              {t('Sharaxaad Af-Soomaali ah', 'Somali AI explanations')}
            </span>
            <span className="inline-flex items-center gap-2">
              <BookOpen size={14} className="text-[var(--accent)]" />
              {t('Offline Ready', 'Offline Ready')}
            </span>
          </div>
        </motion.div>
      </section>

      {/* 4. AUTO-SCROLLING NUMBERED PHONE SHOWCASE */}
      <section className="overflow-hidden border-y border-[var(--border)] bg-[var(--bg-elevated)] py-20 lg:py-28">
        <div className="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
          <p className="text-[12px] font-semibold uppercase tracking-[0.18em] text-[var(--accent)]">
            {t('Wareegga App-ka', 'Product Walkthrough')}
          </p>
          <h2 className="font-display mt-2 text-[40px] leading-[1.04] tracking-[-0.02em] sm:text-[56px]">
            {t('Dhex gal oo eeg.', 'Explore every screen.')}
          </h2>
        </div>

        <div className="mt-12 flex w-max animate-marquee-slow gap-6 px-4 sm:gap-8">
          {autoCarouselScreens.map((screen, idx) => {
            const globalIdx = APP_SCREENS.findIndex((s) => s.id === screen.id);
            const displayIdx = idx % swipeScreens.length;
            const num = String(displayIdx + 1).padStart(2, '0');
            return (
              <button
                key={`${screen.id}-${idx}`}
                type="button"
                onClick={() => setLightboxIdx(globalIdx >= 0 ? globalIdx : 0)}
                className="group w-[245px] shrink-0 text-left sm:w-[272px]"
              >
                <div className="rounded-[2.2rem] bg-[#141418] p-[7px] shadow-[0_24px_50px_-24px_rgba(0,0,0,0.45)] ring-1 ring-white/10 transition duration-500 group-hover:-translate-y-2">
                  <img
                    src={screen.src}
                    alt={lang === 'so' ? screen.titleSo : screen.titleEn}
                    loading="lazy"
                    className="aspect-[9/19.2] w-full rounded-[1.8rem] object-cover object-top"
                  />
                </div>
                <div className="mt-6 border-t border-[var(--border-strong)] pt-4">
                  <span className="text-[12px] font-medium tracking-widest text-[var(--fg-tertiary)]">
                    {num}
                  </span>
                  <h3 className="font-display mt-1 text-[26px] leading-tight text-[var(--fg)]">
                    {lang === 'so' ? screen.titleSo : screen.titleEn}
                  </h3>
                  <p className="mt-1.5 text-[14px] leading-relaxed text-[var(--fg-secondary)]">
                    {lang === 'so' ? screen.descSo : screen.descEn}
                  </p>
                </div>
              </button>
            );
          })}
        </div>
      </section>

      {/* 5. REAL NUMBERS + 3 PILLARS */}
      <section className="mx-auto max-w-7xl px-4 py-20 sm:px-6 lg:px-8 lg:py-28">
        <div className="grid grid-cols-2 gap-6 border-b border-[var(--border)] pb-14 lg:grid-cols-4">
          {[
            {
              value: '200,000',
              label: t('Hadafka ardayda (3–5 sano)', 'Target students (3–5 yrs)'),
            },
            {
              value: 'C7 – F4',
              label: t('Class 7 ilaa Form 4', 'Class 7 through Form 4'),
            },
            {
              value: '2',
              label: t('Manhaj oo la kala saaray', 'Separated curricula'),
            },
            {
              value: '$0.50+',
              label: t('Qorshe ardaydu awoodi karaan', 'Accessible student plans'),
            },
          ].map((stat, idx) => (
            <Reveal key={stat.value} delay={idx * 0.06}>
              <div>
                <div className="font-display text-[42px] leading-none text-[var(--fg)] sm:text-[54px]">
                  {stat.value}
                </div>
                <div className="mt-2 text-[13px] font-medium text-[var(--fg-secondary)]">
                  {stat.label}
                </div>
              </div>
            </Reveal>
          ))}
        </div>

        <div className="mt-14 grid gap-6 md:grid-cols-3">
          {[
            {
              icon: MessageSquareText,
              title: t('AI Study Chat', 'AI Study Chat'),
              body: t(
                'Jawaabo ku salaysan buugaagta manhajka oo Af-Soomaali, English iyo Carabi ku qoran.',
                'Answers grounded in official curriculum textbooks in Somali, English, or Arabic.'
              ),
            },
            {
              icon: BookOpen,
              title: t('Digital Reader', 'Digital Reader'),
              body: t(
                'Akhri buugaagtaada gudaha app-ka, offline u soo dejiso, dushana ka fur Ask Aqoonle.',
                'Read full textbooks inside the app, save offline, and launch Ask Aqoonle on any page.'
              ),
            },
            {
              icon: ClipboardCheck,
              title: t('Past & AI Exams', 'Past & AI Exams'),
              body: t(
                'Imtixaannadii qaranka (2021–2025) ama samee imtixaan gaar ah oo dhibco degdeg ah leh.',
                'Official past national exams (2021–2025) or custom AI-generated timed practice.'
              ),
            },
          ].map((item, idx) => (
            <Reveal key={item.title} delay={idx * 0.08}>
              <div className="surface-card flex h-full flex-col rounded-[1.8rem] p-7 transition duration-300 hover:-translate-y-1">
                <div className="inline-flex h-11 w-11 items-center justify-center rounded-2xl bg-[var(--accent-soft)] text-[var(--accent)]">
                  <item.icon size={20} />
                </div>
                <h3 className="font-display mt-5 text-[28px] leading-tight">
                  {item.title}
                </h3>
                <p className="mt-2.5 text-[15px] leading-relaxed text-[var(--fg-secondary)]">
                  {item.body}
                </p>
              </div>
            </Reveal>
          ))}
        </div>
      </section>

      {/* 6. FOUNDER EDITORIAL STRIP */}
      <section className="border-t border-[var(--border)] bg-[var(--bg-elevated)] py-20 lg:py-24">
        <div className="mx-auto grid max-w-7xl items-center gap-10 px-4 sm:px-6 lg:grid-cols-12 lg:px-8">
          <Reveal className="lg:col-span-4">
            <div className="mx-auto max-w-[300px] overflow-hidden rounded-[2rem] border border-[var(--border)] shadow-[var(--shadow-soft)] lg:mx-0">
              <img
                src={SITE.founderPhotoUrl}
                alt={SITE.founderName}
                className="aspect-[4/5] w-full object-cover object-top"
              />
            </div>
          </Reveal>
          <Reveal delay={0.08} className="lg:col-span-8">
            <p className="text-[12px] font-semibold uppercase tracking-[0.18em] text-[var(--accent)]">
              {t('Aasaasaha Aqoonle', 'Meet the Founder')}
            </p>
            <h2 className="font-display mt-2 text-[38px] leading-[1.06] sm:text-[50px]">
              {t(SITE.founderName, SITE.founderNameEn)}
            </h2>
            <p className="mt-4 max-w-2xl text-[16px] leading-relaxed text-[var(--fg-secondary)] sm:text-[17px]">
              {t(
                'Aasaasaha Aqoonle waa arday dhigta fasalka Form Four, isla markaana xiise weyn u qaba tiknoolajiyadda. Fikradda Aqoonle waxay ka dhalatay waayo-aragnimo uu si dhow u arkay — ardayda seega casharro muhiim ah oo u baahan meel ay buugaagta manhajka iyo sharaxaadda AI ka helaan hal meel gudaheed.',
                'The founder of Aqoonle is a Form Four student passionate about technology. The idea came from watching classmates miss lessons and worry about national exams — inspiring one place for textbooks, explanations, and exam practice.'
              )}
            </p>
            <div className="mt-7 flex flex-wrap gap-3">
              <Link
                to="/about"
                className="inline-flex items-center gap-2 rounded-2xl bg-[var(--fg)] px-5 py-3 text-[14px] font-semibold text-[var(--bg)] transition hover:opacity-90"
              >
                {t('Akhri sheekada oo dhan', 'Read the full story')}
                <ArrowRight size={15} />
              </Link>
              <Link
                to="/investors"
                className="inline-flex items-center gap-2 rounded-2xl border border-[var(--border-strong)] px-5 py-3 text-[14px] font-semibold text-[var(--fg)] transition hover:bg-[var(--bg-grouped)]"
              >
                {t('Warbixinta Maalgashadayaasha', 'Investor Overview')}
              </Link>
            </div>
          </Reveal>
        </div>
      </section>

      {/* 7. DRAMATIC CLOSING EDITORIAL CTA */}
      <section className="relative overflow-hidden border-t border-[var(--border)] py-28 sm:py-36">
        <div
          aria-hidden="true"
          className="font-display pointer-events-none absolute inset-0 flex select-none items-center justify-center text-[220px] italic leading-none text-[var(--fg)]/[0.045] sm:text-[320px] lg:text-[420px]"
        >
          A+
        </div>
        <Reveal className="relative z-10 mx-auto max-w-3xl px-4 text-center sm:px-6">
          <p className="text-[12px] font-semibold uppercase tracking-[0.2em] text-[var(--fg-tertiary)]">
            {t('Aqoonle · Hal-hayskeenna', 'Aqoonle · Our Belief')}
          </p>
          <h2 className="font-display mt-4 text-[48px] leading-[1.02] tracking-[-0.02em] sm:text-[72px]">
            {lang === 'so' ? (
              <>
                Baro <em className="italic text-[var(--accent)]">faham</em>,
                <br />
                ha baran xafid.
              </>
            ) : (
              <>
                Learn to{' '}
                <em className="italic text-[var(--accent)]">understand</em>,
                <br />
                not just memorize.
              </>
            )}
          </h2>
          <p className="mt-4 text-[16px] text-[var(--fg-secondary)]">
            {t(
              'Hadda ku jira Google Play Testing · App Store dhawaan.',
              'Available on Google Play Testing · App Store coming soon.'
            )}
          </p>
          <div className="mt-8">
            <StoreBadges align="center" />
          </div>
          <div className="mt-6">
            <a
              href={SITE.investorWhatsappUrl}
              target="_blank"
              rel="noreferrer"
              className="text-[14px] font-medium text-[var(--fg-secondary)] underline decoration-[var(--border-strong)] underline-offset-4 transition hover:text-[var(--accent)]"
            >
              {t('Maalgashade? Nala soo xidhiidh', 'Investor? Connect directly')} ·{' '}
              {SITE.investorWhatsappDisplay}
            </a>
          </div>
        </Reveal>
      </section>

      <Lightbox
        screens={APP_SCREENS}
        activeIndex={lightboxIdx}
        onClose={() => setLightboxIdx(null)}
        onChange={(idx) => setLightboxIdx(idx)}
      />
    </div>
  );
};
