import { BRAND } from '../brand.ts';
import type { ActivityType } from '../model/enums.ts';
import type { Activity } from '../model/records.ts';
import { toDay } from '../model/dates.ts';
import { encodeLine, haversine, simplify, summarise, type Fix } from '../body/geo.ts';
import { decodeFit } from './fit.ts';

const attr = (tag: string, name: string) => new RegExp(`\\b${name}\\s*=\\s*["']([^"']*)["']`).exec(tag)?.[1];
const child = (xml: string, name: string) => new RegExp(`<(?:[\\w-]+:)?${name}(?:\\s[^>]*)?>\\s*([^<]*?)\\s*</`).exec(xml)?.[1];
const text = (s?: string) => s?.replace(/^<!\[CDATA\[|\]\]>$/g, '').replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&quot;/g, '"').replace(/&#39;|&apos;/g, '\'').replace(/&amp;/g, '&');

const typeFrom = (s = ''): ActivityType => { const t = s.toLowerCase(); return /run|jog/.test(t) || t === '9' ? 'run' : /walk/.test(t) || t === '10' ? 'walk' : /hik|trek|mountaineer/.test(t) || t === '4' ? 'hike' : /cycl|bik|ride/.test(t) || t === '1' ? 'ride' : /swim/.test(t) ? 'swim' : /row|paddl/.test(t) ? 'row' : /ellip/.test(t) ? 'elliptical' : /stair/.test(t) ? 'stairs' : /yoga|pilates/.test(t) ? 'yoga' : /soccer|football|tennis|basket|hockey|sport/.test(t) ? 'sport' : 'other'; };

export function parseGpx(xml: string): { name?: string; type: ActivityType; fixes: Fix[] } {
  const fixes: Fix[] = [];
  const re = /<trkpt\b([^>]*)>([\s\S]*?)<\/trkpt>/g;
  for (let m = re.exec(xml); m; m = re.exec(xml)) {
    const lat = Number(attr(m[1]!, 'lat')); const lon = Number(attr(m[1]!, 'lon')); const t = Date.parse(child(m[2]!, 'time') ?? '');
    if (!Number.isFinite(lat) || !Number.isFinite(lon)) continue;
    const alt = Number(child(m[2]!, 'ele') ?? NaN); const hr = Number(child(m[2]!, 'hr') ?? NaN);
    fixes.push({ lat, lon, t, ...(Number.isFinite(alt) ? { alt } : {}), ...(hr > 0 ? { hr } : {}) });
  }
  const trk = /<trk>([\s\S]*?)(?:<trkseg|$)/.exec(xml)?.[1] ?? '';
  return { name: text(child(trk, 'name')), type: typeFrom(child(trk, 'type')), fixes };
}

export function parseTcx(xml: string): { type: ActivityType; fixes: Fix[]; m?: number; sec?: number; kcal?: number; start?: number } {
  const fixes: Fix[] = [];
  const re = /<Trackpoint>([\s\S]*?)<\/Trackpoint>/g;
  let last: number | undefined;
  for (let m = re.exec(xml); m; m = re.exec(xml)) {
    const p = m[1]!; const t = Date.parse(child(p, 'Time') ?? ''); const lat = Number(child(p, 'LatitudeDegrees') ?? NaN); const lon = Number(child(p, 'LongitudeDegrees') ?? NaN);
    const hr = Number(/<HeartRateBpm[^>]*>\s*<Value>(\d+)/.exec(p)?.[1] ?? NaN); const alt = Number(child(p, 'AltitudeMeters') ?? NaN); const d = Number(child(p, 'DistanceMeters') ?? NaN);
    if (Number.isFinite(d)) last = d;
    if (Number.isFinite(lat) && Number.isFinite(lon)) fixes.push({ lat, lon, t, ...(Number.isFinite(alt) ? { alt } : {}), ...(hr > 0 ? { hr } : {}) });
  }
  const laps = [...xml.matchAll(/<Lap\b[^>]*StartTime="([^"]+)"[^>]*>([\s\S]*?)(?=<Track>|<\/Lap>)/g)];
  const sum = (k: string) => laps.reduce((n, l) => n + (Number(child(l[2]!, k)) || 0), 0);
  return { type: typeFrom(/<Activity\b[^>]*Sport="([^"]+)"/.exec(xml)?.[1]), fixes, m: sum('DistanceMeters') || last, sec: sum('TotalTimeSeconds') || undefined, kcal: sum('Calories') || undefined, start: laps[0] ? Date.parse(laps[0][1]!) : undefined };
}

const clean = (n: number | undefined, max: number) => (n && Number.isFinite(n) ? Math.min(max, Math.max(0, Math.round(n))) : undefined);

/** Turns GPS points and totals into an activity record small enough to sync. */
export function toActivity(o: { type: ActivityType; name?: string; fixes: readonly Fix[]; startedAt?: number; sec?: number; movingSec?: number; m?: number; up?: number; avgHr?: number; maxHr?: number; kcal?: number; source: string; ext?: string }): Activity {
  const timed = o.fixes.filter((f) => Number.isFinite(f.t));
  const s = summarise(timed);
  const startedAt = o.startedAt ?? timed[0]?.t;
  if (!startedAt || !Number.isFinite(startedAt)) throw new Error('This file has no times in it, so it can’t be placed in your history. A recorded activity will work; a planned route won’t.');
  const line = simplify(timed, 900);
  const has = <K extends keyof Fix>(k: K) => line.length > 1 && line.filter((f) => typeof f[k] === 'number').length > line.length * 0.5;
  return {
    type: o.type, ...(o.name ? { name: o.name.slice(0, 100) } : {}), day: toDay(new Date(startedAt)), startedAt: Math.round(startedAt), sec: Math.max(0, Math.round(o.sec ?? s.sec)), movingSec: clean(o.movingSec, 1_000_000) ?? (s.movingSec || Math.round(o.sec ?? 0)),
    ...(o.m || s.m ? { m: Math.round(o.m ?? s.m) } : {}), ...(clean(o.up ?? s.up, 30_000) !== undefined ? { up: clean(o.up ?? s.up, 30_000) } : {}),
    ...(clean(o.avgHr ?? s.avgHr, 260) ? { avgHr: clean(o.avgHr ?? s.avgHr, 260), maxHr: clean(o.maxHr ?? s.maxHr ?? o.avgHr, 260) } : {}), ...(clean(o.kcal, 30_000) ? { kcal: clean(o.kcal, 30_000) } : {}),
    ...(line.length > 1 && haversine(line[0]!, line.at(-1)!) + s.m > 20 ? { line: encodeLine(line), at: line.map((f) => Math.round((f.t - timed[0]!.t) / 1000)), ...(has('alt') ? { alt: line.map((f) => Math.round(f.alt ?? 0)) } : {}), ...(has('hr') ? { hr: line.map((f) => Math.round(f.hr ?? 0)) } : {}) } : {}),
    source: o.source, ...(o.ext ? { ext: o.ext.slice(0, 120) } : {}),
  };
}

/** Reads a GPX, TCX or FIT file, going by its contents rather than its name. */
export function importTrack(bytes: Uint8Array): Activity {
  if (bytes.length > 12 && String.fromCharCode(...bytes.subarray(8, 12)) === '.FIT') {
    const f = decodeFit(bytes);
    return toActivity({ ...f, source: 'fit', ext: `fit:${f.startedAt}` });
  }
  const xml = new TextDecoder().decode(bytes);
  if (/<gpx\b/i.test(xml.slice(0, 2000))) { const g = parseGpx(xml); if (g.fixes.length < 2) throw new Error('This GPX file has no track points in it.'); return toActivity({ ...g, source: 'gpx', ext: `gpx:${g.fixes[0]!.t}` }); }
  if (/<TrainingCenterDatabase\b/i.test(xml.slice(0, 2000))) { const t = parseTcx(xml); return toActivity({ ...t, startedAt: t.start ?? t.fixes[0]?.t, source: 'tcx', ext: `tcx:${t.start}` }); }
  throw new Error('That file type isn’t supported. Use a .fit, .gpx or .tcx file.');
}

/** Writes an activity with a route back out as GPX. */
export function toGpx(a: Activity, pts: readonly { lat: number; lon: number }[]): string {
  const esc = (s: string) => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
  const body = pts.map((p, i) => `<trkpt lat="${p.lat}" lon="${p.lon}">${a.alt?.[i] !== undefined ? `<ele>${a.alt[i]}</ele>` : ''}<time>${new Date(a.startedAt + (a.at?.[i] ?? 0) * 1000).toISOString()}</time>${a.hr?.[i] ? `<extensions><gpxtpx:TrackPointExtension><gpxtpx:hr>${a.hr[i]}</gpxtpx:hr></gpxtpx:TrackPointExtension></extensions>` : ''}</trkpt>`).join('');
  return `<?xml version="1.0" encoding="UTF-8"?>\n<gpx version="1.1" creator="${BRAND.name}" xmlns="http://www.topografix.com/GPX/1/1" xmlns:gpxtpx="http://www.garmin.com/xmlschemas/TrackPointExtension/v1"><trk><name>${esc(a.name ?? a.type)}</name><type>${a.type}</type><trkseg>${body}</trkseg></trk></gpx>`;
}
