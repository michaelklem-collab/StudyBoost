import { useMemo } from 'react';
/** The shape of a route on a plain grid. No map tiles, so no location is sent anywhere. */
export function RouteMap({ pts, className }: { pts: readonly { lat: number; lon: number }[]; className?: string }) {
  const g = useMemo(() => {
    if (pts.length < 2) return null; const k = Math.cos((pts[0]!.lat * Math.PI) / 180); const xs = pts.map((p) => p.lon * k); const ys = pts.map((p) => -p.lat); const [x0, x1, y0, y1] = [Math.min(...xs), Math.max(...xs), Math.min(...ys), Math.max(...ys)]; const s = 300 / Math.max(x1 - x0, y1 - y0, 1e-5);
    const P = xs.map((x, i) => [(x - (x0 + x1) / 2) * s, (ys[i]! - (y0 + y1) / 2) * s] as const); const w = (x1 - x0) * s + 60; const h = (y1 - y0) * s + 60; const metres = 111_320 / s; const nice = [50, 100, 200, 500, 1000, 2000, 5000, 10_000, 20_000, 50_000].find((m) => m / metres > 40) ?? 100_000;
    return { d: P.map(([x, y], i) => `${i ? 'L' : 'M'}${x.toFixed(1)} ${y.toFixed(1)}`).join(''), a: P[0]!, b: P.at(-1)!, box: `${-w / 2} ${-h / 2} ${w} ${h}`, cell: nice / metres, nice };
  }, [pts]);
  if (!g) return <div className={className} />;
  return <div className={`relative bg-raise ${className ?? ''}`}><svg viewBox={g.box} className="h-full w-full" role="img" aria-label="Route shape, north up"><defs><pattern id="route-grid" width={g.cell} height={g.cell} patternUnits="userSpaceOnUse"><path d={`M${g.cell} 0H0V${g.cell}`} fill="none" stroke="var(--line)" strokeWidth="1" vectorEffect="non-scaling-stroke" /></pattern></defs><rect x="-2000" y="-2000" width="4000" height="4000" fill="url(#route-grid)" /><path d={g.d} fill="none" stroke="var(--train)" strokeWidth="4" strokeLinecap="round" strokeLinejoin="round" vectorEffect="non-scaling-stroke" /><circle cx={g.a[0]} cy={g.a[1]} r="6" fill="var(--card)" stroke="var(--ink)" strokeWidth="2.5" vectorEffect="non-scaling-stroke" /><circle cx={g.b[0]} cy={g.b[1]} r="6" fill="var(--ink)" /></svg><span className="absolute right-3 bottom-2 text-xs text-ink3">Grid: {g.nice >= 1000 ? `${g.nice / 1000} km` : `${g.nice} m`}</span></div>;
}
