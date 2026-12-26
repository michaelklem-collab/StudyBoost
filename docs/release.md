# Releasing on the App Store and Google Play

The iPhone and Android apps live in `apps/mobile`. Both run the same code as the website, built into the app, with native reminders, haptics, sharing, location, Bluetooth and secure sign-in storage.

## 1. Decide these first

| Decision | Where | Why |
| --- | --- | --- |
| **The name.** "Tensile" is a working name. Search both stores and a trademark register before keeping it. | `packages/core/src/brand.ts` | A name in use can get the app refused or taken down |
| **The app id**, such as `com.yourname.app` | `id` in `apps/mobile/app.json` | It can never change after the first upload. To keep the current one, add `"confirmed": true` |
| **Who publishes it, and a support address** | `publisher` and `contact` in `packages/core/src/brand.ts` | The privacy policy has to name them. Both become public |
| **With or without a server** | `VITE_API_URL` | See below |

**Without a server** is the default and the simplest first release. Everything stays on the phone. There are no accounts, sync, community or Claude, and the app doesn't show them. The coach uses its built-in rules, and barcodes are looked up directly at Open Food Facts.

**With a server**, put the website online first (see the README), then create `apps/web/.env.native.local` containing `VITE_API_URL=https://your-address`. The app then has accounts, sync, community and the Claude coach. You take on running a server that holds health data, answering reports about posts within 24 hours, and giving reviewers a demo account. There is no moderation screen yet: reports arrive by email, and a post is removed in the database.

`npm run app:check` lists whatever is still missing.

## 2. Accounts you need

- **Apple Developer Program**, paid yearly, at developer.apple.com.
- **Google Play Console**, paid once, at play.google.com/console. New personal accounts have to run a closed test before they can publish. Google currently asks for 12 testers over 14 days, so start early.

## 3. Try it on a phone

```sh
npm install
npm run app:ios        # needs a Mac with Xcode 26: choose your team under Signing, then Run
npm run app:android    # needs Android Studio: press Run
```

Both commands rebuild the app and copy it into the native projects. After any change to the code, run `npm run app:sync`.

No Mac? The **phone apps** workflow on GitHub builds both, and its Android app can be downloaded and installed on a phone.

With an Android phone or emulator connected and a test app built (`./gradlew assembleDebug`), `node apps/mobile/test/android.mjs` checks reminders, storage and route recording on it. It clears the app's data first. The same workflow runs it in an emulator, and opens the iPhone app in a simulator.

Go through this on a real iPhone and a real Android phone before submitting. Browsers and emulators can't prove these:

- [ ] A reminder arrives with the app closed, and tapping it opens the right screen
- [ ] The rest timer sounds with the phone locked
- [ ] Scan a barcode, and take a photo
- [ ] Record a walk outdoors, and share the file
- [ ] Connect a heart-rate monitor, if you have one
- [ ] Android's back button and gesture close sheets before leaving the app
- [ ] Nothing sits under the notch, the status bar or the home bar, in both light and dark
- [ ] VoiceOver and TalkBack can log a set
- [ ] Airplane mode: log a workout, close the app, open it again
- [ ] With a server: sign in, change something on the website, and watch it appear

## 4. Put the policy pages online

Both stores need a web address for the privacy policy, and Google also needs one for deleting an account.

- With a server, they are at `/privacy`, `/terms`, `/delete-account` and `/support`.
- Without one, `npm run app:legal` writes them to `dist-legal`. Host that folder anywhere, such as GitHub Pages.

They describe what the app does, but nobody with legal training has checked them. Have that done for the countries you release in, since this is health data.

## 5. Build for the stores

Raise `version` in `apps/mobile/app.json` for each release, and `build` for each upload.

**Android.** Make an upload key once, and keep it somewhere safe outside the repository:

```sh
keytool -genkeypair -v -keystore upload.jks -alias upload -keyalg RSA -keysize 4096 -validity 10000
```

Create `apps/mobile/android/keystore.properties` (ignored by git) with `storeFile`, `storePassword`, `keyAlias` and `keyPassword`. Then:

```sh
npm run app:sync && cd apps/mobile/android && ./gradlew bundleRelease
```

Upload `app/build/outputs/bundle/release/app-release.aab` to the Play Console, starting with internal testing.

**iPhone.** In Xcode, choose **Product, Archive**, then **Distribute App, App Store Connect**. Test it through TestFlight before sending it to review.

**From GitHub instead.** The **release apps** workflow does both without a Mac. It has not been run yet, because it needs your accounts. In the repository's settings, under Secrets and variables, Actions, add:

| Secret | What it is |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | `base64 -w0 upload.jks` |
| `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD` | From when you made the key |
| `APPLE_TEAM_ID` | Membership details at developer.apple.com |
| `APP_STORE_KEY_ID`, `APP_STORE_ISSUER_ID`, `APP_STORE_KEY_P8` | An App Store Connect API key with the Admin role, and the contents of its file |

If the app has a server, also add `VITE_API_URL` as a variable there. Create the app in App Store Connect first, or the upload has nowhere to go.

## 6. Fill in the store pages

Text, answers to the privacy questions and review notes are in [apps/mobile/store/listing.md](../apps/mobile/store/listing.md). `npm run app:screenshots` takes the pictures at the sizes both stores ask for.

## Payments

The phone apps sell nothing, and everything in them is open. The website's Stripe plans are hidden there on purpose: Apple and Google require their own payment systems for digital features. Selling a plan in the apps means adding in-app purchases first.

## Not in the apps yet

Apple Health, Health Connect, watch apps, recording a route with the phone locked, and notifications sent by the server while the app is closed. The app labels these as planned. Don't mention them in the listing.
