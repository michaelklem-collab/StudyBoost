# Rift Rush

**Collect. Escape. Evolve.** A Roblox multiplayer game: jump through a portal from your floating
island, boop strange creatures into being your friends, survive whatever the rift does next, and
decide when to run for the exit.

| | |
|---|---|
| ![Home island](docs/home.jpg) | ![A rift](docs/rift.jpg) |
| ![The floor is slime](docs/event.jpg) | ![The twenty launch creatures](docs/creatures.jpg) |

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
- [ ] **Two players** (Test > Clients and Servers): joining a rift, bubbles, rescues, visiting.
- [ ] **Teleports with streaming**: the ground should be there when the purple curtain lifts.

## Run it

1. Install [Rojo](https://rojo.space) 7.
2. `rojo build -o RiftRush.rbxl` and open the file in Studio, or `rojo serve` and sync.
3. Press Play. Without API access, Studio keeps progress in memory only and says so in the output.

### Before publishing

- Set the server size on the Creator Dashboard. 12 is a good start; islands space themselves out.
- Turn on *Studio Access to API Services* if you want to test real saves.
- Paid cosmetics are hidden until you create Developer Products and put their ids in `products`
  in `src/shared/Config/Shop.luau`. Everything else in the shop costs coins or is earned.
- Onboarding steps (Spawned, EnteredRift, FirstFriend, FirstEvent, Escaped, FirstRealRift) and
  the coin and dust economy are logged to AnalyticsService.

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
- **Five kinds of progress**: player level, portal rank, creature evolution, island size, collection.

### Fair by design

- Nothing for sale changes a run, and nothing random is for sale.
- The odds screen calls the same functions the server rolls with, so it can't drift from the truth.
- After three rifts with nobody new, a species you haven't met is guaranteed to appear.
- Missing a day costs nothing. There are no streaks.

## Launch scope

In: Bounce Jungle (three depths), 20 creatures with 3 stages each, 5 mutations, 10 events, 3 island
tiers, 14 decorations including obstacle-course pieces, parties of six, daily missions, a daily
visitor and world modifier, a daily gift.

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
Saves are locked to one server at a time, and a player whose save can't load is asked to rejoin
rather than being given a blank one.

## Tests

Needs [Lune](https://lune-org.github.io/docs) on your PATH.

```
lune run tests/run             # all of them, about 20 seconds
lune run tests/run tutorial    # only those whose name contains "tutorial"
```

The mock checks every property against Roblox's reflection database and every remote argument
against what Roblox can send. It has no physics beyond flat ground, and no rendering or streaming.
