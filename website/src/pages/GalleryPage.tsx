import React, { useState } from 'react';
import { motion } from 'framer-motion';
import { Reveal } from '../components/Reveal';
import { Lightbox } from '../components/Lightbox';
import { APP_SCREENS, ScreenCategory } from '../data/screenshots';
import { useApp } from '../context/AppContext';

const CATEGORIES: { id: ScreenCategory; so: string; en: string }[] = [
  { id: 'all', so: 'Dhammaan', en: 'All' },
  { id: 'ai', so: 'AI & Visual', en: 'AI & Visual' },
  { id: 'books', so: 'Buugaagta', en: 'Books' },
  { id: 'exams', so: 'Imtixaannada', en: 'Exams' },
  { id: 'system', so: 'Nidaamka & Amniga', en: 'System & Security' },
];

export const GalleryPage: React.FC = () => {
  const { lang, t } = useApp();
  const [filter, setFilter] = useState<ScreenCategory>('all');
  const [lightboxIdx, setLightboxIdx] = useState<number | null>(null);

  const visible =
    filter === 'all'
      ? APP_SCREENS
      : APP_SCREENS.filter((s) => s.category === filter);

  return (
    <div className="mx-auto max-w-7xl px-4 py-16 sm:px-6 lg:px-8 lg:py-24">
      <Reveal className="max-w-3xl">
        <p className="text-[13px] font-semibold uppercase tracking-wider text-[var(--accent)]">
          {t('Gallery & Screenshots', 'Gallery & Screenshots')}
        </p>
        <h1 className="mt-3 text-[36px] font-bold leading-[1.08] tracking-[-0.03em] sm:text-[52px]">
          {t(
            'Eeg gudaha Aqoonle.',
            'Step inside Aqoonle.'
          )}
        </h1>
        <p className="mt-4 text-[17px] text-[var(--fg-secondary)]">
          {t(
            'Taabo sawir kasta si aad u weyneyso una akhrido sharaxaaddiisa.',
            'Tap any screenshot to inspect it full screen with its explanation.'
          )}
        </p>
      </Reveal>

      {/* Filter pills */}
      <div className="no-scrollbar mt-10 flex gap-2 overflow-x-auto pb-2">
        {CATEGORIES.map((c) => {
          const active = filter === c.id;
          return (
            <button
              key={c.id}
              type="button"
              onClick={() => setFilter(c.id)}
              className={`shrink-0 rounded-full px-4 py-2 text-[14px] font-semibold transition ${
                active
                  ? 'bg-[var(--accent)] text-white'
                  : 'border border-[var(--border)] bg-[var(--bg-elevated)] text-[var(--fg-secondary)] hover:text-[var(--fg)]'
              }`}
            >
              {lang === 'so' ? c.so : c.en}
            </button>
          );
        })}
      </div>

      {/* Responsive screenshot grid */}
      <motion.div
        layout
        className="mt-10 grid grid-cols-1 gap-6 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4"
      >
        {visible.map((screen, idx) => (
          <motion.button
            layout
            key={screen.id}
            type="button"
            initial={{ opacity: 0, y: 16 }}
            animate={{ opacity: 1, y: 0 }}
            transition={{ duration: 0.38, delay: Math.min(idx * 0.03, 0.25) }}
            onClick={() => setLightboxIdx(idx)}
            className="group flex flex-col rounded-[1.8rem] border border-[var(--border)] bg-[var(--bg-elevated)] p-3 text-left transition duration-300 hover:-translate-y-1 hover:border-[var(--border-strong)]"
          >
            <div className="overflow-hidden rounded-[1.35rem] bg-[var(--bg-grouped)]">
              <img
                src={screen.src}
                alt={lang === 'so' ? screen.titleSo : screen.titleEn}
                loading="lazy"
                className="aspect-[9/19] w-full object-cover object-top transition duration-500 group-hover:scale-[1.03]"
              />
            </div>
            <div className="px-1.5 pb-1.5 pt-4">
              <span className="inline-block rounded-full bg-[var(--accent-soft)] px-2.5 py-0.5 text-[11px] font-semibold text-[var(--accent)]">
                {lang === 'so' ? screen.tagSo : screen.tagEn}
              </span>
              <h3 className="mt-2 text-[15px] font-semibold leading-snug text-[var(--fg)]">
                {lang === 'so' ? screen.titleSo : screen.titleEn}
              </h3>
              <p className="mt-1.5 line-clamp-2 text-[13px] leading-relaxed text-[var(--fg-secondary)]">
                {lang === 'so' ? screen.descSo : screen.descEn}
              </p>
            </div>
          </motion.button>
        ))}
      </motion.div>

      <Lightbox
        screens={visible}
        activeIndex={lightboxIdx}
        onClose={() => setLightboxIdx(null)}
        onChange={(idx) => setLightboxIdx(idx)}
      />
    </div>
  );
};
