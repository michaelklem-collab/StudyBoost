import { readFileSync } from 'node:fs';
import { describe, expect, it } from 'vitest';
import { acceptFix, activeEnergy, climb, decodeLine, encodeLine, exerciseById, generateProgram, haversine, parseHeartRate, programEvents, simplify, splits, timeInZones, toIcs, zoneOf, zonesFor } from '../src/index.ts';
import { parseCsv, toCsv } from '../src/import/csv.ts';
import { importStrength, readDate } from '../src/import/strength.ts';
import { KNOWN, matchExercise } from '../src/import/match.ts';
import { importTrack, parseGpx, toGpx } from '../src/import/tracks.ts';
import { healthReader } from '../src/import/health.ts';

describe('CSV', () => {
  it('reads quotes, line breaks and other separators', () => {
    expect(parseCsv('a,b\n"x, ""y""","1\n2"\r\n3,4')).toEqual([{ a: 'x, "y"', b: '1\n2' }, { a: '3', b: '4' }]);
    expect(parseCsv('\uFEFFName;Kg\nSquat;82,5')).toEqual([{ name: 'Squat', kg: '82,5' }]);
  });
  it('writes values that a spreadsheet will not run', () => {
    expect(toCsv([{ a: '=1+1', b: 'x,"y"', c: -5 }])).toBe('a,b,c\r\n\'=1+1,"x,""y""",-5');
  });
});

describe('Strong and Hevy', () => {
  it('knows every exercise in its name table', () => { for (const id of Object.values(KNOWN)) expect(exerciseById(id), id).toBeTruthy(); });
  it('matches other apps’ names, and leaves unclear ones alone', () => {
    for (const [name, id] of [['Squat (Barbell)', 'back-squat'], ['Incline Bench Press (Dumbbell)', 'incline-dumbbell-press'], ['Bicep Curl (Cable)', 'cable-curl'], ['Hammer Curl (Dumbbell)', 'hammer-curl'], ['Preacher Curl (Barbell)', 'preacher-curl'], ['Kettlebell Swing', 'kettlebell-swing'], ['Russian Twist', 'russian-twist'], ['Goblet Squat', 'goblet-squat'], ['Pull Up (Weighted)', 'pull-up']] as const) expect(matchExercise(name)?.id, name).toBe(id);
    for (const name of ['Jefferson Curl Variation X', 'Some Weird Machine', '']) expect(matchExercise(name), name).toBeUndefined();
  });
  it('imports a Hevy export', () => {
    const csv = `"title","start_time","end_time","description","exercise_title","superset_id","exercise_notes","set_index","set_type","weight_kg","reps","distance_km","duration_seconds","rpe"
"Push","15 Mar 2024, 18:05","15 Mar 2024, 19:02","Good one","Bench Press (Barbell)",,"",0,"warmup",40,10,,,
"Push","15 Mar 2024, 18:05","15 Mar 2024, 19:02","Good one","Bench Press (Barbell)",,"",1,"normal",80,8,,,8
"Push","15 Mar 2024, 18:05","15 Mar 2024, 19:02","Good one","Plank",0,"",0,"normal",,,,60,
"Push","15 Mar 2024, 18:05","15 Mar 2024, 19:02","Good one","Zercher Yoke Hold",,"",0,"normal",100,5,,,`;
    const r = importStrength(csv);
    expect(r).toMatchObject({ app: 'Hevy', sets: 4, matched: 2, skipped: 0 });
    expect(r.workouts).toHaveLength(1);
    expect(r.workouts[0]).toMatchObject({ name: 'Push', day: '2024-03-15', note: 'Good one' });
    expect((r.workouts[0]!.endedAt! - r.workouts[0]!.startedAt) / 60_000).toBe(57);
    expect(r.workouts[0]!.exercises[0]).toMatchObject({ ex: 'bench-press', sets: [{ kind: 'warmup', kg: 40 }, { kind: 'work', kg: 80, reps: 8, rir: 2 }] });
    expect(r.workouts[0]!.exercises[1]!.sets[0]).toMatchObject({ sec: 60 });
    expect(Object.values(r.custom)).toMatchObject([{ name: 'Zercher Yoke Hold' }]);
  });
  it('imports both Strong formats, in pounds or kilograms', () => {
    const a = 'Date,Workout Name,Duration,Exercise Name,Set Order,Weight,Reps,Distance,Seconds,Notes,Workout Notes,RPE\n2024-03-15 18:05:11,"Leg day",1h 5m,"Squat (Barbell)",W,135,5,0,0,"","",\n2024-03-15 18:05:11,"Leg day",1h 5m,"Squat (Barbell)",1,225,5,0,0,"","",\n2024-03-15 18:05:11,"Leg day",1h 5m,"Squat (Barbell)",Rest Timer,,,,120,"","",';
    const lb = importStrength(a, { lb: true });
    expect(lb.workouts[0]!.exercises[0]!.sets).toMatchObject([{ kind: 'warmup' }, { kind: 'work', kg: 102.06, reps: 5 }]);
    expect(lb.workouts[0]!.endedAt! - lb.workouts[0]!.startedAt).toBe(65 * 60_000);
    const b = 'Workout #;Date;Workout Name;Duration (sec);Exercise Name;Set Order;Weight (kg);Reps;RPE;Distance (meters);Seconds;Notes;Workout Notes\n1;2024-03-15 18:05:11;Legs;3900;Squat (Barbell);1;100;5;;;;;';
    expect(importStrength(b, { lb: true }).workouts[0]!.exercises[0]!.sets[0]).toMatchObject({ kg: 100, reps: 5 });
  });
  it('explains itself when the file is something else', () => { expect(() => importStrength('a,b\n1,2')).toThrow(/Strong or Hevy/); expect(readDate('nonsense')).toBeUndefined(); });
});

