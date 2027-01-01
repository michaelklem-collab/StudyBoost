# Plan

1. [Technical plan](#1-technical-plan)
2. [Folder structure](#2-folder-structure)
3. [Gameplay architecture](#3-gameplay-architecture)
4. [Assets](#4-assets)
5. [Checklist](#5-checklist)

## The game in one paragraph

A train arrives and leaves objects on a belt. Customers come to three windows and describe what they lost, badly. Looking at an object tells you its shape and colour. Shaking, poking and weighing tell you the rest, and some things only show themselves if you watch. Put the right object in front of the right person. The objects have habits: the duck gets louder every time it's squeezed, the clock moves whatever is near it, the vase breaks if things get noisy, and the birdcage's song calms the vase down. The aim is trouble that comes from objects affecting each other, not from random punishment.

## 1. Technical plan

| Decision | Why |
|---|---|
| Unreal Engine 5.9, C++ | You asked for Unreal. 5.9 is the version you use. Object physics and server-run multiplayer are built in |
| Rules in plain C++ with no Unreal in them (`Core/`) | They can be tested in seconds, anywhere, and the server and tests run the same code |
| The room, input and screens are built in code | No binary level or Blueprint files, so changes can be reviewed and merged. The cost is that you can't move furniture in the editor. Positions are in `LPLayout.h` |
| Models and sounds are plain files loaded at start | Nothing to import. A mesh named `SM_<name>` replaces any of them, so an artist can take over one piece at a time |
| Listen server: one player hosts | No server costs, and it suits groups of friends |
| Join by address for now | Steam comes after the game is fun. See phase 5 |

**Physics over the network.** The host simulates every object. The person holding an object also applies their own pull on their machine, so it should feel immediate, and Unreal's *predictive interpolation* settles the difference. To compare without it, add `bPredictCarry=False` under `[/Script/LostProperty.LPGrabbable]` in `Config/DefaultGame.ini`. This is the riskiest unproven part, so test it early with simulated lag.

**Budgets.** At most 64 loose objects, 4 players and 3 customers at the windows. The models total about 205,000 triangles.

**Known trade-offs**
- Models are built while the game loads, so they have no Lumen or Nanite data. Lighting is direct light plus sky.
- Objects pass through people, so nobody is shoved around by their own suitcase. A hard throw still knocks people over.
- Only the host's progress counts in a shared session.
- Screen text is in English. On-screen labels use Unreal's text system, but jokes and clues are plain text in `LPCatalog.cpp`.

## 2. Folder structure

```
LostProperty/
  LostProperty.uproject
  Config/                     maps, rendering, physics, network rates, packaging
  Content/
    LostProperty/Meshes       88 models (.lpm, a small format read by Core/LPMesh)
    LostProperty/Audio        49 sounds (.wav)
    LostProperty/Fonts
    Python/init_unreal.py     makes the one material the first time the editor opens
  Source/LostProperty/
    Core/                     the rules. No Unreal
    Art/                      loads models, paint and sound
    Items/                    carrying, objects, and how each one misbehaves
    People/                   staff, customers, and their animated bodies
    World/                    the building and its equipment
    Game/                     running a shift, shared state, input, saving, hosting and joining
    UI/                       screens and heads-up display
  Tests/                      rules tests, simulated players, the Unreal stand-in check
  Tools/blender               scripts that make the models and the pictures in Docs/images
  Tools/audio                 script that makes the sounds and music
  Docs/
```

## 3. Gameplay architecture

```
          Core (plain C++)                      Unreal, on the host                   Unreal, on every machine
  PlanShift    when things happen   ─┐
  PackTrain    what is delivered    ─┼─▶ ALPGameMode  runs the shift ──copies──▶ ALPGameState ──▶ SLPHud, SLPScreens
  MakeRequest  who wants what       ─┤      │                                      requests, clock, money, event
  Ledger       serving and money    ─┘      ├─ spawns ALPItem ───────────────────▶ position, state, what staff know
  Profile      saving and unlocks           │     └─ ULPItemBehaviour (host only)
                                            └─ spawns ALPCustomer ──route + time─▶ each machine works out the walk
```

- **The host decides everything.** Players send requests such as "grab this" or "poke that". The host checks distance and state before acting.
- **Every customer can be solved.** `MakeRequest` only finishes when the full set of clues rules out every different object in the room.
- **Every test tells you something.** If an object does nothing when shaken, "makes no sound" is itself a fact a customer can mention.
- **A mistake costs patience and earns a clue** that rules out what you just offered.
- **Events warn you first** over the tannoy, 5 to 8 seconds ahead. Shelves creak before they fall.
- **Behaviours affect each other through a few shared ideas**: `Noise`, `Shove`, `IsMetal`, `IsMuffled`. A new object that uses them joins in with the rest.
- **People leaving** drop what they're holding, and their place is free for somebody else. There can be up to four players, and they can join during a shift. If the host leaves, everyone returns to the menu.

## 4. Assets

![Objects](images/items.png)

**Objects (22).** Each has its own model, sounds, facts to find and value.

| Object | What it does | Object | What it does |
|---|---|---|---|
| Rubber duck | Louder each time. The eighth squeak launches it | Leaky jar | Drips slippery puddles |
| Stubborn suitcase | Opens and hops about | Trumpet | Blows light things away. Upsets the vase |
| Indecisive box | Weighs 1.5 to 46 kg | Empty birdcage | Sings, and calms the vase |
| Ambitious umbrella | Opens and floats, taking you with it | Cactus | You can only hold it for a while |
| Copycat robot | Does what the nearest person does | Bowling ball | Rolls. Heavy |
| Meddling clock | Moves whatever is near it | Snow globe | Sloshes |
| Bag of bags | Contains bags | Teapot | Rattles |
| Nervous vase | Breaks from knocks, pokes and noise | Briefcase | Easily mistaken for the suitcase |
| Clingy magnet | Collects metal things | Single boot | Smells |
| Shy gnome | Creeps up on you when nobody is looking | Loyal boomerang | Comes back to whoever threw it |
| Excitable extinguisher | Takes off. Mops up slime | Party ball | Everybody dances, whether they like it or not |

![People](images/people.png)

**People.** Staff in four colours, six kinds of customer and an inspector. Bodies are separate parts animated in code.

**Places (3).** Central Station, the Night Express (loose things and people slide on the bends) and Moonbase Halt (three tenths of the gravity). Chosen at the notice board between shifts. They share one floor plan, so nothing has to load: each machine swaps the walls, view, colours and light when `ALPGameState::Place` changes.

**The cannon.** Fires up to three things, or people, from its tray. The barrel sweeps by itself, so the skill is in the timing. Anything a customer catches in mid-air pays £6 extra.

**Events (10).** Power cut, belt overdrive, bumper train, shelf collapse, gravity hiccup, inspection, mystery shipment, wet floor, ducks, raccoon. The raccoon takes the nearest loose thing out through the belt hatch. Hit it or shoo it for £5. What it gets away with comes back on the belt afterwards.

**Effects.** Puffs, stars, shards, confetti, coins, notes and comic-book noise lines. Small meshes moved by `ALPBits`, set off by the same messages as the sounds.

**First shift.** `FLPGuide` watches what a new player is doing and tells them the next step, with an arrow. It stops after one full shift.

**Streaks.** Three or more right in a row pay an extra tip each, up to £10. A mistake, a breakage handed over or a customer giving up starts it again.

**Unlocks (8).** Trolley, scanner arch, quiet cupboard, spare fuse and four hats. All are bought with money earned in the game.

**Room.** Walls, roof, counter, windows, belt, four shelves, scale, breaker, notice board, bell, lamps, benches, clock, posters, plants, platform and train.

**Sound (56 files).** Knocks for six materials, object and event sounds, wordless voices, a room loop, and two music loops that layer together when things go wrong.

**Wanted later:** a proper logo, a music pass by a composer, more customers.

## 5. Checklist

`[x]` tested here. `[~]` written, but never run in Unreal. `[ ]` not started.

### Phase 1. Foundation
- [ ] **Build it in Unreal and fix what the first build finds**
- [x] Rules core with tests
- [x] Models, sounds and room layout
- [~] Walking, grabbing, carrying, turning, throwing
- [~] Belt, shelves, scale, counter, customers, score, report, saving
- [~] Menu, settings, changing keys, heads-up display

### Phase 2. Fun
- [ ] **Play it for an hour and tune the feel**: grip, throw power, walking speed, belt speed, how loud things are
- [ ] Watch three people play for the first time without helping them
- [~] 17 object behaviours, 10 events, 3 places, a cannon, 6 customers, 8 unlocks
- [x] Difficulty and prices against simulated players
- [ ] Remove whatever isn't funny

### Phase 3. Multiplayer
- [~] Hosting, joining, carrying together, joining late, leaving
- [ ] **Test with two PCs, then with `NetEmulation.PktLag 80` and `NetEmulation.PktLoss 2`**
- [ ] Test four players with 64 objects, and measure bandwidth
- [ ] Return to the same place and slot after a dropped connection

### Phase 4. Polish
- [ ] Mix the sound by ear
- [ ] Lighting pass in the engine
- [ ] More objects and customers. An object nobody can see. Riding the belt
- [ ] Colour-blind check, text size, captions for sounds that matter
- [ ] Profile on a modest PC. Aim for 60 frames a second at 1080p

### Phase 5. Steam
- [ ] Steam friends, invites and relay, so nobody has to forward a port
- [ ] Achievements, cloud saves, Steam Input
- [ ] Store page, trailer, a demo for Next Fest

Steam is last on purpose. If two friends don't laugh in the first ten minutes, it won't matter how easily they can invite each other.

### What to check first in Unreal

In this order, because each depends on the one before:

1. **It compiles.** The likeliest trouble is an engine function whose name or arguments have changed. Those calls are concentrated in `Art/LPArt.cpp` (building meshes) and `UI/`.
2. **You can see the room.** If everything is a grey cube, look for `No usable model` in the log.
3. **Colours are right.** If they are all grey, the material wasn't made. Check that `Content/LostProperty/Materials/M_LP` exists.
4. **Sound plays and stops.** Sounds are generated from memory, and one that never stops would be a mistake in `ULPSound`.
5. **Carrying feels good alone.** The numbers are in `Core/LPGrab.h`.
6. **Carrying feels good as a guest.** If held objects jitter, turn off `bPredictCarry`. Then try *Project Settings > Physics > Replication > Enable Physics Prediction*, which may be needed.
