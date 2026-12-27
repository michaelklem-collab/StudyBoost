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

## 2. Optional

`ANTHROPIC_API_KEY` turns on the AI coach, amounts judged from food photos, and Claude's weekly report. Naming the dish in a photo works without it. `SMTP_URL` and `MAIL_FROM` turn on password-reset emails.

Leave `STRIPE_SECRET_KEY` empty. The server can still take subscriptions, but the pages for buying one are gone from the site, so setting it would limit people with no way to pay.
