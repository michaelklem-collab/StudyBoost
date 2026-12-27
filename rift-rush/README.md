# Rift Rush

**Collect. Escape. Evolve.** A Roblox multiplayer game: jump through a portal from your floating
island, boop strange creatures into being your friends, survive whatever the rift does next, and
decide when to run for the exit.

| | |
|---|---|
| ![Title](docs/title.jpg) | ![Skyhaven's market square](docs/skyhaven.jpg) |
| ![Home island](docs/home.jpg) | ![A rift](docs/rift.jpg) |
| ![Trading](docs/trade.jpg) | ![The journal](docs/journal.jpg) |
| ![The shop](docs/shop.jpg) | ![The twenty launch creatures, in hats](docs/creatures.jpg) |
| ![The jelly wave](docs/event.jpg) | ![Skyhaven from above](docs/town.jpg) |

These pictures come from the game's real parts and UI, drawn by a stand-in renderer. Roblox's own
lighting, shadows, avatars and particles will look different.

## Status

**It has not been run in Roblox Studio yet.** The real server and client scripts are played end to
end by bots in a headless engine mock (see [Tests](#tests)), which finds logic, data and layout
bugs. It can't tell you how the game feels. Before publishing, play it in Studio and check:

- [ ] **Sounds.** They point at files that ship with the Roblox client, and I couldn't confirm the
      names. Any that are missing stay silent. Replace them in `src/shared/Config/Sounds.luau`.
- [ ] **Movement feel**: launch pads, mushrooms, the slime floor, the jelly wave, knockback.
- [ ] **A real phone**: frame rate, thumb reach, and the BOOP button beside Roblox's jump button.
- [ ] **Two players** (Test > Clients and Servers): joining a rift, bubbles, rescues, visiting,
      and a trade from start to finish.
- [ ] **The Sky Ferry**, in the published game only. Studio can't teleport between servers.
- [ ] **The new scenery**: about 10,000 parts with a full server and a rift open. Streaming keeps
      most of that off a phone, but measure it. "Smoother play" in Settings drops the grass,
      butterflies and most particles.
- [ ] **Teleports with streaming**: the ground should be there when the purple curtain lifts.

## Run it

1. Install [Rojo](https://rojo.space) 7.
2. `rojo build -o RiftRush.rbxl` and open the file in Studio, or `rojo serve` and sync.
3. Press Play. Without API access, Studio keeps progress in memory only and says so in the output.

### Before publishing

- Set the server size on the Creator Dashboard. 12 is a good start; islands space themselves out.
- Turn on *Studio Access to API Services* if you want to test real saves.
- Set up the Robux items (below).
- Onboarding steps (Spawned, EnteredRift, FirstFriend, FirstEvent, Escaped, FirstRealRift) and
  the coin and dust economy are logged to AnalyticsService.

### Robux items

Hidden from players until you give them an id. On the Creator Dashboard, create a Developer Product
for each, then put its id beside the name in `products` in `src/shared/Config/Shop.luau`. The shop
shows whatever price you set there. In Studio, items without an id appear as "Free test" so you can
try them. The prices here are only suggestions.

| Name in `products` | What it is | Suggested Robux |
|---|---|---|
| `pack_founder` | Royal Crown, Royal Rift portal, "Rift Founder" title | 399 |
| `pack_starlight` | Star Wizard Hat, Starlight aura, VIP Aurora island theme | 299 |
| `show_fireworks` | A minute of fireworks for the whole server, with your name on it | 49 |
| `hat_crown`, `hat_wizard` | Companion hats | 149 |
| `aura_starlight`, `aura_hearts` | Auras | 129 |
| `trail_confetti` | Trail | 99 |
| `portal_royal` | Portal colours | 199 |
| `theme_candy`, `theme_aurora` | Island sky and music | 149 |

All of it is looks. Please don't add coins or creatures to this list: creatures can be traded, and
Roblox restricts trading of anything paid for with Robux, even indirectly
([policy](https://create.roblox.com/docs/production/monetization/virtual-items)).

## How it plays

- **One button.** BOOP befriends creatures, opens chests, pops friends out of bubbles.
- **Stay or go.** Heat raises the payout every 30 seconds. Escape and you keep it all, multiplied.
  Get caught by the collapse and you keep 60%.
- **Ten events**, every one seen before any repeats: Jelly Wave, Everybody Shrink, The Floor Is
  Slime, Big One, Which Way Is Down, Raining Treasure, Strange Fog, Runaway Melon, The Exit Is
  Leaving, Someone's Copying You.
- **The Drum Temple** is the big challenge. Eight drums, each quicker than the last, wake something
  Epic or better.
- **Personal loot.** Everyone in a party gets their own copy, so friends never compete. Company
  adds up to 30%, Roblox friends 10% more, and going alone has its own 10%.
- **Skyhaven**, the open town between everyone's islands: a market square, a lighthouse, a garden,
  a boutique, six townsfolk, and five lost notes to find each day. Bounce over from your island.
- **Trading.** Set up a stall, show four creatures, say who you're looking for. Only spare creatures
  can be traded. Any change clears both Ready marks, and lopsided trades get an "are you sure?".
- **Trading servers.** The Sky Ferry takes you to a server where everybody starts in the square, and
  fills the busiest one with room before opening another.
- **Pim's journal.** Twenty pages, one hidden in each rift, about the land that used to hum and the
  Whoopsie who was told it had no note. Each page lights a stone in the Great Ring over town, each
  chapter earns something to wear, and the townsfolk have more to say as you read.
- **Five kinds of progress**: player level, portal rank, creature evolution, island size, collection.

### Fair by design

- Nothing for sale changes a run, and nothing random is for sale.
- The odds screen calls the same functions the server rolls with, so it can't drift from the truth.
- After three rifts with nobody new, a species you haven't met is guaranteed to appear.
- Missing a day costs nothing. There are no streaks.

## Launch scope

In: Bounce Jungle (three depths), 20 creatures with 3 stages each, 5 mutations, 10 events, 3 island
tiers, 18 decorations including obstacle-course pieces, parties of six, daily missions, a daily
visitor and world modifier, a daily gift, Skyhaven with trading and trading servers, a 20-page
story, and hats, auras, trails, portals and titles to wear.

Left for updates: Frostfall and Glitch City (shown as locked), the other 80 creatures, weekly and
seasonal events, leaderboards.

## Where things are

```
src/shared/Config   Everything you'd tune: creatures, events, odds, prices, missions. Start here.
src/shared/Lib      Pure rules used by both sides: maps, odds, formulas, creature building.
src/server          Services (saves, rewards, islands, store) and Rift (one running expedition).
src/client          World (what you see), Ui (menus), Tutorial (the first minute).
tests               The headless engine mock, the bots, and the tests.
```

- **Add a creature**: a row in `Creatures.luau`, a body in `Shapes.luau`, its id in a world's list.
- **Add an event**: a row in `Events.luau`, its loot and creatures in `server/Rift/Events.luau`,
  its look in `client/World/EventFx.luau`.

The server owns every reward. Clients can only ask, through the list in `src/server/Requests.luau`,
which checks types and rate-limits each message. Clients do control their own movement, as in any
Roblox game, so the server watches for impossible travel and withholds loot until it stops.

A trade touches two saves, which Roblox can't write as one. So each trade is decided by one small
record written once: both saves are marked, the record is written, then both are settled. If a
server dies at any point, the next load reads the record and finishes the job the same way for both
players. The tests crash the server after every single write and count the creatures.

Saves are locked to one server at a time, and a player whose save can't load is asked to rejoin
rather than being given a blank one.

## Tests

Needs [Lune](https://lune-org.github.io/docs) on your PATH.

```
lune run tests/run             # all of them, about a minute on four cores
lune run tests/run tutorial    # only those whose name contains "tutorial"
```

The mock checks every property against Roblox's reflection database and every remote argument
against what Roblox can send. It has no physics beyond flat ground, and no rendering or streaming.
