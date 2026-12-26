# Store listing

Written for the version **without a server**. If yours has one, use the extra lines marked *With a server*.

## Text

**Name** (30 characters): Tensile: Workout and Food Log

**Subtitle, App Store** (30): Train, eat and recover better

**Short description, Google Play** (80): Plan workouts, log food and sleep, and see what helps. Works offline.

**Keywords, App Store** (100): workout,gym,strength,running,calorie,protein,macro,barcode,recipe,sleep,habit,planner,exercise

**Description**

Training, food, sleep and habits affect each other. This app keeps them in one place and explains what it suggests.

TRAIN
• A programme built around your goal, your days and the equipment you have
• 326 exercises with moving demonstrations you can turn and slow down
• Suggested weights, rest timers, supersets and personal bests
• Runs, walks, rides and hikes with a route, splits and pace

EAT
• Thousands of everyday foods, plus a barcode scanner
• Recipes, a weekly meal planner and a grocery list
• Vitamins and minerals, not only calories
• Hide the calorie number if you'd rather not see it

RECOVER
• A readiness score that shows how it was worked out
• Muscle recovery, sleep and short mobility sessions
• Rest counts as progress

KEEP GOING
• Habits and goals that don't reset when you miss a day
• A weekly report on what's working
• Reminders you control, with quiet hours

PRIVATE
• No ads and no tracking
• No account. Your logs stay on your phone
• Export or delete everything whenever you like

Barcode scanning uses Open Food Facts, a public database. Finding a new product needs a connection. Everything else works offline.

This app gives general information. It is not a medical device and does not replace advice from a doctor.

*With a server*, replace the two "Private" lines about accounts with: "An account is optional, and syncs your devices", and add: "• An AI coach that answers from your own logs, if you turn it on" and "• Train with friends. No leaderboards and no body comparisons".

## Category and age

- App Store: Health & Fitness. Google Play: Health & Fitness.
- Age questions: no violence, gambling, drugs or mature themes. Say **yes** to health or wellness topics. *With a server*, also say yes to user-generated content (posts, comments and groups) and to AI-generated answers.
- Target age on Google Play: 13 and over. Don't choose any younger group.

## Privacy answers

**Without a server.** App Store: *Data Not Collected*. The barcode or search words sent to Open Food Facts are used only to answer that request. Google Play: no data collected or shared by you. Check both against the stores' current definitions when you fill them in.

**With a server.** Everything below is linked to the person and used only to run the app. None of it is used for tracking.

| Data | App Store | Google Play |
| --- | --- | --- |
| Name, email address | Contact info | Personal info |
| Account number | Identifiers, user ID | Personal info, user IDs |
| Year of birth | Other data | Personal info, other |
| Workouts, sleep, food, measurements, check-ins | Health and fitness | Health info, fitness info |
| Routes from recorded activities | Precise location | Precise location |
| Posts, comments and coach messages | Other user content | App activity, other user content |
| Food photos sent to be identified | Photos | Photos |

- Encrypted in transit: yes. People can ask for deletion: yes, in the app and on the `/delete-account` page.
- Shared with others: coach messages and food photos go to Anthropic to be answered, after the person agrees. Say so, and say how long Anthropic keeps them under your agreement.

**Google Play's Health apps form.** Choose activity and fitness, nutrition and weight management, and sleep management. The app is not a medical device and does not use Health Connect.

**Permissions**, if a reviewer asks: camera for barcodes and photos, location only while recording an activity on screen, Bluetooth for heart-rate monitors, notifications for reminders the person switches on. There is no background location.

**Encryption, App Store.** Only standard https, so the app is marked as exempt.

## Notes for the reviewer

> No sign-in is needed. On the first screen, tap "Explore with sample data" to see the app filled in. Barcodes can be typed as well as scanned: try 3017620422003. Heart rate needs a Bluetooth monitor and is optional. Nothing is for sale in the app.

*With a server*, add a demo account that already has data, and point to reporting (the menu on a post), blocking (a person's menu) and account deletion (You, Account).

## Pictures

- `images/play-icon-512.png` and `images/play-feature-1024x500.png` for Google Play
- `npm run app:screenshots` writes the rest to `screenshots/`. They show the app's own made-up sample data
