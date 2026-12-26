import { defineConfig, devices } from '@playwright/test';

const PORT = Number(process.env.E2E_PORT ?? 8099);
/** Tests run against the production build, so run `npm run build` first. */
export default defineConfig({
  testDir: 'e2e',
  timeout: 60_000,
  expect: { timeout: 10_000 },
  fullyParallel: true,
  retries: process.env.CI ? 1 : 0,
  reporter: process.env.CI ? [['github'], ['html', { open: 'never' }]] : 'list',
  use: { baseURL: `http://localhost:${PORT}`, trace: 'retain-on-failure', permissions: ['geolocation', 'notifications'], geolocation: { latitude: 51.5, longitude: -0.12, accuracy: 5 } },
  projects: [
    { name: 'phone', use: { ...devices['Pixel 7'] } },
    { name: 'desktop', testMatch: /screens\.spec/, use: { ...devices['Desktop Chrome'], viewport: { width: 1440, height: 900 } } },
  ],
  webServer: { command: 'node e2e/server.mjs', port: PORT, env: { PORT: String(PORT) }, reuseExistingServer: false, timeout: 60_000 },
});
