// Copies the name, identifier, version and privacy answers into the iPhone and Android projects, so each lives in one place.
// Runs as part of "npm run sync".
import { copyFileSync, readFileSync, writeFileSync } from 'node:fs';
import { loadEnv } from 'vite';
import { BRAND } from '../../../packages/core/src/brand.ts';

const here = new URL('..', import.meta.url);
const file = (p) => new URL(p, here);
const edit = (p, fn) => { const was = readFileSync(file(p), 'utf8'); const now = fn(was); if (now !== was) writeFileSync(file(p), now); };
const must = (text, find, put) => { if (!find.test(text)) throw new Error(`Couldn’t find ${find} to update.`); find.lastIndex = 0; return text.replace(find, () => put); };
const xml = (s) => s.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll("'", '’');
const app = JSON.parse(readFileSync(file('app.json'), 'utf8'));
const build = Number(process.env.BUILD_NUMBER || app.build);
if (!/^[a-z][a-z0-9]*(\.[a-z][a-z0-9]*)+$/.test(app.id)) throw new Error('The id in app.json has to look like com.yourname.app, in lower-case letters and digits.');
if (!/^\d+\.\d+\.\d+$/.test(app.version) || !Number.isInteger(build) || build < 1) throw new Error('app.json needs a version like 1.0.0 and a whole build number.');
const server = Boolean((process.env.VITE_API_URL ?? loadEnv('native', file('../web').pathname, 'VITE_').VITE_API_URL ?? '').trim());

edit('ios/App/App.xcodeproj/project.pbxproj', (s) => must(must(must(s, /(?<=PRODUCT_BUNDLE_IDENTIFIER = )[^;]+/g, app.id), /(?<=MARKETING_VERSION = )[^;]+/g, app.version), /(?<=CURRENT_PROJECT_VERSION = )[^;]+/g, String(build)));
edit('ios/App/App/Info.plist', (s) => must(s, /(?<=<key>CFBundleDisplayName<\/key>\s*<string>)[^<]*/, xml(BRAND.name)));
edit('android/app/src/main/res/values/strings.xml', (s) => must(must(must(must(s, /(?<=name="app_name">)[^<]*/, xml(BRAND.name)), /(?<=name="title_activity_main">)[^<]*/, xml(BRAND.name)), /(?<=name="package_name">)[^<]*/, app.id), /(?<=name="custom_url_scheme">)[^<]*/, app.id));

// Apple wants to know what leaves the phone. Without a server, nothing does.
const collected = server ? ['Name', 'EmailAddress', 'Health', 'Fitness', 'PreciseLocation', 'OtherUserContent', 'PhotosorVideos', 'UserID'] : [];
const dict = (k) => `\t\t<dict>\n\t\t\t<key>NSPrivacyCollectedDataType</key>\n\t\t\t<string>NSPrivacyCollectedDataType${k}</string>\n\t\t\t<key>NSPrivacyCollectedDataTypeLinked</key>\n\t\t\t<true/>\n\t\t\t<key>NSPrivacyCollectedDataTypeTracking</key>\n\t\t\t<false/>\n\t\t\t<key>NSPrivacyCollectedDataTypePurposes</key>\n\t\t\t<array>\n\t\t\t\t<string>NSPrivacyCollectedDataTypePurposeAppFunctionality</string>\n\t\t\t</array>\n\t\t</dict>\n`;
const reason = (k, r) => `\t\t<dict>\n\t\t\t<key>NSPrivacyAccessedAPIType</key>\n\t\t\t<string>NSPrivacyAccessedAPICategory${k}</string>\n\t\t\t<key>NSPrivacyAccessedAPITypeReasons</key>\n\t\t\t<array>\n\t\t\t\t<string>${r}</string>\n\t\t\t</array>\n\t\t</dict>\n`;
writeFileSync(file('ios/App/App/PrivacyInfo.xcprivacy'), `<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
\t<key>NSPrivacyTracking</key>
\t<false/>
\t<key>NSPrivacyTrackingDomains</key>
\t<array/>
\t<key>NSPrivacyCollectedDataTypes</key>
\t<array>
${collected.map(dict).join('')}\t</array>
\t<key>NSPrivacyAccessedAPITypes</key>
\t<array>
${reason('UserDefaults', 'CA92.1')}${reason('FileTimestamp', 'C617.1')}\t</array>
</dict>
</plist>
`);
copyFileSync(file('update.html'), file('../web/dist-native/update.html'));
console.log(`${BRAND.name} ${app.version} (${build}), ${app.id}, ${server ? 'with a server' : 'without a server'}`);
