import React from 'react';
import {
  ArrowRight,
  Check,
  Database,
  Layers,
  Mail,
  MessageCircle,
  Shield,
  Smartphone,
  Sparkles,
} from 'lucide-react';
import { Reveal } from '../components/Reveal';
import { PhoneMockup } from '../components/PhoneMockup';
import { AqoonleBrainSection } from '../components/AqoonleBrainSection';
import { SITE } from '../data/site';
import { useApp } from '../context/AppContext';

export const InvestorsPage: React.FC = () => {
  const { t } = useApp();

  const plans = [
    {
      name: 'Starter',
      price: '$0.50',
      period: t('/ 7 maalmood', '/ 7 days'),
      desc: t('AI Study Chat & sawirro degdeg ah', 'AI Study Chat & image questions'),
      features: [
        t('AI Study Chat + Sawirro', 'AI Study Chat + Images'),
        t('Jawaabo degdeg ah', 'Fast responses'),
        t('Shaqeeya 7 maalmood', 'Active for 7 days'),
      ],
    },
    {
      name: 'Plus',
      price: '$2.00',
      period: t('/ 30 maalmood', '/ 30 days'),
      featured: true,
      desc: t(
        'Chat + Ask Aqoonle (Buugaag & Imtixaanno)',
        'Chat + Ask Aqoonle (Books & Exams)'
      ),
      features: [
        t('AI Study Chat + Sawirro', 'AI Study Chat + Images'),
        t('Ask Aqoonle gudaha Books & Past Exams', 'Ask Aqoonle inside Books & Exams'),
        t('Shaqeeya 30 maalmood', 'Active for 30 days'),
      ],
    },
    {
      name: 'Pro',
      price: '$5.00',
      period: t('/ 30 maalmood', '/ 30 days'),
      desc: t('Model tayo sare leh + wax walba', 'Top-tier AI model + full access'),
      features: [
        t('Wax walba oo Plus ku jira', 'Everything in Plus'),
        t('AI tayo & caqli sare leh', 'Higher-reasoning AI model'),
        t('Mudnaanta koowaad (Priority)', 'Priority access'),
      ],
    },
  ];

  const roadmap = [
    {
      phase: t('Wajiga 1 · Hadda', 'Phase 1 · Current'),
      title: t('Google Play Launch & Dhammaystirka Manhajka', 'Google Play Launch & Content'),
      body: t(
        'App-ku hadda wuxuu ku jiraa Google Play Testing. Waxaan diiradda saaraynaa dhammaystirka buugaagta, imtixaannadii hore ee la xaqiijiyay, iyo ururinta jawaab-celinta ardayda ugu horreysa.',
        'The app is live in Google Play Testing. Focus is on completing textbook ingestion, verified past exams, and gathering feedback from early students.'
      ),
    },
    {
      phase: t('Wajiga 2 · Ballaadhin', 'Phase 2 · Expansion'),
      title: t('App Store (iOS) & Balladhinta Gobollada', 'iOS Launch & Regional Growth'),
      body: t(
        'Soo saaridda nuqulka iOS (App Store), ballaadhinta maaddooyinka iyo manhajka dowlad-goboleedyada Soomaaliya.',
        'Releasing on the Apple App Store and expanding curriculum coverage across Somaliland and Somalia Federal member states.'
      ),
    },
    {
      phase: t('Wajiga 3 · 3–5 Sano', 'Phase 3 · 3–5 Years'),
      title: t('Gaadhidda 200,000 oo Arday', 'Reaching 200,000 Students'),
      body: t(
        'Noqoshada madasha ugu horreysa ee waxbarasho dijitaal ah oo ardayda Soomaaliyeed meel kasta oo ay joogaan ku tiirsan yihiin.',
        'Becoming the leading digital study companion trusted by Somali students across the region and diaspora.'
      ),
    },
  ];

  return (
    <div className="mx-auto max-w-7xl px-4 py-16 sm:px-6 lg:px-8 lg:py-24">
      {/* Pitch Header */}
      <Reveal className="max-w-3xl">
        <p className="text-[13px] font-semibold uppercase tracking-wider text-[var(--accent)]">
          {t('Warbixinta Maalgashadayaasha', 'Investor Overview')}
        </p>
        <h1 className="mt-3 text-[36px] font-bold leading-[1.08] tracking-[-0.03em] sm:text-[54px]">
          {t(
            'Waxbarashada Soomaaliyeed oo loo dhisay xilliga AI.',
            'Somali education rebuilt for the AI era.'
          )}
        </h1>
        <p className="mt-5 text-[18px] leading-relaxed text-[var(--fg-secondary)]">
          {t(
            'Aqoonle waa madal diyaar ah oo xallinaysa dhibaato dhab ah: ardayda waaya casharrada, buugaagta manhajka oo kala firidhsan, iyo welwelka imtixaanka shahaadiga ah.',
            'Aqoonle is a working product solving a real everyday problem: missed lessons, scattered curriculum materials, and national exam anxiety.'
          )}
        </p>
      </Reveal>

      {/* Problem & Solution */}
      <div className="mt-14 grid gap-6 md:grid-cols-2">
        <Reveal>
          <div className="surface-card h-full rounded-[2rem] p-8 sm:p-10">
            <span className="text-[12px] font-semibold uppercase tracking-wider text-[var(--fg-tertiary)]">
              {t('Dhibaatada', 'The Problem')}
            </span>
            <h2 className="mt-3 text-[26px] font-bold tracking-tight">
              {t(
                'Casharro seega & diyaar-garow adag',
                'Missed lessons & exam stress'
              )}
            </h2>
            <p className="mt-3 text-[16px] leading-relaxed text-[var(--fg-secondary)]">
              {t(
                'Arday badan ayaa dugsiga ka maqnaada ama soo daaha, taasoo keenta inay seegaan casharro muhiim ah. Marka la gaadho imtixaanka shahaadiga ah, ardaygu ma haysto hal meel oo uu buuggiisa, sharaxaadda Af-Soomaaliga ah, iyo imtixaannadii hore ka helo.',
                'Many students miss school or arrive late, falling behind on key lessons. Ahead of national exams, there is no single, affordable place combining official textbooks, clear Somali explanations, and verified past exam practice.'
              )}
            </p>
          </div>
        </Reveal>

        <Reveal delay={0.08}>
          <div className="surface-card h-full rounded-[2rem] p-8 sm:p-10">
            <span className="text-[12px] font-semibold uppercase tracking-wider text-[var(--accent)]">
              {t('Xalka · Aqoonle', 'The Solution · Aqoonle')}
            </span>
            <h2 className="mt-3 text-[26px] font-bold tracking-tight">
              {t(
                'Akhri, Weydii, oo Ku Tababaro Hal App',
                'Read, Ask, and Practice in One App'
              )}
            </h2>
            <p className="mt-3 text-[16px] leading-relaxed text-[var(--fg-secondary)]">
              {t(
                'App kaliya oo isku xidhaya buugaagta rasmiga ah (offline ready), Ask Aqoonle visual search, AI Tutor ku salaysan manhajka (RAG), iyo imtixaannadii hore — iyadoo lagu kala saaray Somaliland iyo Somalia Federal.',
                'One native app combining offline-ready textbooks, Ask Aqoonle visual search, curriculum-grounded RAG tutoring, and past exams — strictly separated by Somaliland and Somalia Federal curricula.'
              )}
            </p>
          </div>
        </Reveal>
      </div>

      {/* Business Model */}
      <section className="mt-24">
        <Reveal className="max-w-2xl">
          <p className="text-[13px] font-semibold uppercase tracking-wider text-[var(--accent)]">
            {t('Qaab-Ganacsi (Business Model)', 'Business Model')}
          </p>
          <h2 className="mt-2 text-[30px] font-bold tracking-[-0.03em] sm:text-[40px]">
            {t(
              'Qiime macquul ah oo ku habboon ardayda.',
              'Accessible pricing tailored for local students.'
            )}
          </h2>
          <p className="mt-3 text-[16px] text-[var(--fg-secondary)]">
            {t(
              'Lacag-bixinta waxaa loo dhisay adeegyada maxalliga ah ee la yaqaan: Zaad, eDahab, iyo EVC Plus.',
              'Built around familiar local mobile money providers: Zaad, eDahab, and EVC Plus.'
            )}
          </p>
        </Reveal>

        <div className="mt-10 grid gap-6 lg:grid-cols-3">
          {plans.map((plan, idx) => (
            <Reveal key={plan.name} delay={idx * 0.07}>
              <div
                className={`flex h-full flex-col rounded-[2rem] p-7 ${
                  plan.featured
                    ? 'surface-card ring-2 ring-[var(--accent)]'
                    : 'surface-card'
                }`}
              >
                <div className="flex items-center justify-between">
                  <h3 className="text-[20px] font-bold">{plan.name}</h3>
                  {plan.featured && (
                    <span className="rounded-full bg-[var(--accent-soft)] px-2.5 py-1 text-[11px] font-semibold text-[var(--accent)]">
                      {t('Ugu caansan', 'Core Plan')}
                    </span>
                  )}
                </div>
                <div className="mt-4 flex items-baseline gap-1">
                  <span className="text-[40px] font-bold tracking-tight">
                    {plan.price}
                  </span>
                  <span className="text-[14px] text-[var(--fg-secondary)]">
                    {plan.period}
                  </span>
                </div>
                <p className="mt-2 text-[14px] text-[var(--fg-secondary)]">
                  {plan.desc}
                </p>
                <ul className="mt-6 space-y-2.5 text-[14px]">
                  {plan.features.map((f) => (
                    <li key={f} className="flex items-center gap-2.5">
                      <Check size={16} className="shrink-0 text-[var(--accent)]" />
                      <span>{f}</span>
                    </li>
                  ))}
                </ul>
              </div>
            </Reveal>
          ))}
        </div>
      </section>

      {/* Product Proof & Tech Stack */}
      <AqoonleBrainSection />

      <section className="mt-24 grid items-center gap-12 lg:grid-cols-12">
        <Reveal className="lg:col-span-5">
          <PhoneMockup
            src="/media/screens/screen-13.jpg"
            alt="Aqoonle billing plans"
            className="max-w-[270px]"
          />
        </Reveal>
        <Reveal delay={0.08} className="lg:col-span-7">
          <p className="text-[13px] font-semibold uppercase tracking-wider text-[var(--accent)]">
            {t('Dhismaha Farsamo', 'Technical Foundation')}
          </p>
          <h2 className="mt-2 text-[30px] font-bold tracking-[-0.03em] sm:text-[38px]">
            {t(
              'Nidaam diyaar u ah koritaanka.',
              'Modern stack engineered to scale.'
            )}
          </h2>
          <div className="mt-8 grid gap-4 sm:grid-cols-2">
            {[
              {
                icon: Smartphone,
                title: 'Flutter (iOS & Android)',
                desc: t('Hal codebase oo u eg app native ah', 'Single native-feeling codebase'),
              },
              {
                icon: Layers,
                title: 'FastAPI + Render',
                desc: t('API degdeg ah oo stateless ah', 'Async, stateless cloud API'),
              },
              {
                icon: Database,
                title: 'MySQL + Qdrant + R2',
                desc: t('Xog, vector search, iyo PDF-yo kala saaran', 'Separated data, vectors & PDFs'),
              },
              {
                icon: Sparkles,
                title: 'Gemini AI (RAG)',
                desc: t('Sharaxaad ku salaysan buugaagta manhajka', 'Textbook-grounded AI tutoring'),
              },
              {
                icon: Shield,
                title: 'Security & Privacy',
                desc: t('PIN lock, token auth, zero app secrets', 'PIN lock, token auth, zero client keys'),
              },
            ].map((item) => (
              <div
                key={item.title}
                className="surface-subtle rounded-2xl p-5"
              >
                <item.icon size={18} className="text-[var(--accent)]" />
                <div className="mt-2.5 text-[15px] font-semibold">
                  {item.title}
                </div>
                <div className="mt-1 text-[13px] text-[var(--fg-secondary)]">
                  {item.desc}
                </div>
              </div>
            ))}
          </div>
        </Reveal>
      </section>

      {/* Roadmap */}
      <section className="mt-24">
        <Reveal>
          <p className="text-[13px] font-semibold uppercase tracking-wider text-[var(--accent)]">
            {t('Khariidadda Horumarka', 'Roadmap')}
          </p>
          <h2 className="mt-2 text-[30px] font-bold tracking-[-0.03em] sm:text-[40px]">
            {t('Halka aan u soconno.', 'Where we are headed.')}
          </h2>
        </Reveal>
        <div className="mt-10 grid gap-6 md:grid-cols-3">
          {roadmap.map((r, idx) => (
            <Reveal key={r.phase} delay={idx * 0.08}>
              <div className="surface-card h-full rounded-[2rem] p-7">
                <span className="inline-block rounded-full bg-[var(--accent-soft)] px-3 py-1 text-[12px] font-semibold text-[var(--accent)]">
                  {r.phase}
                </span>
                <h3 className="mt-4 text-[19px] font-bold tracking-tight">
                  {r.title}
                </h3>
                <p className="mt-2.5 text-[14px] leading-relaxed text-[var(--fg-secondary)]">
                  {r.body}
                </p>
              </div>
            </Reveal>
          ))}
        </div>
      </section>

      {/* Transparency note */}
      <Reveal className="mt-16">
        <div className="surface-subtle rounded-[1.8rem] p-6 sm:p-8">
          <p className="text-[15px] leading-relaxed text-[var(--fg-secondary)]">
            <strong className="text-[var(--fg)]">
              {t('Daacadnimo & Xogta Dhabta ah: ', 'Transparency Note: ')}
            </strong>
            {t(
              'Hadafka muddada 3–5 sano waa in la gaaro 200,000 oo arday; tirooyinka kale ee isticmaalka iyo dakhliga waxaa lala wadaagi doonaa maalgashadayaasha marka xog dhab ah la helo.',
              'Our 3–5 year goal is to reach 200,000 students. Additional traction and revenue metrics will be shared transparently as verified production data grows.'
            )}
          </p>
        </div>
      </Reveal>

      {/* Direct Investor Contact CTA */}
      <Reveal className="mt-16">
        <div className="surface-card rounded-[2.2rem] px-6 py-12 text-center sm:px-12">
          <h2 className="text-[28px] font-bold tracking-tight sm:text-[38px]">
            {t('Ma rabtaa inaad wax badan ka ogaato?', 'Interested in partnering or investing?')}
          </h2>
          <p className="mx-auto mt-3 max-w-xl text-[16px] text-[var(--fg-secondary)]">
            {t(
              'La xidhiidh aasaasaha si aad u hesho live demo ama kulan gaar ah.',
              'Connect directly with the founder for a live walkthrough or pitch meeting.'
            )}
          </p>
          <div className="mt-7 flex flex-wrap justify-center gap-3">
            <a
              href={`${SITE.investorWhatsappUrl}?text=${encodeURIComponent(
                'Asc Xamze, waxaan xiisaynayaa inaan kala hadlo maalgashiga Aqoonle.'
              )}`}
              target="_blank"
              rel="noreferrer"
              className="inline-flex min-h-[50px] items-center gap-2 rounded-2xl bg-[var(--accent)] px-6 py-3 text-[15px] font-semibold text-white transition hover:opacity-92"
            >
              <MessageCircle size={18} />
              WhatsApp · {SITE.investorWhatsappDisplay}
              <ArrowRight size={15} />
            </a>
            <a
              href={`mailto:${SITE.investorEmail}?subject=Aqoonle%20Investor%20Inquiry`}
              className="inline-flex min-h-[50px] items-center gap-2 rounded-2xl border border-[var(--border-strong)] px-6 py-3 text-[15px] font-semibold text-[var(--fg)] transition hover:bg-[var(--bg-grouped)]"
            >
              <Mail size={18} />
              {SITE.investorEmail}
            </a>
          </div>
        </div>
      </Reveal>
    </div>
  );
};
