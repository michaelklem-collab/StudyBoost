import { useId } from 'react';
import { BRAND } from '@tensile/core/brand.ts';
export const MARK = 'M26.67 12.20Q27.50 7.00 32.70 7.00L39.30 7.00Q44.50 7.00 43.67 12.20L42.28 20.90Q41.86 23.50 44.46 23.50L53.16 23.50Q58.36 23.50 57.53 28.70L56.47 35.30Q55.64 40.50 50.44 40.50L41.74 40.50Q39.14 40.50 38.72 43.10L37.33 51.80Q36.50 57.00 31.30 57.00L24.70 57.00Q19.50 57.00 20.33 51.80L21.72 43.10Q22.14 40.50 19.54 40.50L10.84 40.50Q5.64 40.50 6.47 35.30L7.53 28.70Q8.36 23.50 13.56 23.50L22.26 23.50Q24.86 23.50 25.28 20.90Z';
/** A plus sign leaning into its stride. */
export function Logo({ size = 32 }: { size?: number }) {
  const id = useId();
  return <svg width={size} height={size} viewBox="0 0 64 64" aria-hidden><defs><linearGradient id={id} x1="0" y1="0" x2="1" y2="0.25"><stop offset="0" stopColor="#ecca7a" /><stop offset=".26" stopColor="#cf8a42" /><stop offset=".5" stopColor="#a1517a" /><stop offset=".74" stopColor="#6c5cc4" /><stop offset="1" stopColor="#3f86ca" /></linearGradient></defs><path fill={`url(#${id})`} d={MARK} /></svg>;
}
/** The name as people see it. The plus carries the colours, so it stands on its own without the icon beside it. */
export const Wordmark = ({ className = 'text-xl' }: { className?: string }) => { const [, word, plus] = /^(.*?)(\+?)$/.exec(BRAND.name)!; return <span className={`${className} leading-none font-extrabold tracking-tight`} style={{ fontStretch: '125%' }}>{word}{plus && <span className="heat-text">{plus}</span>}</span>; };
