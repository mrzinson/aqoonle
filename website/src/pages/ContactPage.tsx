import React, { useState } from 'react';
import { Mail, MessageCircle, Send } from 'lucide-react';
import { Reveal } from '../components/Reveal';
import { StoreBadges } from '../components/StoreBadges';
import { SocialGlyph } from '../components/SocialIcons';
import { SITE } from '../data/site';
import { useApp } from '../context/AppContext';

export const ContactPage: React.FC = () => {
  const { t } = useApp();
  const [name, setName] = useState('');
  const [topic, setTopic] = useState('Investment');
  const [message, setMessage] = useState('');

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    const subject = `Aqoonle Inquiry — ${topic} (${name || 'Visitor'})`;
    const body = `Name: ${name || '-'}\nTopic: ${topic}\n\n${message}`;
    window.location.href = `mailto:${SITE.email}?subject=${encodeURIComponent(
      subject
    )}&body=${encodeURIComponent(body)}`;
  };

  return (
    <div className="mx-auto max-w-7xl px-4 py-16 sm:px-6 lg:px-8 lg:py-24">
      <Reveal className="max-w-2xl">
        <p className="text-[13px] font-semibold uppercase tracking-wider text-[var(--accent)]">
          {t('Xidhiidh', 'Contact')}
        </p>
        <h1 className="mt-3 text-[36px] font-bold leading-[1.08] tracking-[-0.03em] sm:text-[52px]">
          {t('Aan wada hadalno.', 'Let’s talk.')}
        </h1>
        <p className="mt-4 text-[17px] text-[var(--fg-secondary)]">
          {t(
            'Haddii aad tahay maalgashade, macallin, hay’ad waxbarasho, ama arday caawimo u baahan — fariin noo soo dir.',
            'Whether you are an investor, educator, partner organization, or student needing support — reach out anytime.'
          )}
        </p>
      </Reveal>

      <div className="mt-14 grid gap-10 lg:grid-cols-12">
        {/* Form */}
        <Reveal className="lg:col-span-7">
          <form
            onSubmit={handleSubmit}
            className="surface-card space-y-5 rounded-[2rem] p-7 sm:p-9"
          >
            <div>
              <label className="mb-1.5 block text-[13px] font-semibold text-[var(--fg-secondary)]">
                {t('Magacaaga', 'Your Name')}
              </label>
              <input
                type="text"
                required
                value={name}
                onChange={(e) => setName(e.target.value)}
                placeholder={t('Geli magacaaga', 'Enter your name')}
                className="w-full rounded-2xl border border-[var(--border-strong)] bg-[var(--bg)] px-4 py-3 text-[15px] text-[var(--fg)] outline-none transition focus:border-[var(--accent)]"
              />
            </div>

            <div>
              <label className="mb-1.5 block text-[13px] font-semibold text-[var(--fg-secondary)]">
                {t('Mawduuca', 'Topic')}
              </label>
              <select
                value={topic}
                onChange={(e) => setTopic(e.target.value)}
                className="w-full rounded-2xl border border-[var(--border-strong)] bg-[var(--bg)] px-4 py-3 text-[15px] text-[var(--fg)] outline-none transition focus:border-[var(--accent)]"
              >
                <option value="Investment">
                  {t('Maalgashi (Investment)', 'Investment')}
                </option>
                <option value="Partnership">
                  {t('Iskaashi Waxbarasho (Partnership)', 'Education Partnership')}
                </option>
                <option value="Support">
                  {t('Caawimo / Arday (Support)', 'Student Support')}
                </option>
                <option value="Press">
                  {t('Warbaahin & Xaflad (Media)', 'Media & Event')}
                </option>
              </select>
            </div>

            <div>
              <label className="mb-1.5 block text-[13px] font-semibold text-[var(--fg-secondary)]">
                {t('Fariintaada', 'Message')}
              </label>
              <textarea
                required
                rows={5}
                value={message}
                onChange={(e) => setMessage(e.target.value)}
                placeholder={t(
                  'Noo qor waxa aad jeceshahay inaan ka wada hadalno...',
                  'Tell us what you would like to discuss...'
                )}
                className="w-full resize-none rounded-2xl border border-[var(--border-strong)] bg-[var(--bg)] px-4 py-3 text-[15px] text-[var(--fg)] outline-none transition focus:border-[var(--accent)]"
              />
            </div>

            <button
              type="submit"
              className="inline-flex w-full min-h-[52px] items-center justify-center gap-2 rounded-2xl bg-[var(--accent)] px-6 py-3 text-[15px] font-semibold text-white transition hover:opacity-92 sm:w-auto"
            >
              <Send size={16} />
              {t('Dir Fariin', 'Send Message')}
            </button>
          </form>
        </Reveal>

        {/* Direct info */}
        <Reveal delay={0.08} className="space-y-6 lg:col-span-5">
          <div className="surface-card rounded-[2rem] p-7">
            <h2 className="text-[18px] font-bold">
              {t('Xidhiidh Toos ah', 'Direct Contact')}
            </h2>
            <div className="mt-5 space-y-4">
              <a
                href={SITE.whatsappUrl}
                target="_blank"
                rel="noreferrer"
                className="surface-subtle flex items-center gap-3.5 rounded-2xl p-4 transition hover:border-[var(--border-strong)]"
              >
                <MessageCircle size={20} className="text-[var(--accent)]" />
                <div>
                  <div className="text-[12px] text-[var(--fg-tertiary)]">
                    WhatsApp
                  </div>
                  <div className="text-[15px] font-semibold">
                    {SITE.whatsappDisplay}
                  </div>
                </div>
              </a>

              <a
                href={`mailto:${SITE.email}`}
                className="surface-subtle flex items-center gap-3.5 rounded-2xl p-4 transition hover:border-[var(--border-strong)]"
              >
                <Mail size={20} className="text-[var(--accent)]" />
                <div>
                  <div className="text-[12px] text-[var(--fg-tertiary)]">
                    Email
                  </div>
                  <div className="text-[15px] font-semibold">{SITE.email}</div>
                </div>
              </a>
            </div>
          </div>

          <div className="surface-card rounded-[2rem] p-7">
            <h2 className="text-[18px] font-bold">
              {t('Baraha Bulshada', 'Social Media')}
            </h2>
            <div className="mt-5 flex flex-wrap items-center gap-3">
              {SITE.socials.map((s) => (
                <a
                  key={s.id}
                  href={s.url}
                  target="_blank"
                  rel="noreferrer"
                  aria-label={`${s.name} (${s.handle})`}
                  title={`${s.name} · ${s.handle}`}
                  className="inline-flex h-11 w-11 items-center justify-center rounded-full border border-[var(--border)] bg-[var(--bg-grouped)] text-[var(--fg-secondary)] transition duration-200 hover:-translate-y-0.5 hover:border-[var(--border-strong)] hover:text-[var(--fg)]"
                >
                  <SocialGlyph id={s.id} className="h-[18px] w-[18px]" />
                </a>
              ))}
              <a
                href={SITE.whatsappUrl}
                target="_blank"
                rel="noreferrer"
                aria-label="WhatsApp"
                title={`WhatsApp · ${SITE.whatsappDisplay}`}
                className="inline-flex h-11 w-11 items-center justify-center rounded-full border border-[var(--border)] bg-[var(--bg-grouped)] text-[var(--fg-secondary)] transition duration-200 hover:-translate-y-0.5 hover:border-[var(--border-strong)] hover:text-[var(--fg)]"
              >
                <SocialGlyph id="whatsapp" className="h-[18px] w-[18px]" />
              </a>
            </div>
            <div className="mt-4 space-y-1.5 text-[13px] text-[var(--fg-secondary)]">
              {SITE.socials.map((s) => (
                <div key={s.id} className="flex items-center justify-between">
                  <span>{s.name}</span>
                  <span className="font-medium text-[var(--fg)]">{s.handle}</span>
                </div>
              ))}
            </div>
          </div>

          <div className="surface-subtle rounded-[2rem] p-7">
            <h2 className="text-[16px] font-bold">
              {t('Soo Dejiso App-ka', 'Download the App')}
            </h2>
            <div className="mt-4">
              <StoreBadges />
            </div>
          </div>
        </Reveal>
      </div>
    </div>
  );
};
