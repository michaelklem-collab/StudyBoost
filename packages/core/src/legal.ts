import { BRAND } from './brand.ts';

/** The pages both app stores ask for. One text serves the app, the server and the static site. */
export const LEGAL_PAGES = ['privacy', 'terms', 'delete-account', 'support'] as const;
export type LegalId = (typeof LEGAL_PAGES)[number];
export interface LegalPage { id: LegalId; title: string; updated: string; sections: { title: string; body: string[]; list?: string[] }[] }
/** Whether this copy of the app has a server behind it. Without one there are no accounts, sync, community or AI. */
export interface LegalOptions { server: boolean; /** Whether it sells a subscription. */ billing?: boolean; publisher?: string; contact?: string; minAge?: number }
const UPDATED = '2026-12-26';

export function legalPage(id: LegalId, o: LegalOptions): LegalPage {
  const publisher = o.publisher || BRAND.publisher || `the publisher of ${BRAND.name}`;
  const contact = o.contact || BRAND.contact;
  const write = contact ? `Write to ${contact}.` : 'No contact address has been set for this copy of the app yet.';
  const minAge = o.minAge ?? 13;
  const page = (title: string, sections: LegalPage['sections']): LegalPage => ({ id, title, updated: UPDATED, sections });

  if (id === 'privacy') return page('Privacy policy', [
    { title: 'In short', body: [`${BRAND.name} is published by ${publisher}. It has no ads, no trackers and no analytics, and nothing about you is sold.`, o.server ? 'You can use it without an account, and then what you log stays on your device. If you make an account, your logs are also kept on our server so they can sync between devices.' : 'There are no accounts. What you log stays on your device, and we never receive it.'] },
    { title: 'What stays on your device', body: ['Everything you enter is saved on your device first. Your phone’s own backup, such as iCloud or Google, may include it, depending on your settings.'], list: ['Progress photos are only ever on your device. They are never uploaded or sent to AI.', 'Food photos are recognised on your device. The ones you keep in your diary stay there too.', 'Barcodes are read on your device. The camera picture is not kept.', 'Health export files and activity files you import are read on your device.', 'When the camera counts your reps, the picture is looked at on your device and thrown away at once. It is never recorded, saved or sent.', 'Pictures you make to share are drawn on your device. Nothing is shared until you choose where to send it.', 'Heart rate from a Bluetooth monitor is read directly by your phone.'] },
    ...(o.server ? [
      { title: 'What our server keeps, if you make an account', body: ['We use this only to run the app for you. Our legal basis is your agreement, given when you create the account, and you can withdraw it by deleting the account.'], list: ['Your email address, name, year of birth and scrambled forms of your password and recovery code.', 'Your profile picture and the line about you, if you add them. They are for your own devices and are not shown to others.', 'What you log: workouts, activities and their routes, food, sleep, check-ins, measurements, habits, goals and settings. Some of this is health information.', 'Community posts, comments, groups and friends, if you choose to use them.', 'The kind of device you logged in with and when it was last used.', 'How many AI requests you made each day.'] },
      { title: 'AI', body: ['AI is off until you agree to it. When you ask the coach something, or press the button that asks Claude to look at a food photo or read a label, your message or picture is sent to Anthropic, whose Claude models write the answer. It goes with a short summary of your recent logs, and you choose which topics that summary may include. Your name, email, progress photos, notes and location are not included. You can withdraw permission in the app under Privacy and data.'] },
      ...(o.billing ? [{ title: 'Payments', body: ['If you subscribe, you pay on a page run by Stripe. Stripe receives your email address and what you enter there. We never see your card number. We keep a customer number and the date your subscription is paid until.'] }] : []),
      { title: 'Food lookups', body: ['When you scan a barcode or search packaged foods, our server asks Open Food Facts or the US Department of Agriculture’s food database. They receive the barcode or search words from our server, and nothing about you.'] },
    ] : [
      { title: 'Food lookups', body: ['When you scan a barcode or search packaged foods online, your phone asks Open Food Facts, a public food database. It receives the barcode or your search words and, as with any internet request, your IP address. Nothing else about you is sent. The built-in food list works without any of this.'] },
    ]),
    { title: 'Street maps', body: ['Your route is drawn without a map until you press Show streets. From then on your device loads map pictures from OpenStreetMap, a public map run by a foundation in the UK. It can see your internet address and roughly which area you are looking at, but not your name, your route or anything else you log. You can switch streets off again in Settings.'] },
    { title: 'Permissions', body: ['Each one is asked for only when you use the feature, and the rest of the app works without it.'], list: ['Camera: scanning barcodes, counting reps, and taking food or progress photos.', 'Location: finding you when you open the Record screen, and drawing your route while you record. It is not read at any other time.', 'Bluetooth: connecting to a heart-rate monitor.', 'Notifications: reminders you switch on.'] },
    { title: 'Your choices', body: [o.server ? 'In the app you can export your data, correct it, and delete your account with everything in it. Deletion is immediate. Copies in our backups are removed as those backups expire.' : 'In the app you can export your data or delete all of it, under Privacy and data. Removing the app also removes its data from the device.', 'Depending on where you live, you may also have the right to complain to a data protection authority.'] },
    { title: 'Children', body: [`${BRAND.name} is not for children under ${minAge}.${o.server ? ` Accounts are only for people over ${minAge}.` : ''}`] },
    { title: 'Changes and contact', body: ['If this policy changes in a way that matters, the app will say so.', write] },
  ]);

  if (id === 'terms') return page('Terms of use', [
    { title: 'Not medical advice', body: [`${BRAND.name} gives general information about exercise, food, sleep and habits. It is not a medical device and does not diagnose or treat anything. Talk to a doctor before starting a new programme if you are pregnant, have a health condition or are recovering from an injury. Stop and get help if you feel chest pain, faintness or anything that worries you.`] },
    { title: 'Estimates can be wrong', body: ['Calories, recovery, readiness and suggested weights are estimates. Food data comes from public databases with mistakes in them, so check the label if you have an allergy.', ...(o.server ? ['AI answers can be wrong too. Use your own judgement.'] : [])] },
    ...(o.server ? [
      { title: 'Community rules', body: ['There is no tolerance for objectionable content or abusive people. By joining the community you agree to these rules.'], list: ['No harassment, hate, threats, sexual content or anything illegal.', 'No comments on other people’s bodies, and no encouraging extreme dieting, purging or training through injury.', 'No spam, and no sharing of someone else’s private information.'] },
      { title: 'Reporting and blocking', body: ['You can report any post or comment and block any person from its menu. We review reports within 24 hours, remove content that breaks these rules and close the accounts of people who post it.'] },
      { title: 'Your account', body: ['Keep your password to yourself. What you post stays yours. You allow us to store it and show it to the people you share it with. You can delete your account at any time in the app.'] },
    ] : []),
    ...(o.billing ? [{ title: 'Premium', body: [`${BRAND.name} Premium is an optional subscription. It renews by itself at the price shown when you subscribed, every month or every year, until you cancel. You can cancel at any time under You, then Premium, and you keep it until the end of the time you have paid for. Deleting your account also cancels it straight away.`, 'If you are under 18, ask a parent or guardian before you subscribe. If a payment looks wrong, get in touch. Any right you have by law to a refund or to change your mind still applies.'] }] : []),
    { title: 'Responsibility', body: ['The app is provided as it is. We do our best to keep it working, but cannot promise it will always be available or free of errors. Nothing here limits rights you have by law.'] },
    { title: 'Contact', body: [write] },
  ]);

  if (id === 'delete-account') return page('Delete your data', o.server ? [
    { title: 'In the app', body: ['Open You, then Account, then Delete my account, and enter your password. It takes effect straight away.'] },
    { title: 'What is deleted', body: ['Your account, everything you logged, and your posts, comments and groups are removed from our server and from the device you use to delete it. Nothing is kept apart from copies in backups, which are removed as those backups expire.', 'To delete only some of your data, remove those entries in the app. The change syncs to the server.'] },
    { title: 'If you can’t open the app', body: [contact ? `Write to ${contact} from the email address on your account and ask for it to be deleted.` : write] },
  ] : [
    { title: 'There is no account to delete', body: ['This app has no accounts and we hold no data about you. To delete what is on your device, open You, then Privacy and data, then Delete everything on this device. Removing the app does the same.'] },
    { title: 'Questions', body: [write] },
  ]);

  return page('Support', [
    { title: 'Get help', body: [write, 'It helps to say which phone you have, the app version at the bottom of the You screen, and what you were doing.'] },
    { title: 'Common questions', body: [], list: ['Reminders don’t arrive: check that notifications are allowed for the app in your phone’s settings, and look at your quiet hours in the app.', 'A route has gaps: keep the screen on while recording. The app pauses when the phone is locked.', 'A barcode isn’t found: add the food yourself from its label, and the app will remember it.', o.server ? 'Moving to a new phone: log in with the same account and your data appears.' : 'Moving to a new phone: restore the new phone from the old one’s backup. You can also save a copy of your data under Privacy and data.', ...(o.server ? ['Forgotten password: choose Forgot your password on the log in page and use the recovery code you saved when you signed up. If you are still logged in somewhere, you can make a new code there, under Account, with your password.'] : [])] },
    { title: 'Your data', body: [`Read the privacy policy and how to delete your data on this site, or in the app under Privacy and data.`] },
  ]);
}

