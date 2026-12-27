# Feature status

**Working**: usable now, covered by tests or checked by hand in a browser. **Needs setup**: built and tested against stand-ins, waiting for a key. **Planned**: not built, and the app says so.

| Area | Working | Needs setup | Planned |
| --- | --- | --- | --- |
| **Design** | Dark and light themes, phone, tablet and desktop layouts, arrange or hide Today's cards, installable, keyboard and screen-reader use, reduced motion | | |
| **Website** | Front page where anyone can turn the figure, learn a move and try a session before signing up, plus questions and policies. It is what visitors see before they start | | |
| **Coach** | Rule-based coach with reasons, clearly labelled as not AI | Claude coach that reads what you allow and proposes workouts, meals and habits you accept or ignore | |
| **Workouts** | 326 exercises with filters, your own exercises, templates, supersets, circuits, drop sets, warm-ups, rest timers, last-time figures, records, volume, calendar, history, plate and warm-up help, mid-workout changes, everything offline | | |
| **Follow along** | 17 timed sessions the figure does with you, by focus, level, length and noise; pace, rounds, warm-up and cool-down; gentler moves for sore joints; your own sessions; voice, countdowns and side changes; the result is logged. Also an interval timer and stopwatch | | |
| **Running and riding** | GPS recording that finds you before you start, copes with weak signal, restarts by itself and evens out the line; street map (OpenStreetMap, after one tap); distance, time, guided and race-yourself goals with spoken updates; a 24-run first 5K plan; bests inside any run, finish-time guesses, route replay; a dark pocket mode; clear help when location is blocked; manual entry | | Background recording with the screen locked |
| **Camera counter** | Counts reps or times holds for 14 kinds of movement through the camera, aloud, with form tips; on its own or inside a guided workout; everything on the device. Tested with film of the app's own 3D figure, not yet with many real people | | More movements |
| **Recap and sharing** | A month or year in moving pages, and pictures of a month, a workout or a route to share, drawn on the device | | |
| **Today's plan** | One main thing every day with the figure showing it (a session, a follow-along, or easy movement on rest days), then a short list with ticks and play buttons; any day of the week can be looked at; nothing is compulsory | | |
| **Guided workouts** | Any planned session led one move at a time: warm-up, each set with the figure, cues and a voice, timed sets and rests that count themselves down, cool-down. The list view is one tap away | | |
| **Programmes** | Generated from goal, level, recent training, what someone can do today, kit, days, time, likes, focus areas, what gets in the way, sore areas and a gentle option; says what each answer changed; adapts to results, effort, sleep and missed days; lighter weeks; swap anything | | |
| **Technique library** | A 3D figure for every exercise that says what to do as it moves, goes through it step by step with a voice, and shows 137 of them done wrong next to right; choose who demonstrates; tips, easier and safer options | | Filmed video |
| **Food** | 6,900 USDA foods, recipes, saved meals, 29 nutrients where data exists, water, day and week views, calories can be hidden, food photos recognised on the device (about 2,000 dishes) with the picture kept in the diary | Barcodes and packaged foods from Open Food Facts (needs internet access from the server), USDA branded foods (key), amounts judged from a photo and label reading (Claude) | |
| **Meals** | 69 recipes, week planner and grocery list by diet, allergy, budget and time, ingredient swaps | Claude suggestions | |
| **Goals and habits** | Eight goal types, suggested goals sized to the person (sessions, reps or holds, lifts, distances, sleep; never weight or looks), a self-test, a plan across training, food, sleep and habits, milestones, habits without streak-shaming | | |
| **Progress** | Consistency, strength trends, volume, records, badges, weekly report, progress photos kept only on the device, with a timer, line-up guide, reminder and then-and-now view | Report written by Claude | |
| **Recovery** | Sleep, check-ins, readiness with its reasoning shown, muscle recovery map, 10 mobility routines, breathing, short reads | | |
| **Community** | Friends, partners, groups, shared challenges with no ranking, posts, reports, blocks | Reports by email (SMTP) | Moderation screen |
| **Notifications** | Nine kinds, quiet hours, each optional, encrypted push on the website, scheduled by the phone itself in the iPhone and Android apps | | Push from the server to the phone apps |
| **Integrations** | Bluetooth heart rate (Chrome and Edge, and the phone apps), Apple Health export file, GPX, TCX and FIT files, Strong and Hevy history, calendar file and feed, playlist links | | Live Apple Health, Health Connect, Garmin Connect, Fitbit, watch apps |
| **iPhone and Android apps** | Same features as the website, with native reminders, rest-timer alerts, haptics, sharing, secure sign-in storage and a second copy of the logs. Works with or without a server | Store accounts, signing keys and a few decisions: see [release.md](release.md) | Watch apps, in-app purchases |
| **Accounts** | Log in and sign up pages, a recovery code for lost passwords, changing name, email and password, a profile with picture, totals, goals and milestones, friends’ profiles, devices, live sync, export, deletion | Password reset by email (SMTP) | Email verification, passkeys, two-step sign-in |
| **Payments** | None: everything is free | | The server can take subscriptions through Stripe, but the site has nothing to sell and no page for it |

## Not tested against the live service

The development environment could not reach these, so they were tested against local stand-ins that return the documented responses: Claude, Open Food Facts, USDA's API, Stripe, SMTP, and browser push services. The phone builds are tested in a browser with stand-ins for the phone's own features. Also not tested: real Bluetooth monitors, real iPhones and Android phones, Safari and Firefox, and the Docker image build. Try each before launch.
