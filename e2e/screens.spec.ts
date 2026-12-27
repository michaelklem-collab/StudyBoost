import AxeBuilder from '@axe-core/playwright';
import { expect, test } from '@playwright/test';
import { sample } from './helpers.ts';

const SCREENS = ['/', '/login', '/signup', '/forgot', '/fuel/add?mode=photo', '/plan', '/coach', '/train', '/train/library', '/train/exercise/back-squat', '/train/program', '/train/program/new', '/train/quick', '/train/history', '/train/record', '/train/running', '/train/camera', '/progress/recap', '/train/follow', '/train/follow/strong-legs', '/train/follow/edit/new', '/train/timer', '/fuel', '/fuel/add', '/fuel/nutrients', '/fuel/recipes', '/fuel/recipe/overnight-oats', '/fuel/plan', '/fuel/groceries', '/recover', '/recover/routine/full-body', '/learn', '/progress', '/progress/report', '/progress/photos', '/progress/badges', '/goals', '/habits', '/you', '/you/profile', '/you/settings', '/you/notifications', '/you/privacy', '/you/integrations', '/you/account', '/community'];
for (const theme of ['Dark', 'Light']) for (let part = 0; part < 3; part++) {
  test(`every screen is accessible and fits, ${theme.toLowerCase()} ${part + 1}`, async ({ page }) => {
    test.setTimeout(150_000);
    const errors: string[] = [];
    page.on('pageerror', (e) => errors.push(e.message));
    await page.emulateMedia({ reducedMotion: 'reduce' });
    await sample(page);
    if (theme === 'Light') { await page.goto('/you/settings'); await page.getByRole('radio', { name: 'Light' }).click(); await page.waitForTimeout(600); }
    for (const path of SCREENS.filter((_, i) => i % 3 === part)) {
      await page.goto(path);
      await expect(page.locator('h1').first()).toBeVisible();
      await page.waitForTimeout(500);
      const r = await new AxeBuilder({ page }).withTags(['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa', 'wcag22aa']).analyze();
      expect.soft(r.violations.map((v) => `${path} ${v.id}: ${v.nodes.slice(0, 3).map((n) => `${n.target.join(' ')} ${n.any[0]?.message ?? ''}`).join(' | ')}`)).toEqual([]);
      expect.soft(await page.evaluate(() => document.documentElement.scrollWidth - document.documentElement.clientWidth), `${path} scrolls sideways`).toBeLessThanOrEqual(0);
    }
    expect(errors).toEqual([]);
  });
}
