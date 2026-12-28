import React from 'react';
import { Link } from 'react-router-dom';
import { ArrowRight, FileText, ShieldCheck } from 'lucide-react';
import { Reveal } from '../components/Reveal';
import {
  PRIVACY_POLICY_EN,
  PRIVACY_POLICY_SO,
  TERMS_OF_USE_EN,
  TERMS_OF_USE_SO,
} from '../data/legal';
import { useApp } from '../context/AppContext';

interface LegalPageProps {
  docType: 'privacy' | 'terms';
}

export const LegalPage: React.FC<LegalPageProps> = ({ docType }) => {
  const { lang, setLang, t } = useApp();
  const isPrivacy = docType === 'privacy';
  const sections = isPrivacy
    ? lang === 'so'
      ? PRIVACY_POLICY_SO
      : PRIVACY_POLICY_EN
    : lang === 'so'
      ? TERMS_OF_USE_SO
      : TERMS_OF_USE_EN;

  const title = isPrivacy
    ? t('Siyaasadda Asturnaanta', 'Privacy Policy')
    : t('Shuruudaha Isticmaalka', 'Terms of Use');

  const effectiveDate = isPrivacy
    ? t('Taariikhda dhaqan-galka: 2026', 'Effective Date: 2026')
    : t('Taariikhda dhaqan-galka: 2026', 'Effective Date: 2026');

  const Icon = isPrivacy ? ShieldCheck : FileText;

  return (
    <div className="mx-auto max-w-7xl px-4 py-16 sm:px-6 lg:px-8 lg:py-24">
      <Reveal className="max-w-3xl">
        <div className="inline-flex items-center gap-2 rounded-full bg-[var(--accent-soft)] px-3.5 py-1.5 text-[12px] font-semibold text-[var(--accent)]">
          <Icon size={14} />
          <span>{t('Dukumenti Sharci ah', 'Legal Document')}</span>
        </div>

        <h1 className="font-display mt-4 text-[42px] leading-[1.05] tracking-[-0.02em] sm:text-[60px]">
          {title}
        </h1>
        <p className="mt-3 text-[15px] text-[var(--fg-secondary)]">
          {effectiveDate} · Aqoonle
        </p>

        {/* Quick language toggle inside document */}
        <div className="mt-6 inline-flex rounded-full border border-[var(--border)] bg-[var(--bg-elevated)] p-1">
          <button
            type="button"
            onClick={() => setLang('so')}
            className={`rounded-full px-4 py-1.5 text-[13px] font-semibold transition ${
              lang === 'so'
                ? 'bg-[var(--accent)] text-white'
                : 'text-[var(--fg-secondary)] hover:text-[var(--fg)]'
            }`}
          >
            Af-Soomaali
          </button>
          <button
            type="button"
            onClick={() => setLang('en')}
            className={`rounded-full px-4 py-1.5 text-[13px] font-semibold transition ${
              lang === 'en'
                ? 'bg-[var(--accent)] text-white'
                : 'text-[var(--fg-secondary)] hover:text-[var(--fg)]'
            }`}
          >
            English
          </button>
        </div>
      </Reveal>

      <div className="mt-12 grid gap-10 lg:grid-cols-12">
        {/* Sticky sidebar table of contents */}
        <aside className="hidden lg:col-span-4 lg:block">
          <div className="surface-subtle sticky top-24 rounded-[1.8rem] p-6">
            <div className="text-[12px] font-semibold uppercase tracking-wider text-[var(--fg-tertiary)]">
              {t('Qaybaha', 'Contents')}
            </div>
            <nav className="mt-4 space-y-1.5 text-[13px]">
              {sections.map((sec) => (
                <a
                  key={sec.id}
                  href={`#${sec.id}`}
                  className="block rounded-lg px-2.5 py-1.5 text-[var(--fg-secondary)] transition hover:bg-[var(--bg-elevated)] hover:text-[var(--fg)]"
                >
                  {sec.heading}
                </a>
              ))}
            </nav>
            <div className="mt-6 border-t border-[var(--border)] pt-5">
              <Link
                to={isPrivacy ? '/terms' : '/privacy'}
                className="inline-flex items-center gap-1.5 text-[13px] font-semibold text-[var(--accent)] hover:underline"
              >
                {isPrivacy
                  ? t('Eeg Shuruudaha Isticmaalka', 'View Terms of Use')
                  : t('Eeg Siyaasadda Asturnaanta', 'View Privacy Policy')}
                <ArrowRight size={14} />
              </Link>
            </div>
          </div>
        </aside>

        {/* Document body */}
        <div className="space-y-5 lg:col-span-8">
          {sections.map((sec, idx) => (
            <Reveal key={sec.id} delay={Math.min(idx * 0.02, 0.2)}>
              <section
                id={sec.id}
                className="surface-card scroll-mt-24 rounded-[1.8rem] p-6 sm:p-8"
              >
                <h2 className="text-[19px] font-bold tracking-tight text-[var(--accent)]">
                  {sec.heading}
                </h2>
                <div className="mt-3 space-y-3 text-[15px] leading-[1.8] text-[var(--fg-secondary)]">
                  {sec.paragraphs.map((p, pIdx) => (
                    <p key={pIdx} className="whitespace-pre-line">
                      {p}
                    </p>
                  ))}
                </div>
              </section>
            </Reveal>
          ))}

          <div className="pt-4 lg:hidden">
            <Link
              to={isPrivacy ? '/terms' : '/privacy'}
              className="inline-flex items-center gap-1.5 text-[14px] font-semibold text-[var(--accent)] hover:underline"
            >
              {isPrivacy
                ? t('Eeg Shuruudaha Isticmaalka', 'View Terms of Use')
                : t('Eeg Siyaasadda Asturnaanta', 'View Privacy Policy')}
              <ArrowRight size={15} />
            </Link>
          </div>
        </div>
      </div>
    </div>
  );
};
