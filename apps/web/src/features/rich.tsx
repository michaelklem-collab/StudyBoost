import type { ReactNode } from 'react';
const inline = (s: string): ReactNode[] => s.split(/(\*\*[^*]+\*\*|\*[^*\s][^*]*\*|`[^`]+`)/g).map((x, i) => (x.startsWith('**') && x.length > 4 ? <strong key={i} className="font-semibold text-ink">{x.slice(2, -2)}</strong> : x.startsWith('*') && x.endsWith('*') && x.length > 2 ? <em key={i}>{x.slice(1, -1)}</em> : x.startsWith('`') && x.length > 2 ? <code key={i}>{x.slice(1, -1)}</code> : x));
/** Just enough Markdown for coach replies. Everything is React text, so nothing in a reply can run. */
export function Rich({ text }: { text: string }) {
  const out: ReactNode[] = []; let list: { o: boolean; items: string[] } | null = null; let para: string[] = [];
  const flush = () => { if (para.length) out.push(<p key={out.length}>{inline(para.join(' '))}</p>); para = []; if (list) { const L = list.o ? 'ol' : 'ul'; out.push(<L key={out.length} className={`grid gap-1.5 pl-5 ${list.o ? 'list-decimal' : 'list-disc'} marker:text-ink3`}>{list.items.map((x, i) => <li key={i}>{inline(x)}</li>)}</L>); } list = null; };
  for (const raw of text.split('\n')) { const l = raw.trim(); const m = /^(?:([-*•])|(\d+)[.)])\s+(.*)/.exec(l); if (!l) { flush(); continue; } if (m) { const o = !!m[2]; if (para.length || (list && list.o !== o)) flush(); list ??= { o, items: [] }; list.items.push(m[3]!); continue; } if (/^#{1,6}\s/.test(l)) { flush(); out.push(<h3 key={out.length} className="mt-1">{inline(l.replace(/^#+\s/, ''))}</h3>); continue; } if (list) { list.items[list.items.length - 1] += ` ${l}`; continue; } para.push(l); }
  flush(); return <div className="grid gap-3 leading-relaxed">{out}</div>;
}
