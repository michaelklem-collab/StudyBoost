import { UserRound } from 'lucide-react';
import { cx } from './kit.tsx';

const HUES = ['train', 'fuel', 'recover', 'sun', 'habit', 'water'] as const;
/** The same person always gets the same colour, worked out from their id or name. */
const hueOf = (key: string) => { let n = 7; for (const c of key) n = (n * 31 + c.charCodeAt(0)) >>> 0; return HUES[n % HUES.length]!; };
export function Avatar({ name, photo, id, size = 40, className }: { name: string; photo?: string | undefined; id?: string; size?: number; className?: string }) {
  const box = cx('grid shrink-0 place-items-center overflow-hidden rounded-full font-semibold text-black', className); const style = { width: size, height: size, fontSize: size * 0.42 };
  if (photo) return <img src={photo} alt="" width={size} height={size} className={cx(box, 'object-cover')} style={style} />;
  return <span aria-hidden className={box} style={{ ...style, background: `var(--${hueOf(id ?? name)})` }}>{[...name.trim()][0]?.toUpperCase() ?? <UserRound size={size * 0.5} />}</span>;
}
