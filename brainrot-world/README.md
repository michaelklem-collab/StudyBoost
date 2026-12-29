# Brainrot World: Fusion Chaos

A creature-collecting park game for Roblox. Its heart is the fusion machine: two creatures go in,
and exactly the one you were shown comes out.

## Open it

1. Open `BrainrotWorld.rbxl` in Roblox Studio and press **Play**. The world is built when the game
   starts, so it looks empty before that.
2. Saving in Studio: publish the game once, then Game Settings > Security > *Enable Studio Access to
   API Services*. Without that you can play, but a red bar says that the visit is not saved.
3. Set the server size to **8 players** (Game Settings > Places). There are eight parks.

With Rojo: `rojo build -o BrainrotWorld.rbxl` or `rojo serve`.

## How far it is

| Stage | State |
| --- | --- |
| 1 Map, plots, movement | done: plaza on an island, Meme Meadows, Candy Catastrophe (level 5), day and night |
| 2 Creatures and collection | done: 28 wild creatures in two worlds, bag, index |
| 3 Fusion machine | done: 30 recipes, always shown before you confirm |
| 4 Park building | not started (creatures can be placed, the park can grow) |
| 5 NPC visitors | not started (creatures earn coins by themselves for now) |
| 6 Evolution, mutations | 8 shiny finishes are in (found in the wild, kept when fusing, only looks); evolution is not |
| 7 Events and social features | 5 events, races with a best-times board, quests, gifts and buddies to ride are in; votes and showcases are not |
| 8 Saving and security | the core is done, and covers everything above |
| 9 Premium shop | not started: nothing in the game costs Robux |
| 10 Launch | not started |

## Things to do in the game

- **Shiny ones**: 1 in 24 wild creatures has a rare finish. Fuse it and the finish stays.
- **Buddy**: pick one in the bag. It follows you, and R (or the RIDE button) puts you on its back.
- **Races**: one track in each world, ten gates, three medals.
- **Events** (`EventConfig`): the first after 2.5 minutes, then every 10 minutes. Giant Invasion,
  Rainbow World, Glitch Storm, Fusion Festival, Cosmic Parade.
- **Quests and gifts** (`RewardConfig`): three quests at a time, a gift for each day, gifts for playing.

"Pretty graphics" in the MORE window can be switched off on slow phones.

Everything was tested with the scripts in `tools/`, in a stand-in for the Roblox engine. It has not
been tested on Roblox servers or on a real phone yet.

## Where things are

- `src/config` all numbers and lists: `CreatureConfig`, `FusionConfig`, `EconomyConfig`, `WorldConfig`
- `src/shared` creature shapes (`Creatures`), how they are built (`Builder`) and moved (`Rig`)
- `src/server` one service per job; every request comes in through `SecurityService`
- `src/client` screens in `UI/`, world effects in the controllers
- `tools/check.sh` runs all checks (needs [Lune](https://lune-org.github.io/docs))

A new fusion needs three things: a shape in `Creatures` or `CandyCreatures`, an entry in `CreatureConfig` and a recipe in
`FusionConfig`. The machine, the index and the tests pick it up from there.

Creature models live in `ReplicatedStorage` as code and not in `ServerStorage`, because every
player's screen has to draw them in the previews.

## How fusion is kept safe

The client only sends two creature numbers, the recipe it was shown and a one-time number. The server
checks ownership, locks, recipe, level, materials, coins and distance, and makes the whole change on a
copy of the player's data. The copy replaces the original in one step or not at all. The same one-time
number never fuses twice. Creature numbers are never used again.
