/** RFC 4180 reader that works out the separator and copes with quoted line breaks. */
export function parseCsv(text: string): Record<string, string>[] {
  const s = text.replace(/^\uFEFF/, '');
  const head = s.slice(0, s.search(/[\r\n]|$/));
  const sep = [',', ';', '\t'].map((c) => [c, head.split(c).length] as const).sort((a, b) => b[1] - a[1])[0]![0];
  const rows: string[][] = [];
  let row: string[] = []; let cell = ''; let quoted = false;
  for (let i = 0; i < s.length; i++) {
    const c = s[i]!;
    if (quoted) { if (c === '"') { if (s[i + 1] === '"') { cell += '"'; i++; } else quoted = false; } else cell += c; }
    else if (c === '"') quoted = true;
    else if (c === sep) { row.push(cell); cell = ''; }
    else if (c === '\n' || c === '\r') { if (c === '\r' && s[i + 1] === '\n') i++; row.push(cell); cell = ''; if (row.length > 1 || row[0]) rows.push(row); row = []; }
    else cell += c;
  }
  if (cell || row.length) { row.push(cell); rows.push(row); }
  const keys = (rows.shift() ?? []).map((k) => k.trim().toLowerCase());
  return rows.map((r) => Object.fromEntries(keys.map((k, i) => [k, (r[i] ?? '').trim()])));
}

export const toCsv = (rows: readonly Record<string, string | number | undefined | null>[]): string => {
  if (!rows.length) return '';
  const keys = Object.keys(rows[0]!);
  // A leading =, +, - or @ can run as a formula when opened in a spreadsheet.
  const cell = (v: string | number | undefined | null) => { const t = v === undefined || v === null ? '' : String(v); const safe = typeof v === 'string' && /^[=+\-@\t\r]/.test(t) ? `'${t}` : t; return /[",\r\n]/.test(safe) ? `"${safe.replaceAll('"', '""')}"` : safe; };
  return [keys.join(','), ...rows.map((r) => keys.map((k) => cell(r[k])).join(','))].join('\r\n');
};
