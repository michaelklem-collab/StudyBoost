# The Thing That Remembers

A slow psychological horror game for Roblox. Twelve chapters, four endings, 1 to 4 players.
*Some things should remain forgotten.*

## Open it

1. Open `TheThingThatRemembers.rbxl` in Roblox Studio and press **Play**. The rooms are built when a
   chapter starts, so the place looks empty before that.
2. Publish the game once, then Game Settings > Security > *Enable Studio Access to API Services*.
   Without it you can play, but nothing is saved.
3. Set the server size to **4 players** (Game Settings > Places).

With Rojo: `rojo build -o TheThingThatRemembers.rbxl` or `rojo serve`.

## Robux

Only looks can be bought: lens colours, jackets, picture styles, menu backgrounds, a name tag and one pack
with all of them. Nothing gives light, time, safety or story. Four more looks are earned by playing.
`michaplay15` owns everything for free (`FREE_ACCESS` in `src/shared/ShopData.luau`).

The products have to exist on Roblox before anybody can buy them:

    export ROBLOX_API_KEY=...            # Open Cloud key, developer-products read + write
    python3 tools/setup-shop.py --universe <universe id>

`--dry-run` only lists names and prices. The game finds the products by their names.

## Sound

- **Voices** are Roblox's own text to speech, one voice for each person. Roblox allows only a few new lines a
  minute, so the lines are ordered ahead. A line that is late is murmured. Subtitles are always there.
- **Sounds**: 52 of our own are in `audio/` (made by `tools/make-audio.py`). Until they are uploaded, the game
  uses sounds that come with Roblox, which is clearly weaker. To upload them:

      export ROBLOX_API_KEY=...          # Open Cloud key, assets read + write
      python3 tools/upload-audio.py --user <your user id>
      rojo build -o TheThingThatRemembers.rbxl

  Roblox limits the uploads per month. Run it again later; it goes on where it stopped.

## Keys

| | Keyboard | Gamepad |
| --- | --- | --- |
| Torch / new battery | F / R | Y / D-pad up |
| Crouch / run | C / Shift | B / L3 |
| Use, step out of a hiding place | E | X |
| Bag and documents / hint / pause | Tab / H / P | D-pad down / D-pad left / Select |

Phones get buttons on the screen.

## The thing

It is on the server, walks with path finding, and never moves while somebody looks at it, except when it
hunts, and a hunt is always announced. It is rare: most sounds lead to nothing. `HorrorDirector` remembers how you
play (whether you look back, hide, stay long or run) and chooses what happens next. Being taken costs you the way
back to the last safe place, never a document or a puzzle.

## Where things are

- `src/shared/Story` chapters, documents, films, who speaks with which voice
- `src/shared/World` rooms, furniture, people, all made of parts
- `src/server` `ChapterManager`, `StoryManager`, `HorrorDirector`, `MonsterAI`, `PuzzleManager`,
  `InventoryManager`, `MultiplayerManager`, `SaveManager`, `Shop`
- `src/client` camera, torch, sound, effects, films and the screens in `Ui/`
- `tools/check.sh` runs all checks (needs [Lune](https://lune-org.github.io/docs))

## Tested, and not tested

The checks play all twelve chapters to all four endings in a stand-in for the Roblox engine: every puzzle,
every door that matters, saving, four players, the monster's rules, every screen on PC and phone size. The game
has **not** been played on Roblox itself yet, and nobody has listened to the sounds. A first playthrough is
estimated at two to three hours, not measured with real players.
