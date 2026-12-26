import { useLocation } from 'react-router';
import { legalPage, type LegalId } from '@tensile/core/legal.ts';
import { Card, Page } from '../ui/kit.tsx';
import { features, session } from '../lib/session.ts';
import { SERVER } from '../lib/where.ts';

/** The privacy policy, terms and support text, readable offline inside the app. */
export function Legal() {
  const id = useLocation().pathname.slice(1) as LegalId; const { config } = session.use(); const p = legalPage(id, { server: SERVER, billing: !__NATIVE__ && features(session.use()).billing, ...(config ? { minAge: config.minAge } : {}) });
  return <Page title={p.title} back="/you/privacy">{p.sections.map((s) => <Card key={s.title}><h2 className="text-lg">{s.title}</h2>{s.body.map((b) => <p key={b} className="mt-2 text-ink2">{b}</p>)}{s.list && <ul className="mt-3 grid list-disc gap-2 pl-5 text-ink2">{s.list.map((l) => <li key={l}>{l}</li>)}</ul>}</Card>)}<p className="text-center text-xs text-ink3">Last updated {p.updated}</p></Page>;
}
