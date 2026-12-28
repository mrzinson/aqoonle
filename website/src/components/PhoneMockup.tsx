import React, { useRef, useState } from 'react';
import { Volume2, VolumeX, Play, Pause } from 'lucide-react';
import { useApp } from '../context/AppContext';

interface PhoneMockupProps {
  src: string;
  alt: string;
  isVideo?: boolean;
  poster?: string;
  className?: string;
  onClick?: () => void;
}

export const PhoneMockup: React.FC<PhoneMockupProps> = ({
  src,
  alt,
  isVideo = false,
  poster,
  className = '',
  onClick,
}) => {
  const videoRef = useRef<HTMLVideoElement | null>(null);
  const [muted, setMuted] = useState(true);
  const [paused, setPaused] = useState(false);
  const { t } = useApp();

  const toggleMute = (e: React.MouseEvent) => {
    e.stopPropagation();
    const el = videoRef.current;
    if (!el) return;
    el.muted = !muted;
    setMuted(!muted);
  };

  const togglePlay = (e: React.MouseEvent) => {
    e.stopPropagation();
    const el = videoRef.current;
    if (!el) return;
    if (el.paused) {
      void el.play();
      setPaused(false);
    } else {
      el.pause();
      setPaused(true);
    }
  };

  return (
    <div
      onClick={onClick}
      className={`relative mx-auto rounded-[2.6rem] p-[10px] bg-[#17171b] shadow-[0_32px_80px_-28px_rgba(0,0,0,0.62)] ring-1 ring-white/15 ${
        onClick ? 'cursor-pointer' : ''
      } ${className}`}
    >
      {/* Subtle hardware notch pill */}
      <div className="pointer-events-none absolute left-1/2 top-[18px] z-20 h-[18px] w-[78px] -translate-x-1/2 rounded-full bg-black/90 ring-1 ring-white/10" />

      <div className="relative overflow-hidden rounded-[2rem] bg-black aspect-[9/19.5]">
        {isVideo ? (
          <>
            <video
              ref={videoRef}
              src={src}
              poster={poster}
              autoPlay
              loop
              muted
              playsInline
              preload="metadata"
              className="h-full w-full object-cover"
              aria-label={alt}
            />
            <div className="absolute inset-x-0 bottom-0 z-20 flex items-center justify-between bg-gradient-to-t from-black/70 via-black/25 to-transparent px-3.5 pb-3 pt-10">
              <span className="inline-flex items-center gap-1.5 rounded-full bg-black/55 px-2.5 py-1 text-[11px] font-medium text-white/95 backdrop-blur-md">
                <span className="h-1.5 w-1.5 rounded-full bg-[var(--accent)] animate-pulse" />
                {t('Demo dhab ah', 'Live Demo')}
              </span>
              <div className="flex items-center gap-1.5">
                <button
                  type="button"
                  onClick={togglePlay}
                  aria-label={paused ? 'Play demo' : 'Pause demo'}
                  className="flex h-8 w-8 items-center justify-center rounded-full bg-black/60 text-white backdrop-blur-md transition hover:bg-black/80"
                >
                  {paused ? <Play size={14} /> : <Pause size={14} />}
                </button>
                <button
                  type="button"
                  onClick={toggleMute}
                  aria-label={muted ? 'Unmute demo' : 'Mute demo'}
                  className="flex h-8 w-8 items-center justify-center rounded-full bg-black/60 text-white backdrop-blur-md transition hover:bg-black/80"
                >
                  {muted ? <VolumeX size={14} /> : <Volume2 size={14} />}
                </button>
              </div>
            </div>
          </>
        ) : (
          <img
            src={src}
            alt={alt}
            loading="lazy"
            className="h-full w-full object-cover object-top"
          />
        )}
      </div>
    </div>
  );
};