describe('activity files', () => {
  it('reads a FIT file written by Garmin’s own encoder', () => {
    const a = importTrack(new Uint8Array(readFileSync(new URL('./fixtures/run.fit', import.meta.url))));
    expect(a).toMatchObject({ type: 'run', sec: 90, movingSec: 78, m: 270, up: 33, avgHr: 131, maxHr: 140, kcal: 140, source: 'fit' });
    const pts = decodeLine(a.line!);
    expect(pts).toHaveLength(91);
    expect(pts[0]!.lat).toBeCloseTo(51.5, 4);
    expect(haversine(pts[0]!, pts.at(-1)!)).toBeGreaterThan(265);
  });
  it('survives damaged files without hanging', () => {
    const good = new Uint8Array(readFileSync(new URL('./fixtures/run.fit', import.meta.url)));
    for (const cut of [12, 13, 20, 60, 200, 900]) { try { importTrack(good.slice(0, cut)); } catch (e) { expect(e).toBeInstanceOf(Error); } }
    for (let i = 0; i < 300; i++) { const bad = good.slice(); for (let j = 0; j < 6; j++) bad[14 + Math.floor(((i * 7919 + j * 104_729) % (good.length - 14)))] = (i * 31 + j * 17) & 255; try { importTrack(bad); } catch (e) { expect(e).toBeInstanceOf(Error); } }
  });
  const gpx = `<?xml version="1.0"?><gpx version="1.1"><trk><name>Park &amp; river</name><type>running</type><trkseg>${Array.from({ length: 20 }, (_, i) => `<trkpt lat="${51.5 + i * 0.0002}" lon="-0.1"><ele>${10 + i}</ele><time>2026-03-02T07:00:${String(i * 3).padStart(2, '0')}Z</time><extensions><gpxtpx:hr>${140 + i}</gpxtpx:hr></extensions></trkpt>`).join('')}</trkseg></trk></gpx>`;
  it('reads GPX, and writes it back the same', () => {
    const a = importTrack(new TextEncoder().encode(gpx));
    expect(a).toMatchObject({ type: 'run', name: 'Park & river', sec: 57, up: 18, maxHr: 159 });
    expect(a.m).toBeGreaterThan(415);
    expect(parseGpx(toGpx(a, decodeLine(a.line!))).fixes).toHaveLength(20);
  });
  it('reads TCX totals and points', () => {
    const tcx = `<TrainingCenterDatabase><Activities><Activity Sport="Biking"><Lap StartTime="2026-03-02T07:00:00Z"><TotalTimeSeconds>600</TotalTimeSeconds><DistanceMeters>5000</DistanceMeters><Calories>150</Calories><Track><Trackpoint><Time>2026-03-02T07:00:00Z</Time><Position><LatitudeDegrees>51.5</LatitudeDegrees><LongitudeDegrees>-0.1</LongitudeDegrees></Position><HeartRateBpm><Value>120</Value></HeartRateBpm></Trackpoint></Track></Lap></Activity></Activities></TrainingCenterDatabase>`;
    expect(importTrack(new TextEncoder().encode(tcx))).toMatchObject({ type: 'ride', sec: 600, m: 5000, kcal: 150 });
  });
  it('rejects routes without times, and unknown files', () => {
    expect(() => importTrack(new TextEncoder().encode(gpx.replace(/<time>.*?<\/time>/g, '')))).toThrow(/no times/);
    expect(() => importTrack(new TextEncoder().encode('hello'))).toThrow(/isn’t supported/);
  });
});

