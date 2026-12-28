import React, { useEffect, useState } from 'react';
import { Link, NavLink, useLocation } from 'react-router-dom';
import { AnimatePresence, motion } from 'framer-motion';
import { Menu, Moon, Sun, X, Globe } from 'lucide-react';
import { AqoonleMark } from './AqoonleMark';
import { useApp } from '../context/AppContext';

const NAV_ITEMS = [
  { to: '/', so: 'Bogga Hore', en: 'Home' },
  { to: '/features', so: 'Adeegyada', en: 'Features' },
  { to: '/about', so: 'Nagu Saabsan', en: 'About' },
  { to: '/investors', so: 'Maalgashadayaasha', en: 'Investors' },
  { to: '/gallery', so: 'Sawirrada', en: 'Gallery' },
  { to: '/contact', so: 'Xidhiidh', en: 'Contact' },
];

export const Navbar: React.FC = () => {
  const { lang, toggleLang, theme, toggleTheme, t } = useApp();
  const [open, setOpen] = useState(false);
  const location = useLocation();

  useEffect(() => {
    setOpen(false);
  }, [location.pathname]);

  return (
    <header className="glass-nav sticky top-0 z-40">
      <div className="mx-auto flex h-16 max-w-7xl items-center justify-between px-4 sm:px-6 lg:px-8">
        <Link to="/" className="flex items-center gap-2.5">
          <AqoonleMark size={32} rounded="rounded-[10px]" />
          <span className="text-[17px] font-bold tracking-tight text-[var(--fg)]">
            Aqoonle
          </span>
        </Link>

        {/* Desktop navigation */}
        <nav className="hidden items-center gap-1 md:flex">
          {NAV_ITEMS.map((item) => (
            <NavLink
              key={item.to}
              to={item.to}
              end={item.to === '/'}
              className={({ isActive }) =>
                `rounded-full px-3.5 py-2 text-[14px] font-medium transition ${
                  isActive
                    ? 'bg-[var(--accent-soft)] text-[var(--accent)]'
                    : 'text-[var(--fg-secondary)] hover:text-[var(--fg)]'
                }`
              }
            >
              {lang === 'so' ? item.so : item.en}
            </NavLink>
          ))}
        </nav>

        {/* Actions */}
        <div className="flex items-center gap-2">
          <button
            type="button"
            onClick={toggleLang}
            aria-label="Toggle language"
            className="inline-flex h-9 items-center gap-1.5 rounded-full border border-[var(--border)] bg-[var(--bg-elevated)] px-3 text-[12px] font-semibold text-[var(--fg)] transition hover:border-[var(--border-strong)]"
          >
            <Globe size={14} className="text-[var(--accent)]" />
            <span>{lang === 'so' ? 'EN' : 'SO'}</span>
          </button>

          <button
            type="button"
            onClick={toggleTheme}
            aria-label="Toggle color theme"
            className="inline-flex h-9 w-9 items-center justify-center rounded-full border border-[var(--border)] bg-[var(--bg-elevated)] text-[var(--fg)] transition hover:border-[var(--border-strong)]"
          >
            {theme === 'dark' ? <Sun size={16} /> : <Moon size={16} />}
          </button>

          <Link
            to="/investors"
            className="hidden rounded-full bg-[var(--accent)] px-4 py-2 text-[13px] font-semibold text-white transition hover:opacity-92 lg:inline-flex"
          >
            {t('Maalgasho', 'Pitch & Invest')}
          </Link>

          <button
            type="button"
            onClick={() => setOpen((v) => !v)}
            aria-label="Toggle menu"
            className="inline-flex h-9 w-9 items-center justify-center rounded-full border border-[var(--border)] bg-[var(--bg-elevated)] text-[var(--fg)] md:hidden"
          >
            {open ? <X size={18} /> : <Menu size={18} />}
          </button>
        </div>
      </div>

      {/* Mobile menu */}
      <AnimatePresence>
        {open && (
          <motion.nav
            initial={{ opacity: 0, height: 0 }}
            animate={{ opacity: 1, height: 'auto' }}
            exit={{ opacity: 0, height: 0 }}
            transition={{ duration: 0.24, ease: [0.22, 1, 0.36, 1] }}
            className="overflow-hidden border-t border-[var(--border)] bg-[var(--bg-elevated)] md:hidden"
          >
            <div className="flex flex-col gap-1 px-4 py-4">
              {NAV_ITEMS.map((item) => (
                <NavLink
                  key={item.to}
                  to={item.to}
                  end={item.to === '/'}
                  className={({ isActive }) =>
                    `rounded-2xl px-4 py-3 text-[15px] font-medium transition ${
                      isActive
                        ? 'bg-[var(--accent-soft)] text-[var(--accent)]'
                        : 'text-[var(--fg)] hover:bg-[var(--bg-grouped)]'
                    }`
                  }
                >
                  {lang === 'so' ? item.so : item.en}
                </NavLink>
              ))}
            </div>
          </motion.nav>
        )}
      </AnimatePresence>
    </header>
  );
};
