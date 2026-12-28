# Nightfall

A co-op horror game for one to four players. In 1997 every person working at BLACKWATER STATION
vanished in one night. You've picked up a signal from it.

> IF YOU CAN HEAR THIS, DO NOT FOLLOW THE LIGHTS.

| | |
|---|---|
| ![The lay-by, behind the menu](docs/menu.jpg) | ![The Watcher, at the end of the hall](docs/watcher.jpg) |
| ![The Silent Man](docs/silent.jpg) | ![The Crawler](docs/crawler.jpg) |
| ![The Mimic](docs/mimic.jpg) | ![A table set for forty-one](docs/canteen.jpg) |
| ![The Source](docs/source.jpg) | ![The final night](docs/night.jpg) |
| ![A page of Hale's notebook](docs/evidence.jpg) | ![On a phone](docs/phone.jpg) |

These pictures are the game's real rooms, creatures and interface, drawn by a stand-in renderer.
Roblox's own lighting, shadows and particles will look different.

## Status

**It has not been run in Roblox Studio yet.** Bots play the real server and client code from start
to finish against a stand-in for the engine (see [Tests](#tests)). That finds broken logic, broken
puzzles, dead ends and layouts that don't fit. It can't tell you how the game looks, sounds or
feels. Before publishing, play it in Studio and check:

- [ ] **Darkness.** Roblox's lighting will not match the pictures exactly. The moods are in
      `src/client/World/Scenery.luau`; players also have a brightness setting.
- [ ] **Loudness.** Every sound exists, but the mix was set without hearing it. Volumes are in
      `src/shared/Config/Sounds.luau`.
- [ ] **A real phone**: frame rate, and the thumb buttons beside Roblox's own jump button.
- [ ] **A gamepad**, from the menu to the end of a chapter.
- [ ] **Two players** (Test > Clients and Servers): starting a crew, a two-person puzzle, one of
      you leaving and coming back.
- [ ] **How the creatures move** at full speed, and whether the scares land.

## Run it

1. Install [Rojo](https://rojo.space) 7.
2. `rojo build -o Nightfall.rbxl`, open that file in Roblox Studio and press Play. Or use `rojo serve`
   and sync.

Without API access Studio keeps progress in memory only, and says so in the output.

### Before publishing

- To test real saves in Studio, turn on *Enable Studio Access to API Services* under Experience
  Settings > Security. The published game needs no switch.
- Proximity voice is Roblox's own: turn it on in the experience's communication settings. The game
  works the same with or without it, and doesn't listen to anyone's microphone.
- Fill in Roblox's maturity questionnaire honestly. There is no blood, but there are loud jumpscares
  and frightening faces.

## The game

| | Chapter | What is new there |
|---|---|---|
| 1 | The Entrance | Finding a way in. The Watcher. Cameras, codes, keys. |
| 2 | The Experiments | The sleep laboratory. The Crawler listens: walk, or hide. |
| 3 | The Lower Level | Tunnels where the lit way is the wrong way. The Silent Man only moves unseen. |
| 4 | The Signal | Tracing the broadcast. The Mimic uses footsteps and voices. The False Friend uses yours. |
| 5 | The Source | A cavern that remembers the rooms above, almost. |
| 6 | The Final Night | 1997 again, everyone still here. The decision. |
| * | The Night Shift | Watch the cameras from midnight to six and put right what changes. Open Friday to Sunday, all October, and 1 to 9 November (UTC). |

- **Five endings.** Which are open to you depends on what you found. A crew decides together by vote.
- **48 pieces of evidence**, some of which only make sense after others.
- **22 achievements** (two hidden) that unlock torch beams and badges. Nothing is for sale.
- **Four optional challenges**: Nightmare, No Torch, Interference and Speedrun, with best times and
  boards.
- A director picks and spaces the scares, so no two nights are the same. It also moves small things in
  rooms you have already left.

**Comfort settings:** scares gentle, reduced or full; flashing lights off; screen shake off; separate
volumes for music, effects, voices and sudden sounds; subtitles and sound captions; brightness.

<details><summary><b>What really happened (spoilers)</b></summary>

The thing under the station keeps whatever it hears, and what it keeps exists nowhere else. On the
night of 8 to 9 November 1997, 41 staff slept beside it, and at 03:17 it had all of them. The
creatures are what it could make from what it remembered: Hale the night observer (the Watcher, who
only ever wanted to warn people), Ruth Okafor (the Crawler), Danny Voss (the Mimic) and Abel Crane
(the Silent Man). The fifth is a friend who came down with you, and whom you no longer remember.

- **Escape**: take the way up.
- **The truth**: play it all six of Marrow's tapes.
- **The wrong choice**: open the channel.
- **The secret**: find the six painted letters and say the name.
- **Stay**: take the bed that has been made up for you.

</details>

## How it is built

- `src/server/Run`: one night underground. `Run.luau` holds players, doors, puzzles and
  checkpoints; `Director.luau` paces the scares; `Nav.luau` finds routes for the creatures.
- `src/server/Run/Monsters`: how each creature thinks. `src/client/World/Bodies.luau`: how it looks and moves.
- `src/server/Chapters`: the places and the story, one file each.
- `src/server/Services`: saves, crews, boards.
- `src/client`: camera, torch, lights, sound, scares and interface.
- `src/shared/Config`: chapters, evidence, achievements and sounds.

The server decides everything that matters: where creatures are, what opens, who is taken, what is
found and saved. Clients only ask, are checked for distance and rate, and are put back if they move
faster than a person can. Chapters are built when somebody starts one and removed afterwards, and
bodies and lights are drawn only near you.

## Sounds

Every sound comes from the two professional libraries Roblox licenses for use in its games (Pro Sound
Effects and APM Music). `python3 tools/check_sounds.py` asks Roblox whether each still exists.

## Tests

`lune run tests/run` (with [Lune](https://github.com/lune-org/lune)) takes about 15 seconds. Add part
of a name to run only some, such as `lune run tests/run crawler`. Bots play every chapter and
reach every ending, meet every creature, join, leave and come back, try to cheat, and open every
screen from a small phone to a television.