const esc = (s: string) => s.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;').replaceAll('"', '&quot;');
/** A page that works on its own, with no scripts, for a store listing to link to. */
export function legalHtml(p: LegalPage, link: (id: LegalId) => string = (id) => `/${id}`): string {
  const names: Record<LegalId, string> = { privacy: 'Privacy', terms: 'Terms', 'delete-account': 'Delete your data', support: 'Support' };
  return `<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><title>${esc(p.title)} · ${esc(BRAND.name)}</title><style>
:root{color-scheme:light dark;--bg:#fff;--ink:#17191d;--soft:#555b66;--line:#dfe2e7}@media(prefers-color-scheme:dark){:root{--bg:#0b0c0e;--ink:#f1f2f4;--soft:#a5abb6;--line:#2a2e35}}
body{margin:0;background:var(--bg);color:var(--ink);font:1.0625rem/1.6 system-ui,sans-serif}main,nav{max-width:42rem;margin:auto;padding:1.5rem}nav{display:flex;flex-wrap:wrap;gap:.5rem 1.25rem;padding-bottom:0}a{color:inherit;padding:.4rem 0}h1{font-size:2rem;line-height:1.15;margin:.5rem 0}h2{font-size:1.2rem;margin:2rem 0 .4rem}p{margin:.5rem 0}li{margin:.35rem 0}.date{color:var(--soft)}[aria-current]{font-weight:650;text-decoration:none}
</style></head><body><nav aria-label="Pages">${LEGAL_PAGES.map((id) => `<a href="${esc(link(id))}"${id === p.id ? ' aria-current="page"' : ''}>${names[id]}</a>`).join('')}</nav><main><p class="date">${esc(BRAND.name)}</p><h1>${esc(p.title)}</h1><p class="date">Last updated <time>${p.updated}</time></p>${p.sections.map((s) => `<h2>${esc(s.title)}</h2>${s.body.map((b) => `<p>${esc(b)}</p>`).join('')}${s.list ? `<ul>${s.list.map((l) => `<li>${esc(l)}</li>`).join('')}</ul>` : ''}`).join('')}</main></body></html>\n`;
}
