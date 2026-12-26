# Feature status

**Working**: usable now, covered by tests or checked by hand in a browser. **Needs setup**: built and tested against stand-ins, waiting for a key. **Planned**: not built, and the app says so.

| Area | Working | Needs setup | Planned |
| --- | --- | --- | --- |
| **Design** | Dark and light themes, phone, tablet and desktop layouts, arrange or hide Today's cards, installable, keyboard and screen-reader use, reduced motion | | |
| **Website** | Front page with a live demonstration, prices, questions and policies. It is what visitors see before they start | | |
| **Coach** | Rule-based coach with reasons, clearly labelled as not AI | Claude coach that reads what you allow and proposes workouts, meals and habits you accept or ignore | |
| **Workouts** | 326 exercises with filters, your own exercises, templates, supersets, circuits, drop sets, warm-ups, rest timers, last-time figures, records, volume, calendar, history, plate and warm-up help, mid-workout changes, everything offline | | |
| **Running and riding** | GPS recording with route, splits and pace, manual entry | | Background recording with the screen locked |
| **Programmes** | Generated from goal, level, kit, days, time and sore areas; adapts to results, effort, sleep and missed days; lighter weeks; swap anything | | |
| **Technique library** | Live 3D-style animation for every exercise, steps, mistakes, tips, easier and safer options | | Filmed video |
| **Food** | 6,900 USDA foods, recipes, saved meals, 29 nutrients where data exists, water, day and week views, calories can be hidden | Barcodes and packaged foods from Open Food Facts (needs internet access from the server), USDA branded foods (key), meal photos and label reading (Claude) | |
| **Meals** | 69 recipes, week planner and grocery list by diet, allergy, budget and time, ingredient swaps | Claude suggestions | |
| **Goals and habits** | Eight goal types, a plan across training, food, sleep and habits, milestones, habits without streak-shaming | | |
| **Progress** | Consistency, strength trends, volume, records, badges, weekly report, private photos kept on the device | Report written by Claude | |
| **Recovery** | Sleep, check-ins, readiness with its reasoning shown, muscle recovery map, 10 mobility routines, breathing, short reads | | |
| **Community** | Friends, partners, groups, shared challenges with no ranking, posts, reports, blocks | Reports by email (SMTP) | Moderation screen |
| **Notifications** | Nine kinds, quiet hours, each optional, encrypted push on the website, scheduled by the phone itself in the iPhone and Android apps | | Push from the server to the phone apps |
| **Integrations** | Bluetooth heart rate (Chrome and Edge, and the phone apps), Apple Health export file, GPX, TCX and FIT files, Strong and Hevy history, calendar file and feed, playlist links | | Live Apple Health, Health Connect, Garmin Connect, Fitbit, watch apps |
| **iPhone and Android apps** | Same features as the website, with native reminders, rest-timer alerts, haptics, sharing, secure sign-in storage and a second copy of the logs. Works with or without a server | Store accounts, signing keys and a few decisions: see [release.md](release.md) | Watch apps, in-app purchases |
| **Accounts** | Sign-up, devices, live sync, export, deletion | Password reset (SMTP) | Email verification, passkeys, two-step sign-in |
| **Premium** | Everything unlocked until payments are set up | Monthly and yearly plans through Stripe, from one key ([website.md](website.md)): larger AI allowance, 6-month and 1-year trends, Claude's weekly report | |

## Not tested against the live service

The development environment could not reach these, so they were tested against local stand-ins that return the documented responses: Claude, Open Food Facts, USDA's API, Stripe, SMTP, and browser push services. The phone builds are tested in a browser with stand-ins for the phone's own features. Also not tested: real Bluetooth monitors, real iPhones and Android phones, Safari and Firefox, and the Docker image build. Try each before launch.
