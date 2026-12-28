import React from 'react';
import { Link } from 'react-router-dom';
import { AqoonleMark } from './AqoonleMark';
import { SocialGlyph } from './SocialIcons';
import { SITE } from '../data/site';
import { useApp } from '../context/AppContext';

export const Footer: React.FC = () => {
  const { t } = useApp();

  return (
    <footer className="relative overflow-hidden border-t border-[var(--border)] bg-[var(--bg-elevated)]">
      <div className="mx-auto max-w-7xl px-4 pt-16 sm:px-6 lg:px-8">
        <div className="grid gap-12 lg:grid-cols-12">
          {/* Left brand + tagline + circular social buttons */}
          <div className="lg:col-span-5">
            <Link to="/" className="inline-flex items-center gap-2.5">
              <AqoonleMark size={34} rounded="rounded-xl" />
              <span className="text-[20px] font-bold tracking-tight text-[var(--fg)]">
                Aqoonle
              </span>
            </Link>

            <p className="mt-4 max-w-sm text-[15px] leading-relaxed text-[var(--fg-secondary)]">
              <strong className="font-semibold text-[var(--fg)]">
                {t('Baro faham, ha baran xafid.', 'Learn to understand, not memorize.')}
              </strong>{' '}
              {t(
                'Macallinka dijitaalka ah ee ardayda Soomaaliyeed — buugaagta manhajka, AI sharaxaad bixiya, iyo tababarka imtixaannada.',
                'The digital tutor for Somali students — curriculum textbooks, grounded AI explanations, and exam practice.'
              )}
            </p>

            {/* Circular social icon buttons */}
            <div className="mt-6 flex flex-wrap items-center gap-2.5">
              {SITE.socials.map((s) => (
                <a
                  key={s.id}
                  href={s.url}
                  target="_blank"
                  rel="noreferrer"
                  aria-label={`${s.name} (${s.handle})`}
                  title={`${s.name} · ${s.handle}`}
                  className="inline-flex h-10 w-10 items-center justify-center rounded-full border border-[var(--border)] bg-[var(--bg-grouped)] text-[var(--fg-secondary)] transition duration-200 hover:-translate-y-0.5 hover:border-[var(--border-strong)] hover:text-[var(--fg)]"
                >
                  <SocialGlyph id={s.id} className="h-[17px] w-[17px]" />
                </a>
              ))}
              <a
                href={SITE.whatsappUrl}
                target="_blank"
                rel="noreferrer"
                aria-label="WhatsApp"
                title={`WhatsApp · ${SITE.whatsappDisplay}`}
                className="inline-flex h-10 w-10 items-center justify-center rounded-full border border-[var(--border)] bg-[var(--bg-grouped)] text-[var(--fg-secondary)] transition duration-200 hover:-translate-y-0.5 hover:border-[var(--border-strong)] hover:text-[var(--fg)]"
              >
                <SocialGlyph id="whatsapp" className="h-[17px] w-[17px]" />
              </a>
            </div>
          </div>

          {/* Right 3 link columns */}
          <div className="grid grid-cols-2 gap-8 sm:grid-cols-3 lg:col-span-7">
            <div>
              <h4 className="text-[14px] font-semibold text-[var(--fg)]">
                {t('Adeegga', 'Product')}
              </h4>
              <ul className="mt-4 space-y-3 text-[14px] text-[var(--fg-secondary)]">
                <li>
                  <Link to="/features" className="transition hover:text-[var(--fg)]">
                    {t('Adeegyada', 'Features')}
                  </Link>
                </li>
                <li>
                  <Link to="/gallery" className="transition hover:text-[var(--fg)]">
                    {t('Sawirrada', 'Gallery')}
                  </Link>
                </li>
                <li>
                  <a
                    href={SITE.playStoreUrl}
                    target="_blank"
                    rel="noreferrer"
                    className="transition hover:text-[var(--fg)]"
                  >
                    Google Play
                  </a>
                </li>
                <li>
                  <a
                    href={SITE.socials.find((s) => s.id === 'youtube')?.url}
                    target="_blank"
                    rel="noreferrer"
                    className="transition hover:text-[var(--fg)]"
                  >
                    YouTube
                  </a>
                </li>
              </ul>
            </div>

            <div>
              <h4 className="text-[14px] font-semibold text-[var(--fg)]">
                {t('Aqoonle', 'Company')}
              </h4>
              <ul className="mt-4 space-y-3 text-[14px] text-[var(--fg-secondary)]">
                <li>
                  <Link to="/about" className="transition hover:text-[var(--fg)]">
                    {t('Nagu Saabsan', 'About Us')}
                  </Link>
                </li>
                <li>
                  <Link to="/investors" className="transition hover:text-[var(--fg)]">
                    {t('Maalgashadayaasha', 'Investors')}
                  </Link>
                </li>
                <li>
                  <Link to="/contact" className="transition hover:text-[var(--fg)]">
                    {t('Xidhiidh', 'Contact')}
                  </Link>
                </li>
              </ul>
            </div>

            <div className="col-span-2 sm:col-span-1">
              <h4 className="text-[14px] font-semibold text-[var(--fg)]">
                {t('Sharci', 'Legal')}
              </h4>
              <ul className="mt-4 space-y-3 text-[14px] text-[var(--fg-secondary)]">
                <li>
                  <Link to="/privacy" className="transition hover:text-[var(--fg)]">
                    {t('Siyaasadda Asturnaanta', 'Privacy Policy')}
                  </Link>
                </li>
                <li>
                  <Link to="/terms" className="transition hover:text-[var(--fg)]">
                    {t('Shuruudaha Isticmaalka', 'Terms of Use')}
                  </Link>
                </li>
                <li>
                  <a
                    href={`mailto:${SITE.email}`}
                    className="transition hover:text-[var(--fg)]"
                  >
                    {SITE.email}
                  </a>
                </li>
              </ul>
            </div>
          </div>
        </div>

        {/* Bottom bar */}
        <div className="mt-14 flex flex-col items-start justify-between gap-3 border-t border-[var(--border)] pt-6 text-[13px] text-[var(--fg-tertiary)] sm:flex-row sm:items-center">
          <p>
            © {new Date().getFullYear()} Aqoonle.{' '}
            {t('Xuquuqda oo dhan way dhowran tahay.', 'All rights reserved.')}
          </p>
          <p>{t('Lagu dhisay Somaliland', 'Proudly built in Somaliland')}</p>
        </div>
      </div>

      {/* Subtle oversized cropped wordmark */}
      <div
        aria-hidden="true"
        className="pointer-events-none select-none overflow-hidden text-center font-bold leading-[0.76] tracking-[-0.055em] text-[var(--fg)]/[0.045] -mb-4 mt-6 text-[22vw] sm:text-[18vw] lg:text-[170px]"
      >
        Aqoonle
      </div>
    </footer>
  );
};
