import AxeBuilder from '@axe-core/playwright';
import { expect, test, type Page } from '@playwright/test';
import { next, sample } from './helpers.ts';

const clean = async (page: Page, where: string) => { await page.waitForTimeout(400); const r = await new AxeBuilder({ page }).withTags(['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa', 'wcag22aa']).analyze(); expect.soft(r.violations.map((v) => `${where} ${v.id}: ${v.nodes.slice(0, 3).map((n) => n.target.join(' ')).join(' | ')}`)).toEqual([]); expect.soft(await page.evaluate(() => document.documentElement.scrollWidth - document.documentElement.clientWidth), `${where} scrolls sideways`).toBeLessThanOrEqual(0); };
const press = (page: Page, name: string) => page.getByRole('button', { name, exact: true }).click();

test('the answers given at the start shape the plan, the goals and the day', async ({ page }) => {
  await page.emulateMedia({ reducedMotion: 'reduce' });
  await page.goto('/');
  await press(page, 'Get started');
  await page.getByText('Build muscle', { exact: true }).click(); await clean(page, 'goals'); await next(page);
  await page.getByLabel('Year of birth').fill('1990'); await clean(page, 'about'); await next(page);
  await press(page, 'Not at all'); await press(page, 'Mostly sitting'); await clean(page, 'active'); await next(page);
  await press(page, '1 to 5'); await clean(page, 'able'); await next(page);
  await page.getByText('No equipment', { exact: true }).click(); await clean(page, 'kit'); await next(page);
  for (const d of ['Tuesday', 'Thursday', 'Saturday', 'Sunday']) await press(page, d);
  await press(page, 'Morning'); await clean(page, 'days'); await next(page);
  await press(page, 'Core'); await page.getByRole('radio', { name: /^Not enough time/ }).click(); await clean(page, 'likes'); await next(page);
  await press(page, 'Knees'); await page.getByRole('switch', { name: /keep my plan gentle/ }).click(); await expect(page.getByText('Talk to a doctor or midwife')).toBeVisible(); await page.getByRole('switch', { name: /keep my plan gentle/ }).click(); await clean(page, 'safe'); await next(page);
  await clean(page, 'food'); await next(page);
  await page.getByRole('checkbox', { name: /push-ups in a row/ }).click();
  await page.getByLabel(/Why does this matter/).fill('To carry the shopping');
  await page.getByRole('switch', { name: /Keep progress photos/ }).click(); await clean(page, 'aims'); await next(page);
  await expect(page.getByText('Your core gets extra sets, as you asked.')).toBeVisible();
  await expect(page.getByText(/^Push-ups start at a version/)).toBeVisible();
  await clean(page, 'plan');
  await press(page, 'Start this plan');
  // Every day is a training day, so today has a session, and a photo was asked for.
  await expect(page.getByRole('button', { name: /^Start, about/ })).toBeVisible();
  await expect(page.getByText('Progress photo', { exact: true })).toBeVisible();
  await page.goto('/goals');
  await expect(page.getByText('To carry the shopping')).toBeVisible();
  await expect(page.getByRole('button', { name: 'Test yourself' })).toBeVisible();
  await page.goto('/you/profile');
  await expect(page.getByRole('button', { name: 'Morning', exact: true })).toHaveAttribute('aria-pressed', 'true');
});

test('a session is led one move at a time, from the warm-up to the cool-down', async ({ page }) => {
  await sample(page);
  await page.goto('/train/quick');
  await press(page, 'Start');
  const l = page.getByRole('dialog', { name: 'Workout in progress' });
  await clean(page, 'warm-up');
  await l.getByRole('button', { name: 'Start the warm-up' }).click();
  await expect(page.getByRole('dialog', { name: 'Warm-up' }).getByRole('timer')).toBeVisible();
  await page.getByRole('button', { name: 'Stop' }).click();
  await expect(l.getByRole('button', { name: 'Undo last set' })).toBeDisabled();
  await clean(page, 'set');
  const bar = l.getByRole('progressbar', { name: 'Workout' }); const all = Number(await bar.getAttribute('aria-valuemax'));
  // A skipped set can come back.
  await l.getByRole('button', { name: 'Skip this set' }).click();
  await expect(bar).toHaveAttribute('aria-valuemax', String(all - 1));
  await l.getByRole('button', { name: 'Bring back the skipped set' }).click();
  await expect(bar).toHaveAttribute('aria-valuemax', String(all));
  await l.getByRole('button', { name: 'More: reps' }).click();
  await l.getByRole('button', { name: 'Done', exact: true }).click();
  await expect(l.getByText('Rest. Up next')).toBeVisible();
  await clean(page, 'rest');
  // It carries on where it was after a reload, and the list shows the same workout.
  await page.reload(); await page.goto('/train'); await press(page, 'Return');
  await l.getByRole('button', { name: 'Skip rest' }).click();
  await expect(bar).toHaveAttribute('aria-valuenow', '1');
  await l.getByRole('button', { name: 'Show as a list' }).click();
  await expect(l.getByRole('checkbox', { name: /done$/ }).first()).toBeChecked();
  await l.getByRole('button', { name: 'Show one move at a time' }).click();
  for (let i = 0; i < 60 && !(await l.getByRole('button', { name: 'Cool down' }).isVisible()); i++) { const rest = l.getByRole('button', { name: 'Skip rest' }); await ((await rest.isVisible()) ? rest : l.getByRole('button', { name: 'Skip this set' })).click(); }
  await clean(page, 'end');
  await l.getByRole('button', { name: 'Finish workout' }).click();
  const sure = page.getByRole('button', { name: 'Finish', exact: true }).last(); if (await sure.isVisible().catch(() => false)) await sure.click();
  await expect(page.getByRole('heading', { name: 'Nice work' })).toBeVisible();
});

test('timed sets count themselves down', async ({ page }) => {
  await sample(page);
  await page.goto('/goals');
  await press(page, 'New goal');
  await page.getByRole('radio', { name: /^Move and stretch|^Mobility|^Move better/ }).first().click();
  await page.getByLabel('Measure it by').selectOption('best');
  await press(page, 'Push-up');
  await page.getByPlaceholder('Search').last().fill('plank');
  await page.getByRole('button', { name: /^Plank/ }).first().click();
  await expect(page.getByText('Seconds in one go')).toBeVisible();
  await press(page, 'Set this goal');
  await page.clock.install();
  await page.getByRole('button', { name: 'Test yourself' }).last().click();
  await press(page, 'I’m already warm');
  await press(page, 'Start');
  await expect(page.getByText('Get ready')).toBeVisible();
  await page.clock.fastForward(8_000);
  await expect(page.getByRole('button', { name: 'Pause' })).toBeVisible();
  await page.clock.fastForward(12_000);
  await expect(page.getByText('All sets done')).toBeVisible();
});

test('today’s smaller things can be ticked off, and other days looked at', async ({ page }) => {
  await sample(page);
  await page.goto('/plan');
  const walk = page.getByRole('button', { name: /^Tick off/ });
  if (await walk.count()) { await walk.click(); await expect(page.getByText(/-minute walk logged/)).toBeVisible(); await expect(walk).toHaveCount(0); }
  await page.getByRole('button', { name: /^Add .* of water/ }).first().click();
  await expect(page.getByText(/ added$/)).toBeVisible();
  const days = page.getByRole('listitem').getByRole('button', { name: /(done|planned|rest)$/ });
  await expect(days).toHaveCount(7);
  for (const i of [0, 6]) { await days.nth(i).click(); await expect(days.nth(i)).toHaveAttribute('aria-pressed', 'true'); }
});
