import React from 'react';
import { Link } from 'react-router-dom';
import {
  ArrowRight,
  BarChart3,
  BookOpen,
  ClipboardCheck,
  Globe,
  Lightbulb,
  MessageSquareText,
  ShieldCheck,
  Smartphone,
  Target,
} from 'lucide-react';
import { Reveal } from '../components/Reveal';
import { StoreBadges } from '../components/StoreBadges';
import { SITE } from '../data/site';
import { useApp } from '../context/AppContext';

export const AboutPage: React.FC = () => {
  const { lang, t } = useApp();

  return (
    <div>
      {/* 1. EDITORIAL HERO (inspired by native-language mission storytelling) */}
      <section className="border-b border-[var(--border)]">
        <div className="mx-auto max-w-5xl px-4 pb-20 pt-16 text-center sm:px-6 sm:pt-24 lg:px-8 lg:pb-24">
          <Reveal>
            <p className="text-[12px] font-semibold uppercase tracking-[0.2em] text-[var(--accent)]">
              {t('Ku Saabsan Aqoonle', 'About Aqoonle')}
            </p>
            <h1 className="font-display mx-auto mt-4 max-w-4xl text-[46px] leading-[1.03] tracking-[-0.02em] sm:text-[64px] lg:text-[74px]">
              {lang === 'so' ? (
                <>
                  Waxbarasho <em className="italic text-[var(--accent)]">afdhaaf ah</em>{' '}
                  oo loo dhisay ardayda Soomaaliyeed.
                </>
              ) : (
                <>
                  Learning <em className="italic text-[var(--accent)]">reimagined</em>{' '}
                  for every Somali student.
                </>
              )}
            </h1>
            <p className="mx-auto mt-6 max-w-2xl text-[17px] leading-relaxed text-[var(--fg-secondary)] sm:text-[18px]">
              {t(
                'Aqoonle waxay hiigsanaysaa inay ardayda Soomaaliyeed siiso macallin dijitaal ah oo ay heli karaan marka ay u baahdaan — hal meel oo buugga, sharaxaadda, iyo imtixaanku ku kulmaan.',
                'Aqoonle gives Somali students a digital tutor available whenever they need one — uniting curriculum textbooks, grounded explanations, and exam practice in one place.'
              )}
            </p>
          </Reveal>
        </div>
      </section>

      {/* 2. MISSION PILLARS (3 clear editorial cards) */}
      <section className="border-b border-[var(--border)] bg-[var(--bg-elevated)] py-20 lg:py-24">
        <div className="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
          <Reveal className="max-w-2xl">
            <p className="text-[12px] font-semibold uppercase tracking-[0.18em] text-[var(--accent)]">
              {t('Maxaan u dhisnay?', 'Why We Built Aqoonle')}
            </p>
            <h2 className="font-display mt-2 text-[36px] leading-[1.06] sm:text-[48px]">
              {t('Saddex tiir oo waxbarasho.', 'Three pillars of clarity.')}
            </h2>
          </Reveal>

          <div className="mt-12 grid gap-6 md:grid-cols-3">
            {[
              {
                num: '01',
                icon: Globe,
                title: t('Luuqaddaada ku baro', 'Learn in your language'),
                body: t(
                  'Ardaygu wuxuu su’aashiisa ku weydiin karaa Af-Soomaali, English ama Carabi — wuxuuna helayaa sharaxaad fudud oo uu isla markiiba fahmo.',
                  'Ask in Somali, English, or Arabic and receive clear explanations without fighting language barriers first.'
                ),
              },
              {
                num: '02',
                icon: BookOpen,
                title: t('Manhajka rasmiga ah ku salaysan', 'Grounded in your curriculum'),
                body: t(
                  'Buugaagta Somaliland iyo Somalia Federal waa la kala saaray si jawaab kasta iyo imtixaan kasta ugu ekaado casharka ardayga.',
                  'Somaliland and Somalia Federal curricula are strictly separated so every answer matches the exact syllabus.'
                ),
              },
              {
                num: '03',
                icon: ClipboardCheck,
                title: t('Tababar & kalsooni imtixaan', 'Exam-ready confidence'),
                body: t(
                  'Tababarka imtixaannadii hore iyo su’aalaha AI-ga oo leh dhibco iyo dib-u-eegis degdeg ah ayaa ka caawiya ardayga inuu si kalsooni leh u diyaargaroobo.',
                  'Past national exams and custom timed quizzes with instant review help students enter exams with confidence.'
                ),
              },
            ].map((item, idx) => (
              <Reveal key={item.num} delay={idx * 0.07}>
                <div className="surface-subtle flex h-full flex-col rounded-[2rem] p-8">
                  <div className="flex items-center justify-between">
                    <span className="text-[12px] font-semibold tracking-widest text-[var(--fg-tertiary)]">
                      {item.num}
                    </span>
                    <item.icon size={20} className="text-[var(--accent)]" />
                  </div>
                  <h3 className="font-display mt-6 text-[28px] leading-tight">
                    {item.title}
                  </h3>
                  <p className="mt-3 text-[15px] leading-relaxed text-[var(--fg-secondary)]">
                    {item.body}
                  </p>
                </div>
              </Reveal>
            ))}
          </div>
        </div>
      </section>

      {/* 3. FOUNDER STORY (exact approved Somali narrative + faithful EN) */}
      <section className="mx-auto max-w-7xl px-4 py-20 sm:px-6 lg:px-8 lg:py-28">
        <div className="grid items-start gap-12 lg:grid-cols-12 lg:gap-16">
          <Reveal className="lg:col-span-5 lg:sticky lg:top-24">
            <div className="overflow-hidden rounded-[2.2rem] border border-[var(--border)] bg-[var(--bg-elevated)] shadow-[var(--shadow-soft)]">
              <img
                src={SITE.founderPhotoUrl}
                alt={SITE.founderName}
                className="aspect-[4/5] w-full object-cover object-top"
              />
            </div>
            <div className="surface-card mt-5 rounded-2xl p-5">
              <div className="text-[16px] font-bold text-[var(--fg)]">
                {t(SITE.founderName, SITE.founderNameEn)}
              </div>
              <div className="mt-0.5 text-[13px] font-medium text-[var(--accent)]">
                {t('Aasaasaha Aqoonle', 'Founder of Aqoonle')}
              </div>
              <div className="mt-4 flex flex-wrap gap-2">
                {[
                  'Form Four Student',
                  'ICT',
                  'Programming',
                  'Web & Systems',
                  'Social Media Agents',
                  'AI Engineering',
                ].map((skill) => (
                  <span
                    key={skill}
                    className="rounded-full border border-[var(--border)] bg-[var(--bg-grouped)] px-3 py-1 text-[11px] font-medium text-[var(--fg)]"
                  >
                    {skill}
                  </span>
                ))}
              </div>
            </div>
          </Reveal>

          <Reveal delay={0.08} className="space-y-7 lg:col-span-7">
            <div>
              <p className="text-[12px] font-semibold uppercase tracking-[0.18em] text-[var(--accent)]">
                {t('About Founder', 'About Founder')}
              </p>
              <h2 className="font-display mt-2 text-[40px] leading-[1.06] sm:text-[52px]">
                {t(SITE.founderName, SITE.founderNameEn)}
              </h2>
            </div>

            <p className="text-[17px] leading-[1.85] text-[var(--fg)] sm:text-[18px]">
              {t(
                'Aasaasaha Aqoonle waa arday dhigta fasalka Form Four, isla markaana xiise weyn u qaba tiknoolajiyadda. Wuxuu bartay ICT, wuxuuna ku shaqeeyaa ama ku tababartaa barnaamij-samaynta, dhisidda mareegaha iyo nidaamyada, samaynta social media agents, iyo AI engineering. Hore ayuu u sameeyey barnaamijyo iyo mashaariic tiknoolajiyadeed oo kala duwan.',
                'The founder of Aqoonle is a Form Four student with a deep passion for technology. He studied ICT and practices programming, building websites and software systems, creating social media agents, and AI engineering. He has previously built several software applications and technology projects.'
              )}
            </p>

            <blockquote className="border-l-2 border-[var(--accent)] py-1 pl-5">
              <p className="font-display text-[26px] italic leading-snug text-[var(--fg)] sm:text-[30px]">
                {t(
                  '“Fikradda Aqoonle waxay ka dhalatay waayo-aragnimo uu si dhow u arkay.”',
                  '“The idea for Aqoonle grew out of direct personal experience.”'
                )}
              </p>
            </blockquote>

            <p className="text-[17px] leading-[1.85] text-[var(--fg-secondary)] sm:text-[18px]">
              {t(
                'Markii uu ardayga ahaa, wuxuu arkay arday badan oo dugsiga ka maqnaada ama soo daaha, taas oo keenta inay seegaan casharro muhiim ah. Ardayda qaarkoodna waxay imtixaanka shahaadiga ah u galaan iyaga oo ka welwelsan casharrada iyo maaddooyinka aanay si fiican u fahmin.',
                'As a student, he saw many classmates miss school or arrive late, causing them to fall behind on important lessons. Many students enter their national exams anxious about lessons and subjects they never fully understood.'
              )}
            </p>

            <p className="text-[17px] leading-[1.85] text-[var(--fg-secondary)] sm:text-[18px]">
              {t(
                'Isaguna wuxuu la kulmay baahida loo qabo meel uu ardaygu ka heli karo buugaagta manhajka, casharrada uu seegay, iyo jawaabaha su’aalihiisa—hal meel gudaheed. Taasi waxay ku dhalisay fikradda Aqoonle: madal ardaygu buuggiisa ku akhrisan karo, su’aalo ka weydiin karo casharka, isla markaana heli karo sharaxaad ka caawisa inuu fahmo.',
                'He felt firsthand the need for a single place where a student could find official curriculum textbooks, catch up on missed lessons, and get clear answers to their questions. That inspired Aqoonle: a platform where students can read their book, ask questions about the lesson, and receive explanations that help them truly understand.'
              )}
            </p>

            {/* Himilada Aqoonle */}
            <div className="surface-card rounded-[2rem] p-7 sm:p-9">
              <div className="inline-flex h-11 w-11 items-center justify-center rounded-2xl bg-[var(--accent-soft)] text-[var(--accent)]">
                <Lightbulb size={20} />
              </div>
              <h3 className="font-display mt-4 text-[32px] leading-tight">
                {t('Himilada Aqoonle', 'Vision of Aqoonle')}
              </h3>
              <p className="mt-3 text-[16px] leading-[1.8] text-[var(--fg-secondary)]">
                {t(
                  'Aqoonle waxay hiigsanaysaa inay ardayda Soomaaliyeed siiso macallin dijitaal ah oo ay heli karaan marka ay u baahdaan. Ardaygu wuxuu casharka ka akhrisan karaa buuggiisa, isaga oo isla markaas weydiin kara su’aalo la xiriira waxa uu akhrinayo, heli kara sharaxaad, kuna tababaran kara imtixaannada.',
                  'Aqoonle aims to give Somali students a digital tutor available whenever they need one. A student can read directly from their textbook, ask questions about what they are studying, receive explanations, and practice for exams.'
                )}
              </p>
              <p className="mt-3 text-[16px] leading-[1.8] text-[var(--fg-secondary)]">
                {t(
                  'Saddex ilaa shan sano gudahood, Aqoonle waxay rajaynaysaa inay gaarto 200,000 oo arday, kana adeegto ardayda Soomaaliyeed meel kasta oo ay joogaan. Himiladu waa in Aqoonle noqoto madal waxbarasho oo ka caawisa ardayda inay helaan agabkooda manhajka, fahmaan casharrada, ku diyaar garoobaan imtixaannada, kuna tallaabsadaan mustaqbal wanaagsan.',
                  'Within three to five years, Aqoonle aims to reach 200,000 students and serve Somali learners wherever they are. The goal is to become an educational platform that helps students access their curriculum materials, understand lessons, prepare for exams, and build a brighter future.'
                )}
              </p>
            </div>
          </Reveal>
        </div>
      </section>

      {/* 4. WHAT AQOONLE OFFERS TODAY (structured overview grid) */}
      <section className="border-y border-[var(--border)] bg-[var(--bg-elevated)] py-20 lg:py-24">
        <div className="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
          <Reveal className="max-w-2xl">
            <p className="text-[12px] font-semibold uppercase tracking-[0.18em] text-[var(--accent)]">
              {t('Waxa Aqoonle Maanta Bixiso', 'What Aqoonle Offers Today')}
            </p>
            <h2 className="font-display mt-2 text-[36px] leading-[1.06] sm:text-[48px]">
              {t('Laga dhisay baahida dhabta ah.', 'Built around real student needs.')}
            </h2>
          </Reveal>

          <div className="mt-12 grid gap-5 sm:grid-cols-2 lg:grid-cols-4">
            {[
              {
                icon: MessageSquareText,
                title: t('AI Tutor & Visual Search', 'AI Tutor & Visual Search'),
                desc: t(
                  'Su’aalo qoraal ah, sawirro, iyo jaridda jaantuska buugga dhexdiisa.',
                  'Text questions, photos, and circle-to-ask directly over textbook pages.'
                ),
              },
              {
                icon: Smartphone,
                title: t('Class 7 – Form 4', 'Class 7 – Form 4'),
                desc: t(
                  'Waxbarasho lagu habeeyay fasalka iyo manhajka uu ardaygu dhigto.',
                  'Tailored lessons and resources for Class 7 through Form 4.'
                ),
              },
              {
                icon: ClipboardCheck,
                title: t('Imtixaanno & Tababar', 'Exams & Practice'),
                desc: t(
                  'Imtixaannadii hore (2021–2025) iyo kuwa AI ku diyaariyo.',
                  'Past national exams (2021–2025) plus custom AI-generated quizzes.'
                ),
              },
              {
                icon: ShieldCheck,
                title: t('Amni & Lacag-bixin Fudud', 'Safety & Local Payments'),
                desc: t(
                  '4-digit PIN lock, Export Data, iyo Zaad, eDahab, EVC Plus.',
                  '4-digit PIN lock, JSON data export, and Zaad, eDahab & EVC Plus.'
                ),
              },
            ].map((card, i) => (
              <Reveal key={card.title} delay={i * 0.06}>
                <div className="surface-subtle h-full rounded-[1.8rem] p-6">
                  <card.icon size={20} className="text-[var(--accent)]" />
                  <h3 className="mt-4 text-[17px] font-bold">{card.title}</h3>
                  <p className="mt-2 text-[14px] leading-relaxed text-[var(--fg-secondary)]">
                    {card.desc}
                  </p>
                </div>
              </Reveal>
            ))}
          </div>
        </div>
      </section>

      {/* 5. HOW SUCCESS IS MEASURED */}
      <section className="mx-auto max-w-7xl px-4 py-20 sm:px-6 lg:px-8 lg:py-24">
        <div className="grid gap-8 lg:grid-cols-12">
          <Reveal className="lg:col-span-7">
            <div className="surface-card flex h-full flex-col justify-center rounded-[2.2rem] p-8 sm:p-12">
              <div className="inline-flex h-11 w-11 items-center justify-center rounded-2xl bg-[var(--accent-soft)] text-[var(--accent)]">
                <BarChart3 size={20} />
              </div>
              <h2 className="font-display mt-5 text-[34px] leading-tight sm:text-[42px]">
                {t('Sida guusha loo cabbiri karo', 'How Success Is Measured')}
              </h2>
              <p className="mt-4 text-[16px] leading-[1.8] text-[var(--fg-secondary)]">
                {t(
                  'Guusha Aqoonle waxaa lagu qiimayn karaa inta arday ee adeegsanaysa, inta arday ee si joogto ah uga faa’iidaysata buugaagta iyo casharrada, iyo sida ay madashu uga caawiso fahamka maaddooyinka iyo diyaar-garowga imtixaannada.',
                  'Aqoonle’s success is measured by the number of students using the platform, how consistently they read textbooks and review lessons, and how effectively the app supports subject comprehension and exam readiness.'
                )}
              </p>
              <p className="mt-3 text-[14px] text-[var(--fg-tertiary)]">
                {t(
                  'Tirooyinka kale waa in la soo bandhigo marka xog dhab ah la helo.',
                  'Additional usage metrics will be shared transparently as real data is collected.'
                )}
              </p>
            </div>
          </Reveal>

          <Reveal delay={0.08} className="lg:col-span-5">
            <div className="surface-card flex h-full flex-col justify-between rounded-[2.2rem] p-8 sm:p-10">
              <div>
                <div className="flex items-center gap-2 text-[12px] font-semibold uppercase tracking-widest text-[var(--accent)]">
                  <Target size={15} />
                  {t('Hadafka 3–5 Sano', '3–5 Year Goal')}
                </div>
                <div className="font-display mt-3 text-[64px] leading-none text-[var(--fg)] sm:text-[76px]">
                  200,000
                </div>
                <div className="mt-2 text-[16px] font-medium text-[var(--fg-secondary)]">
                  {t(
                    'Arday Soomaaliyeed oo meel kasta jooga',
                    'Somali students served everywhere'
                  )}
                </div>
              </div>
              <div className="mt-8 flex flex-wrap gap-3">
                <Link
                  to="/investors"
                  className="inline-flex items-center gap-2 rounded-2xl bg-[var(--accent)] px-5 py-3 text-[14px] font-semibold text-white transition hover:opacity-92"
                >
                  {t('Arag qorshaha maalgashiga', 'Investor Overview')}
                  <ArrowRight size={15} />
                </Link>
              </div>
            </div>
          </Reveal>
        </div>
      </section>

      {/* 6. CLOSING CTA */}
      <section className="border-t border-[var(--border)] bg-[var(--bg-elevated)] py-20 text-center">
        <Reveal className="mx-auto max-w-2xl px-4 sm:px-6">
          <h2 className="font-display text-[38px] leading-tight sm:text-[50px]">
            {t('Ku soo biir Aqoonle maanta.', 'Start learning with Aqoonle.')}
          </h2>
          <p className="mt-3 text-[15px] text-[var(--fg-secondary)]">
            {t(
              'Hadda ku jira Google Play Testing · App Store dhawaan.',
              'Available on Google Play Testing · App Store coming soon.'
            )}
          </p>
          <div className="mt-7">
            <StoreBadges align="center" />
          </div>
        </Reveal>
      </section>
    </div>
  );
};
