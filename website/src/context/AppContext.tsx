import React, { createContext, useContext, useEffect, useState } from 'react';

export type Lang = 'so' | 'en';
export type Theme = 'light' | 'dark';

interface AppContextValue {
  lang: Lang;
  setLang: (l: Lang) => void;
  toggleLang: () => void;
  theme: Theme;
  toggleTheme: () => void;
  t: (so: string, en: string) => string;
}

const AppContext = createContext<AppContextValue | null>(null);

export const AppProvider: React.FC<{ children: React.ReactNode }> = ({
  children,
}) => {
  const [lang, setLangState] = useState<Lang>(() => {
    const saved = localStorage.getItem('aqoonle_lang');
    return saved === 'en' ? 'en' : 'so';
  });

  const [theme, setTheme] = useState<Theme>(() => {
    const saved = localStorage.getItem('aqoonle_theme');
    if (saved === 'light' || saved === 'dark') return saved;
    return 'dark'; // Default to dark for launch event / projector elegance
  });

  useEffect(() => {
    const root = document.documentElement;
    if (theme === 'dark') root.classList.add('dark');
    else root.classList.remove('dark');
    localStorage.setItem('aqoonle_theme', theme);
  }, [theme]);

  useEffect(() => {
    document.documentElement.lang = lang;
    localStorage.setItem('aqoonle_lang', lang);
  }, [lang]);

  const setLang = (l: Lang) => setLangState(l);
  const toggleLang = () => setLangState((prev) => (prev === 'so' ? 'en' : 'so'));
  const toggleTheme = () =>
    setTheme((prev) => (prev === 'dark' ? 'light' : 'dark'));
  const t = (so: string, en: string) => (lang === 'so' ? so : en);

  return (
    <AppContext.Provider
      value={{ lang, setLang, toggleLang, theme, toggleTheme, t }}
    >
      {children}
    </AppContext.Provider>
  );
};

export function useApp() {
  const ctx = useContext(AppContext);
  if (!ctx) throw new Error('useApp must be used inside AppProvider');
  return ctx;
}
