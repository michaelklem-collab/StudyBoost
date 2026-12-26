import { useId } from 'react';
/** A steel bar drawn out until it necks: the shape a tensile test leaves behind. */
export function Logo({ size = 32 }: { size?: number }) {
  const id = useId();
  return <svg width={size} height={size} viewBox="0 0 64 64" aria-hidden><defs><linearGradient id={id} x1="0" y1="0" x2="1" y2="0.25"><stop offset="0" stopColor="#ecca7a" /><stop offset=".26" stopColor="#cf8a42" /><stop offset=".5" stopColor="#a1517a" /><stop offset=".74" stopColor="#6c5cc4" /><stop offset="1" stopColor="#3f86ca" /></linearGradient></defs><path fill={`url(#${id})`} d="M6 14a4 4 0 0 1 4-4h6a4 4 0 0 1 4 4v3.5c0 5 4.200 7.500 12 7.500s12-2.500 12-7.500V14a4 4 0 0 1 4-4h6a4 4 0 0 1 4 4v36a4 4 0 0 1-4 4h-6a4 4 0 0 1-4-4v-3.500c0-5-4.200-7.500-12-7.500s-12 2.500-12 7.500V50a4 4 0 0 1-4 4h-6a4 4 0 0 1-4-4Z" /></svg>;
}
