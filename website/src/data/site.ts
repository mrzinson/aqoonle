export type SocialId = 'tiktok' | 'daahqaad' | 'youtube' | 'facebook';

export interface SocialLink {
  id: SocialId;
  name: string;
  handle: string;
  url: string;
}

export const SITE = {
  brand: 'Aqoonle',
  founderName: 'Xamze Maxamuud Cali (Zinson)',
  founderNameEn: 'Hamze Mohamuud Ali (Zinson)',
  email: 'aqoonlea@gmail.com',
  whatsappDisplay: '+252 65 911 9779',
  whatsappNumber: '252659119779',
  whatsappUrl: 'https://wa.me/252659119779',
  investorEmail: 'zinsonhamze@gmail.com',
  investorWhatsappDisplay: '+252 63 793 0329',
  investorWhatsappUrl: 'https://wa.me/252637930329',
  playStoreUrl: 'https://play.google.com/store/apps/details?id=com.zinson.aqoonle',
  appStoreUrl: '', // Coming soon
  demoVideoUrl: '/media/aqoonle-demo.mp4',
  founderPhotoUrl: '/media/founder.jpg',
  logoLightUrl: '/media/logo-light.png',
  logoDarkUrl: '/media/logo-dark.png',
  socials: [
    {
      id: 'tiktok',
      name: 'TikTok',
      handle: '@aqoonle.ai',
      url: 'https://www.tiktok.com/@aqoonle.ai',
    },
    {
      id: 'daahqaad',
      name: 'Daahqaad',
      handle: '@aqoonle_ai',
      url: 'https://daahqaad.com/@aqoonle_ai',
    },
    {
      id: 'youtube',
      name: 'YouTube',
      handle: '@aqoonle',
      url: 'https://www.youtube.com/@aqoonle',
    },
    {
      id: 'facebook',
      name: 'Facebook',
      handle: 'Aqoonle',
      url: 'https://www.facebook.com/share/1AFS5AY9Gv/',
    },
  ] as readonly SocialLink[],
} as const;
