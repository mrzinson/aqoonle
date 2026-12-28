import React from 'react';
import { motion } from 'framer-motion';
import {
  BookOpen,
  Compass,
  ScanSearch,
  Wrench,
  ArrowDown,
} from 'lucide-react';
import { Reveal } from './Reveal';
import { AqoonleMark } from './AqoonleMark';
import { useApp } from '../context/AppContext';

export const AqoonleBrainSection: React.FC = () => {
  const { lang, t } = useApp();

  const engines = [
    {
      num: '01',
      icon: BookOpen,
      titleSo: 'Qaybta Manhajka & Imtixaannada',
      titleEn: 'Curriculum RAG Engine',
      badgeSo: 'Textbooks Only',
      badgeEn: 'Textbooks Only',
      bodySo:
        'Waxay marka hore ka baadhaa buugaagta rasmiga ah iyo imtixaannadii hore ee Somaliland ama Somalia Federal — si jawaab kasta ugu salaysnaato bogga iyo cutubka ardaygu dhigto.',
      bodyEn:
        'Searches official Somaliland or Somalia Federal textbooks and past exams first — keeping every answer grounded in the exact chapter and page.',
    },
    {
      num: '02',
      icon: ScanSearch,
      titleSo: 'Qaybta Indhaha & Sawirrada',
      titleEn: 'Visual & Diagram Engine',
      badgeSo: 'Ask Aqoonle',
      badgeEn: 'Ask Aqoonle',
      bodySo:
        'Waxay akhridaa jaantusyada Physics/Biology-ga, xisaabaha, iyo waraaqaha imtixaanka ee ardaygu fartiisa ku wareejiyo ama sawir ahaan u soo geliyo.',
      bodyEn:
        'Reads physics and biology diagrams, handwritten equations, and exam paper photos — including anything circled directly inside the textbook.',
    },
    {
      num: '03',
      icon: Compass,
      titleSo: 'Qaybta Aqoonta Guud',
      titleEn: 'General Reasoning Engine',
      badgeSo: 'Smart Fallback',
      badgeEn: 'Smart Fallback',
      bodySo:
        'Marka su’aashu tahay mid ka baxsan buugga ama ardaygu doono sharaxaad ballaadhan, waxay u dirtaa engine-ka guud ee xogta iyo raadinta internet-ka — iyadoo si cad u sheegaysa.',
      bodyEn:
        'When a question extends beyond the textbook, Aqoonle routes it to broader reasoning and web grounding — transparently labeling internet-sourced answers.',
    },
    {
      num: '04',
      icon: Wrench,
      titleSo: 'Qaybta Qalabyada Waxbarashada',
      titleEn: 'Study Tools & Exam Engine',
      badgeSo: 'Action Layer',
      badgeEn: 'Action Layer',
      bodySo:
        'Waxay samaysaa imtixaanno gaar ah oo waqtiyaysan, saxdaa jawaabaha, isla markaana ardayga si toos ah ugu hagtaa bogga saxda ah ee buugga.',
      bodyEn:
        'Generates custom timed exams, grades MCQ and written responses, tracks weak spots, and jumps straight to the right textbook page.',
    },
  ];

  return (
    <section className="my-20 overflow-hidden rounded-[2.4rem] border border-[var(--border)] bg-[var(--bg-elevated)] px-5 py-16 sm:px-10 lg:px-14 lg:py-24">
      <Reveal className="mx-auto max-w-3xl text-center">
        <p className="text-[12px] font-semibold uppercase tracking-[0.2em] text-[var(--accent)]">
          {t('Maskaxda Aqoonle', 'Inside the Aqoonle Brain')}
        </p>
        <h2 className="font-display mt-3 text-[40px] leading-[1.04] tracking-[-0.02em] sm:text-[56px]">
          {lang === 'so' ? (
            <>
              Hal AI oo keliya maaha — waa{' '}
              <em className="italic text-[var(--accent)]">maskax isku dhafan</em>.
            </>
          ) : (
            <>
              Not a single chatbot — a{' '}
              <em className="italic text-[var(--accent)]">multi-layer</em> study
              brain.
            </>
          )}
        </h2>
        <p className="mx-auto mt-4 max-w-2xl text-[16px] leading-relaxed text-[var(--fg-secondary)] sm:text-[17px]">
          {t(
            'Ardaygu marka uu su’aal weydiiyo, Maskaxda Aqoonle waxay si otomaatig ah u garataa baahida su’aasha, waxayna u kala dirtaa afarta awoodood ee gaarka ah ee hoose.',
            'Every time a student asks a question, Aqoonle intelligently routes the request across four specialized AI capabilities working together behind one calm interface.'
          )}
        </p>
      </Reveal>

      {/* Visual Routing Hub */}
      <Reveal delay={0.08} className="mx-auto mt-12 flex max-w-md flex-col items-center">
        <div className="surface-subtle inline-flex items-center gap-3 rounded-full px-5 py-2.5 text-[13px] font-semibold text-[var(--fg)]">
          <span className="h-2 w-2 rounded-full bg-[var(--accent)] animate-pulse" />
          {t('Su’aasha, Sawirka ama Imtixaanka Ardayga', 'Student Question, Photo, or Exam')}
        </div>

        <motion.div
          animate={{ y: [0, 5, 0] }}
          transition={{ duration: 2.2, repeat: Infinity, ease: 'easeInOut' }}
          className="my-3 text-[var(--fg-tertiary)]"
        >
          <ArrowDown size={18} />
        </motion.div>

        <div className="surface-card flex items-center gap-3.5 rounded-3xl border-[var(--border-strong)] px-6 py-4 ring-1 ring-[var(--accent)]/25">
          <AqoonleMark size={38} rounded="rounded-xl" />
          <div className="text-left">
            <div className="text-[15px] font-bold tracking-tight text-[var(--fg)]">
              {t('Aqoonle Orchestrator', 'Aqoonle Orchestrator')}
            </div>
            <div className="text-[12px] text-[var(--fg-secondary)]">
              {t(
                'Xulashada engine-ka ugu habboon · Ilbiriqsiyo gudahood',
                'Smart multi-model routing · Real-time streaming'
              )}
            </div>
          </div>
        </div>

        <motion.div
          animate={{ y: [0, 5, 0] }}
          transition={{ duration: 2.2, delay: 0.4, repeat: Infinity, ease: 'easeInOut' }}
          className="mt-3 text-[var(--fg-tertiary)]"
        >
          <ArrowDown size={18} />
        </motion.div>
      </Reveal>

      {/* 4 Specialized Engines */}
      <div className="mt-6 grid gap-5 md:grid-cols-2 lg:grid-cols-4">
        {engines.map((engine, idx) => (
          <Reveal key={engine.num} delay={idx * 0.06}>
            <div className="surface-subtle flex h-full flex-col rounded-[1.8rem] p-6 transition duration-300 hover:-translate-y-1 hover:border-[var(--border-strong)]">
              <div className="flex items-center justify-between">
                <span className="text-[12px] font-semibold tracking-widest text-[var(--fg-tertiary)]">
                  {engine.num}
                </span>
                <span className="rounded-full bg-[var(--accent-soft)] px-2.5 py-0.5 text-[11px] font-semibold text-[var(--accent)]">
                  {t(engine.badgeSo, engine.badgeEn)}
                </span>
              </div>
              <div className="mt-5 inline-flex h-11 w-11 items-center justify-center rounded-2xl border border-[var(--border)] bg-[var(--bg-elevated)] text-[var(--accent)]">
                <engine.icon size={20} />
              </div>
              <h3 className="font-display mt-4 text-[25px] leading-tight text-[var(--fg)]">
                {t(engine.titleSo, engine.titleEn)}
              </h3>
              <p className="mt-2.5 text-[14px] leading-relaxed text-[var(--fg-secondary)]">
                {t(engine.bodySo, engine.bodyEn)}
              </p>
            </div>
          </Reveal>
        ))}
      </div>

      {/* Punchline */}
      <Reveal delay={0.1} className="mt-12 text-center">
        <p className="font-display mx-auto max-w-2xl text-[26px] italic leading-snug text-[var(--fg)] sm:text-[32px]">
          {t(
            '“Ardaygu ma arko farsamada culus ee gadaal ka socota — wuxuu kaliya arkaa hal macallin oo degdeg ah, sax ah, oo luuqaddiisa ku hadlaya.”',
            '“The student never sees the complexity behind the curtain — only one fast, accurate tutor speaking their language.”'
          )}
        </p>
      </Reveal>
    </section>
  );
};
