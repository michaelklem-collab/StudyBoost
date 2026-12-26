import type { CapacitorConfig } from '@capacitor/cli';
import { BRAND } from '../../packages/core/src/brand.ts';
import app from './app.json' with { type: 'json' };

const DARK = '#0b0c0e';
const config: CapacitorConfig = {
  appId: app.id,
  appName: BRAND.name,
  webDir: '../web/dist-native',
  backgroundColor: DARK,
  loggingBehavior: 'debug',
  // Shown when a phone's web view is too old to run the app.
  server: { errorPath: 'update.html' },
  android: { minWebViewVersion: 111 },
  plugins: {
    SplashScreen: { launchAutoHide: true, launchShowDuration: 3000, launchFadeOutDuration: 150, backgroundColor: DARK },
    LocalNotifications: { smallIcon: 'ic_stat_notify', iconColor: '#cf8a42' },
    SystemBars: { insetsHandling: 'css', initialViewportFitValueHint: 'cover', style: 'DARK' },
  },
};
export default config;
