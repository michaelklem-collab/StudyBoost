# Privacy and safety

| Data | Where it is |
| --- | --- |
| Everything, without an account | Only on the device |
| Workouts, food, sleep, habits, goals, settings | Device, and the server once signed in |
| Answers from setup | Part of the profile, so on the device, and the server once signed in. For the question about health reasons to take it easy, only yes or no is kept, never which reason |
| Progress photos | Only on the device. Never uploaded, synced or sent to AI. Hidden until asked for, no reminders for under-18s, and no scoring of bodies |
| Heart rate from Bluetooth, imported health files | Read on the device; only the resulting records sync |
| Camera rep counter | The picture is looked at on the device and dropped. The body tracker is served from our own address, and the part of it that reports usage to Google is removed at build time (the build fails if it comes back). The content security policy blocks it as well |
| Street maps | Off until someone presses Show streets. Then the device loads map pictures from OpenStreetMap, which sees its internet address and the area looked at |
| Share pictures | Drawn on the device. A route is shown as a shape without a map, and weights are left out |
| Food photos | Recognised on the device. Kept only there, next to the meal, and only if the person wants. Sent to Claude only when "Identify foods" is pressed; not stored by this server |
| Profile picture and the line about you | Part of the profile: on the device, and the server once logged in. Never shown to anyone else |
| Coach messages | Sent to Claude with a short summary the person can narrow by topic; saved on the device, and synced once signed in |
| A second copy of the logs in the phone apps | In the app's private files, in case the phone clears web storage. Deleted by "Delete everything on this device". The phone's own backup may include it |
| Barcodes, food searches | Sent to Open Food Facts or USDA by the server, with nothing about the person. Phone apps without a server ask Open Food Facts directly, so it sees the phone's internet address |

- AI is off until agreed to. Name, email, photos, notes and location are never included.
- Community is optional and starts private. People under 18 can't be found by search. There is no weight, photo or ranking anywhere in it.
- Settings include a full export and account deletion. Deletion is immediate and cancels any subscription.
- Passwords are hashed with scrypt. The recovery code is random, shown once, kept only as a hash, and works once. Session tokens are kept as hashes on the server, in `HttpOnly` cookies on the website, and in the Keychain or Android Keystore in the phone apps; requests from other sites are refused; responses carry a strict content security policy.
- Records are readable by whoever runs the database. Encrypt its disk and backups. There is no end-to-end encryption.
- Email addresses aren't verified yet.

**Before opening to the public:** have the built-in privacy policy (`packages/core/src/legal.ts`) checked for your country (this is health data under GDPR and similar laws), check the minimum age, decide who reads reports about posts, and set up database backups.

**Healthy by design.** Energy targets have a floor, there are no weight-loss targets or challenges, missed days aren't scolded, the calorie figure can be hidden, and rest counts as progress. The coach is told to point to a professional for pain, disordered eating or medical questions.
