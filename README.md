# SPORT+

Training, food and recovery in one app that works offline, with a coach that explains its reasoning.
The name is set in one place, `packages/core/src/brand.ts`. The packages keep the older internal name `@tensile`.

## Run it

Needs Node 22.12 or newer. Nothing else is required.

```sh
npm install
npm run build
npm start          # http://localhost:8080
```

For development, `npm run dev` serves the app on http://localhost:5173 and restarts the server as you edit.

With Docker and Postgres: `docker compose up --build`.

Choose **Explore with sample data** on the first screen to see it full. Sample data is labelled, never synced, and removed with one tap.

### Turn on the parts that need a key

Copy `.env.example` to `.env`. Each group is optional, and the app says plainly when something isn't set up.

| To get | Set |
| --- | --- |
| AI coach, amounts from meal photos, label reading | `ant auth login   # or set ANTHROPIC_API_KEY, ant CLI: https://platform.claude.com/docs/en/cli-sdks-libraries/cli/quickstart` (with a sign-in, also set `AI_ENABLED=true`) |
| Password reset emails | `SMTP_URL`, `MAIL_FROM`, `APP_URL` |
| Paid plans | `STRIPE_SECRET_KEY`, `PRICE_MONTHLY` and/or `PRICE_YEARLY`, `CURRENCY`, `APP_URL`. See [docs/website.md](docs/website.md) |
| USDA branded foods in search | `USDA_API_KEY` |
| Anything public | `DATABASE_URL` (Postgres), `APP_URL` with https, `TRUST_PROXY` |

Camera, location, Bluetooth and notifications need https, except on localhost.

To put it on the internet, see [docs/website.md](docs/website.md).

## The iPhone and Android apps

```sh
npm run app:ios        # opens Xcode, on a Mac
npm run app:android    # opens Android Studio
npm run app:check      # what is still missing before a release
```

By default the apps work without a server and keep everything on the phone. [docs/release.md](docs/release.md) covers connecting them to one, testing, signing and both stores.

## What works

See [docs/features.md](docs/features.md) for every feature with its honest status: working, needs setup, or planned.

## Checks

```sh
npm run typecheck
npm run lint
npm test               # engines and API; set TEST_DATABASE_URL to use Postgres
npm run build && npm run test:e2e   # the real app in a browser
```

## Layout

| Folder | What it holds |
| --- | --- |
| `packages/core` | The rules: exercises, programmes, progression, recovery, nutrition, insights, file imports. No browser or server code. |
| `apps/web` | The app: React, installable, offline first |
| `apps/server` | The API: accounts, sync, AI, foods, community, notifications, payments |
| `apps/mobile` | The iPhone and Android projects, and the bridge to the phone's own features |
| `e2e` | Browser tests against the production build |

[docs/architecture.md](docs/architecture.md) explains how they fit together, and [docs/privacy.md](docs/privacy.md) lists what is stored where.

Not a medical device, and no substitute for medical advice.