describe('Apple Health', () => {
  const xml = `<?xml version="1.0"?><!DOCTYPE HealthData [ <!ELEMENT HealthData (ExportDate,Me,Record*)> ]><HealthData locale="en_GB">
<Record type="HKQuantityTypeIdentifierStepCount" sourceName="iPhone" unit="count" startDate="2026-03-02 08:00:00 +0000" endDate="2026-03-02 08:10:00 +0000" value="900"/>
<Record type="HKQuantityTypeIdentifierStepCount" sourceName="Watch" unit="count" startDate="2026-03-02 08:00:00 +0000" endDate="2026-03-02 08:10:00 +0000" value="1000"/>
<Record type="HKQuantityTypeIdentifierRestingHeartRate" sourceName="Watch" unit="count/min" startDate="2026-03-02 00:00:00 +0000" endDate="2026-03-02 23:00:00 +0000" value="54"/>
<Record type="HKCategoryTypeIdentifierSleepAnalysis" sourceName="Watch" startDate="2026-03-01 22:30:00 +0000" endDate="2026-03-01 23:30:00 +0000" value="HKCategoryValueSleepAnalysisAsleepCore"/>
<Record type="HKCategoryTypeIdentifierSleepAnalysis" sourceName="Watch" startDate="2026-03-01 23:30:00 +0000" endDate="2026-03-02 06:00:00 +0000" value="HKCategoryValueSleepAnalysisAsleepDeep"/>
<Record type="HKCategoryTypeIdentifierSleepAnalysis" sourceName="Phone" startDate="2026-03-01 23:00:00 +0000" endDate="2026-03-02 06:30:00 +0000" value="HKCategoryValueSleepAnalysisAsleepUnspecified"/>
<Record type="HKCategoryTypeIdentifierSleepAnalysis" sourceName="Phone" startDate="2026-03-01 21:00:00 +0000" endDate="2026-03-02 08:30:00 +0000" value="HKCategoryValueSleepAnalysisInBed"/>
<Record type="HKQuantityTypeIdentifierBodyMass" sourceName="Scale" unit="kg" startDate="2026-03-02 08:00:00 +0000" endDate="2026-03-02 08:00:00 +0000" value="70"/>
<Workout workoutActivityType="HKWorkoutActivityTypeRunning" duration="30.5" durationUnit="min" startDate="2026-03-02 18:00:00 +0100" endDate="2026-03-02 18:32:00 +0100"><WorkoutStatistics type="HKQuantityTypeIdentifierDistanceWalkingRunning" sum="5.2" unit="km"/><WorkoutStatistics type="HKQuantityTypeIdentifierHeartRate" average="151.4" maximum="172" unit="count/min"/></Workout>
</HealthData>`;
  it('gives the same answer however the file is cut up', () => {
    const run = (n: number) => { const r = healthReader(); for (let i = 0; i < xml.length; i += n) r.push(xml.slice(i, i + n)); return r.finish(); };
    const whole = run(xml.length);
    expect(whole.sleep).toEqual([{ day: '2026-03-02', minutes: 480, bed: '22:30', wake: '06:30', source: 'apple-health' }]);
    expect(whole.metrics.find((m) => m.kind === 'steps')!.value).toBe(1000);
    expect(whole.metrics.some((m) => m.kind === 'weight')).toBe(false);
    expect(whole.activities).toMatchObject([{ type: 'run', day: '2026-03-02', sec: 1920, movingSec: 1830, m: 5200, avgHr: 151, maxHr: 172, startedAt: Date.parse('2026-03-02T17:00:00Z') }]);
    for (const n of [1, 7, 64, 333]) expect(run(n)).toEqual(whole);
  });
});

