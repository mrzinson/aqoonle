import React, { useEffect } from 'react';
import { AnimatePresence, motion } from 'framer-motion';
import { X, ChevronLeft, ChevronRight } from 'lucide-react';
import { AppScreen } from '../data/screenshots';
import { useApp } from '../context/AppContext';

interface LightboxProps {
  screens: AppScreen[];
  activeIndex: number | null;
  onClose: () => void;
  onChange: (index: number) => void;
}

export const Lightbox: React.FC<LightboxProps> = ({
  screens,
  activeIndex,
  onClose,
  onChange,
}) => {
  const { lang } = useApp();
  const isOpen = activeIndex !== null && screens[activeIndex] !== undefined;
  const current = isOpen ? screens[activeIndex] : null;

  useEffect(() => {
    if (!isOpen || activeIndex === null) return;
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape') onClose();
      if (e.key === 'ArrowRight') onChange((activeIndex + 1) % screens.length);
      if (e.key === 'ArrowLeft')
        onChange((activeIndex - 1 + screens.length) % screens.length);
    };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, [isOpen, activeIndex, onClose, onChange, screens.length]);

  return (
    <AnimatePresence>
      {isOpen && current && activeIndex !== null && (
        <motion.div
          initial={{ opacity: 0 }}
          animate={{ opacity: 1 }}
          exit={{ opacity: 0 }}
          onClick={onClose}
          className="fixed inset-0 z-50 flex items-center justify-center bg-black/85 p-4 backdrop-blur-xl sm:p-8"
        >
          <button
            type="button"
            onClick={onClose}
            aria-label="Close"
            className="absolute right-4 top-4 flex h-11 w-11 items-center justify-center rounded-full bg-white/10 text-white transition hover:bg-white/20 sm:right-6 sm:top-6"
          >
            <X size={20} />
          </button>

          <button
            type="button"
            onClick={(e) => {
              e.stopPropagation();
              onChange((activeIndex - 1 + screens.length) % screens.length);
            }}
            aria-label="Previous"
            className="hidden h-12 w-12 items-center justify-center rounded-full bg-white/10 text-white transition hover:bg-white/20 sm:flex sm:mr-6"
          >
            <ChevronLeft size={22} />
          </button>

          <motion.div
            key={current.id}
            initial={{ opacity: 0, scale: 0.94, y: 10 }}
            animate={{ opacity: 1, scale: 1, y: 0 }}
            exit={{ opacity: 0, scale: 0.96 }}
            transition={{ duration: 0.28, ease: [0.22, 1, 0.36, 1] }}
            onClick={(e) => e.stopPropagation()}
            className="flex max-h-[90vh] w-full max-w-4xl flex-col items-center gap-6 md:flex-row md:items-center md:justify-center"
          >
            <img
              src={current.src}
              alt={lang === 'so' ? current.titleSo : current.titleEn}
              className="max-h-[68vh] w-auto rounded-[1.8rem] border border-white/15 object-contain shadow-2xl md:max-h-[82vh]"
            />
            <div className="max-w-sm text-center text-white md:text-left">
              <span className="inline-block rounded-full bg-[var(--accent)]/20 px-3 py-1 text-xs font-semibold text-[#ff9b70]">
                {lang === 'so' ? current.tagSo : current.tagEn}
              </span>
              <h3 className="mt-3 text-xl font-semibold tracking-tight sm:text-2xl">
                {lang === 'so' ? current.titleSo : current.titleEn}
              </h3>
              <p className="mt-2 text-sm leading-relaxed text-white/75 sm:text-base">
                {lang === 'so' ? current.descSo : current.descEn}
              </p>
              <div className="mt-5 flex items-center justify-center gap-3 md:justify-start">
                <button
                  type="button"
                  onClick={() =>
                    onChange((activeIndex - 1 + screens.length) % screens.length)
                  }
                  className="flex h-10 w-10 items-center justify-center rounded-full bg-white/10 text-white hover:bg-white/20 sm:hidden"
                >
                  <ChevronLeft size={18} />
                </button>
                <span className="text-xs font-medium text-white/55">
                  {activeIndex + 1} / {screens.length}
                </span>
                <button
                  type="button"
                  onClick={() => onChange((activeIndex + 1) % screens.length)}
                  className="flex h-10 w-10 items-center justify-center rounded-full bg-white/10 text-white hover:bg-white/20 sm:hidden"
                >
                  <ChevronRight size={18} />
                </button>
              </div>
            </div>
          </motion.div>

          <button
            type="button"
            onClick={(e) => {
              e.stopPropagation();
              onChange((activeIndex + 1) % screens.length);
            }}
            aria-label="Next"
            className="hidden h-12 w-12 items-center justify-center rounded-full bg-white/10 text-white transition hover:bg-white/20 sm:flex sm:ml-6"
          >
            <ChevronRight size={22} />
          </button>
        </motion.div>
      )}
    </AnimatePresence>
  );
};
