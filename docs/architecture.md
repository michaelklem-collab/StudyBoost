# Architecture

```
 browser                                    server
 ┌───────────────────────────────┐          ┌──────────────────────────────┐
 │ screens (features/*)          │          │ routes/*: auth sync ai foods │
 │ store: in memory + IndexedDB  │──sync───▶│ social push calendar billing │
 │ outbox: changes not yet sent  │◀─events──│ hub: tells open devices      │
 └──────────────┬────────────────┘          └──────────────┬───────────────┘
                └────────── packages/core: shared rules ───┘        │
                                                          Postgres (or built-in)
```

**Offline first.** Every screen reads from the device. Writes go to IndexedDB and an outbox in the same step, so nothing waits for a network. A workout in progress is saved after every change. The service worker keeps the app itself available.

**Sync.** Each record is `{collection, id, time, data}`. The server gives every accepted change the next number for that person, and a device asks for everything after the last number it saw. When two devices change the same record, the later edit wins; clocks are combined with what the server has seen, so a slow clock can't lose edits. Deletes are kept as markers. A `text/event-stream` connection tells open devices to fetch. With Postgres, several servers share these signals through `LISTEN/NOTIFY`.

**One set of rules.** `packages/core` holds validation schemas and all calculations. The browser and the server run the same schema, so a record valid on one is valid on the other. Everything there is a plain function of its inputs, which is what the unit tests rely on.

**AI.** `apps/server/src/ai.ts` calls Claude with tools that read a short summary of what the person agreed to share. Suggested workouts, meals and habits come back as cards that do nothing until accepted. Food photos return names and weight ranges only: nutrition comes from the food table, never from the model. Without a key, a rule-based coach answers, and is labelled as such.

**Food data.** About 300 everyday foods are bundled, 6,900 USDA foods load on first search, and barcodes go to Open Food Facts through the server, which caches them. Unknown nutrients stay unknown.

**Exercise animations.** Drawn live from joint angles (`motion/`) as a 3D figure, not video, so all 326 work offline, slow down and turn. Cues, steps and mistakes come from `motion/teach.ts`. Follow-along sessions are laid out second by second in `training/follow.ts` and played by `features/player.tsx`. To add filmed video, extend the exercise type and `figure/demo.tsx`.

**Adding a feature.** Add its record schema to `core/src/model/records.ts` (sync, export and backup follow from that), its rules to `core`, and a screen to `apps/web/src/features`.

**Phone apps.** `apps/mobile` holds an iPhone and an Android project made with Capacitor. They run the web app from inside the app, built with `vite build --mode native`. Everything that differs goes through `apps/mobile/src/bridge.ts`, which is loaded only in that build: `__NATIVE__` marks it and `SERVER` says whether it has a server. The apps sign in with a token kept in secure storage, because their pages come from another origin than the server; the server accepts tokens only from `NATIVE_ORIGINS` and cookies only from everywhere else. Name, id, version and privacy answers are copied into both projects by `apps/mobile/scripts/prepare.mjs`.

**Growing.** The server keeps no state in memory beyond open connections, so it can run as several copies against one Postgres. Rate limits are per copy; use a shared store if exact limits matter.