describe('GPS', () => {
  const line = Array.from({ length: 401 }, (_, i) => ({ lat: 51.5 + (i * 5) / 111_195, lon: -0.1 }));
  it('round-trips polylines', () => { expect(decodeLine(encodeLine([{ lat: 38.5, lon: -120.2 }, { lat: 40.7, lon: -120.95 }, { lat: 43.252, lon: -126.453 }]))).toEqual([{ lat: 38.5, lon: -120.2 }, { lat: 40.7, lon: -120.95 }, { lat: 43.252, lon: -126.453 }]); expect(encodeLine([{ lat: 38.5, lon: -120.2 }, { lat: 40.7, lon: -120.95 }, { lat: 43.252, lon: -126.453 }])).toBe('_p~iF~ps|U_ulLnnqC_mqNvxq`@'); });
  it('splits by kilometre', () => { const s = splits(line, line.map((_, i) => i * 2), 1000); expect(s).toHaveLength(2); expect(s[0]!.sec).toBeCloseTo(400, 0); expect(s[1]!.sec).toBeCloseTo(400, 0); });
  it('ignores jitter and impossible jumps', () => {
    const a = { lat: 51.5, lon: -0.1, t: 0, acc: 5 };
    expect(acceptFix(a, { ...a, lat: 51.50001, t: 1000 })).toBe(false);
    expect(acceptFix(a, { ...a, lat: 51.51, t: 1000 })).toBe(false);
    expect(acceptFix(a, { ...a, lat: 51.50005, t: 2000, acc: 80 })).toBe(false);
    expect(acceptFix(a, { ...a, lat: 51.50005, t: 2000 })).toBe(true);
    expect(climb([10, 11, 10, 11, 10, 20, 19, 30])).toBe(20);
  });
  it('keeps corners when it thins a track', () => { const l = [...Array.from({ length: 500 }, (_, i) => ({ lat: 51, lon: i / 1e4 })), ...Array.from({ length: 500 }, (_, i) => ({ lat: 51 + i / 1e4, lon: 0.05 }))]; const s = simplify(l, 10); expect(s.length).toBeLessThanOrEqual(10); expect(s.some((p) => p.lat === 51 && p.lon > 0.0498)).toBe(true); });
});

describe('heart rate', () => {
  const v = (...b: number[]) => new DataView(new Uint8Array(b).buffer);
  it('reads the standard Bluetooth packet', () => {
    expect(parseHeartRate(v(0x00, 72))).toEqual({ bpm: 72, rr: [] });
    expect(parseHeartRate(v(0x01, 0x2c, 0x01))).toEqual({ bpm: 300, rr: [] });
    expect(parseHeartRate(v(0x16, 60, 0x00, 0x04))).toEqual({ bpm: 60, contact: true, rr: [1000] });
    expect(parseHeartRate(v(0x18, 60, 0x10, 0x00, 0x00, 0x02))).toEqual({ bpm: 60, rr: [500] });
  });
  it('builds zones that meet without gaps', () => {
    for (const z of [zonesFor(190), zonesFor(190, 55)]) { for (let i = 1; i < 5; i++) expect(z[i]!.lo).toBe(z[i - 1]!.hi + 1); expect(z[4]!.hi).toBe(190); }
    expect(zoneOf(60, zonesFor(190))).toBeUndefined();
    expect(timeInZones([100, 100, 180], 5, zonesFor(190))).toEqual([10, 0, 0, 0, 5]);
    expect(activeEnergy('run', 1800, 70, 5000)).toBeGreaterThan(250);
  });
});

describe('calendar', () => {
  const p = { id: 'p1', ...generateProgram({ goal: 'muscle', experience: 'beginner', days: [0, 2], minutes: 40, equipment: ['dumbbell'], avoid: [], startDay: '2026-03-02', weeks: 4 }) };
  const ics = toIcs(programEvents(p, '2026-03-02', 14, { time: '23:45', name: (id) => exerciseById(id)!.name }), { name: 'Plan; one, two', now: new Date('2026-03-01T10:00:00Z') });
  it('is valid iCalendar', () => {
    const lines = ics.split('\r\n');
    for (const l of lines) expect(new TextEncoder().encode(l).length).toBeLessThanOrEqual(75);
    const open = ics.replace(/\r\n /g, '');
    expect(open.match(/BEGIN:VEVENT/g)).toHaveLength(4);
    expect(open).toContain('X-WR-CALNAME:Plan\\; one\\, two');
    expect(open).toContain('DTSTART:20260302T234500');
    expect(open).toMatch(/DTEND:20260303T00\d\d00/);
    expect(new Set(open.match(/UID:.*/g)).size).toBe(4);
    expect(open).not.toMatch(/undefined|NaN/);
  });
});
