import { useEffect, useState } from 'react';
import { ImageDown } from 'lucide-react';
import { Button, Spinner } from '../ui/kit.tsx';
import { toast } from '../ui/sheet.tsx';
import { drawCard, type CardArt } from '../lib/card.ts';
import { sharePicture } from '../lib/device.ts';

/** Shows the picture that would be shared, and hands it over when asked. */
export function Picture({ art, file, small }: { art: CardArt; file: string; small?: boolean }) {
  const [got, setGot] = useState<{ url: string; blob: Blob } | null>(null); const key = JSON.stringify(art);
  useEffect(() => { let on = true; let url = ''; drawCard(JSON.parse(key) as CardArt).then((blob) => { if (!on) return; url = URL.createObjectURL(blob); setGot({ url, blob }); }).catch(() => undefined); return () => { on = false; if (url) URL.revokeObjectURL(url); }; }, [key]);
  const send = async () => { if (!got) return; try { const r = await sharePicture(file, got.blob); if (r === 'saved') toast('Picture saved'); } catch (e) { toast((e as Error).message, { bad: true }); } };
  return <div className="grid justify-items-center gap-3">{got ? <img src={got.url} alt={`Picture to share: ${art.title}, ${art.stats.map((s) => `${s.value} ${s.label}`).join(', ')}`} width={1080} height={1350} className={`h-auto rounded-3xl shadow-lift ${small ? 'w-44' : 'w-full max-w-72'}`} /> : <div className={`grid aspect-[4/5] place-items-center rounded-3xl bg-well ${small ? 'w-44' : 'w-full max-w-72'}`}><Spinner /></div>}<Button icon={ImageDown} disabled={!got} onClick={() => void send()}>Share picture</Button></div>;
}
