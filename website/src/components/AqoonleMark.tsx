import React from 'react';
import { SITE } from '../data/site';
import { useApp } from '../context/AppContext';

export const AqoonleMark: React.FC<{ size?: number; rounded?: string }> = ({
  size = 34,
  rounded = 'rounded-xl',
}) => {
  const { theme } = useApp();
  return (
    <img
      src={theme === 'dark' ? SITE.logoDarkUrl : SITE.logoLightUrl}
      alt="Aqoonle"
      width={size}
      height={size}
      className={`${rounded} object-cover shrink-0 border border-[var(--border)]`}
      style={{ width: size, height: size }}
    />
  );
};
