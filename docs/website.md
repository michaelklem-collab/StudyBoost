# Putting the website online

The site and its server are one program. It needs a host that runs a Docker image or Node 22, a Postgres database, and an https address.

## 1. Host it

1. Create a Postgres database and a web service that builds the `Dockerfile` in this folder.
2. Give the service these settings:

| Setting | Value |
| --- | --- |
| `DATABASE_URL` | The database's address, from the host |
| `DATABASE_SSL` | `true` if the database is reached over the internet |
| `APP_URL` | The address people open, starting with `https://` |
| `TRUST_PROXY` | `1` on most hosts, so sign-in limits count real visitors |

3. Use `/api/health` as the health check. The database tables are made on the first start.

Without `DATABASE_URL` the server keeps its data in a folder, and most hosts erase folders on every update. Always set it on a public site, and turn on the host's backups.

### If the host can't read the code

Every change to the site also builds a ready-made image, starts it against a real Postgres, and stores it as `ghcr.io/<owner>/sport-plus:<commit>` (see `.github/workflows/website.yml`). Point the host at that image instead of the `Dockerfile`. Nothing goes online until the host is given the new commit's image, and going back means giving it the older one.

On Railway, set `TRUST_PROXY=2`: it puts two relays in front of the site, and with `1` all visitors would share one sign-in limit.

## 2. Take payments

| Setting | Value |
| --- | --- |
| `STRIPE_SECRET_KEY` | From Stripe, under Developers, API keys. Start with the test key |
| `PRICE_MONTHLY`, `PRICE_YEARLY` | The amounts people pay, such as `7.99`. Leave one out to offer only the other |
| `CURRENCY` | A three-letter code such as `usd`, `eur` or `gbp` |

The server then makes the product, the prices, the webhook and the page where people manage their subscription. People pay on Stripe's own page, so card numbers never reach this server. Which ways of paying it offers, such as cards, Apple Pay and Google Pay, is chosen in Stripe under Settings, Payment methods.

Check it with the test key and Stripe's test card `4242 4242 4242 4242`: choose a plan, pay, and see "You have Premium". Then change to the live key. Test subscriptions don't carry over.

A changed amount applies to new subscribers. People who already pay keep their price. Deleting an account cancels its subscription.

Before charging anyone, fill in `publisher` and `contact` in `packages/core/src/brand.ts`: the terms and privacy pages have to say who is selling and how to reach them. Whether you owe sales tax or VAT depends on where you and your customers are. The server does not add it.

## 3. Optional

`ANTHROPIC_API_KEY` turns on the AI coach, photo logging and Claude's weekly report. Without it, Premium only sells long-term trends, so set it before opening payments. `SMTP_URL` and `MAIL_FROM` turn on password-reset emails, which a site with paying members should have.
