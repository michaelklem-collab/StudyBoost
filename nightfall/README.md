# Nightfall

A co-op horror game for one to four players. In 1997 every person working at BLACKWATER STATION
vanished in one night. You've picked up a signal from it.

> IF YOU CAN HEAR THIS, DO NOT FOLLOW THE LIGHTS.

| | |
|---|---|
| ![Blackwater Halt, behind the menu](docs/menu.jpg) | ![The Watcher, at the end of the hall](docs/watcher.jpg) |
| ![The Silent Man](docs/silent.jpg) | ![The Crawler](docs/crawler.jpg) |
| ![The Mimic](docs/mimic.jpg) | ![A table set for forty-one](docs/canteen.jpg) |
| ![The Source](docs/source.jpg) | ![The final night](docs/night.jpg) |
| ![When you turn round](docs/behind.jpg) | ![Overhead](docs/ceiling.jpg) |
| ![A page of Hale's notebook](docs/evidence.jpg) | ![On a phone](docs/phone.jpg) |
| ![Screamers and prop guns, as Studio shows them](docs/shop.jpg) | ![The lobby, bay 2 leaving](docs/lobby.jpg) |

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
- [ ] **Two players** (Test > Clients and Servers): getting on the same bus, starting a crew, a two-person puzzle, one of
      you leaving and coming back.
- [ ] **A prank and a shot between two players**: that the screamer lands, the gun is loud enough but
      not painful, and turning pranks off silences both.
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
  and frightening faces, and players can buy prop guns that fire blanks.
- Set up the Robux items (below).

### Robux items

Things for frightening friends, all bought once and kept: five **screamers** (a sixth is free), four
**prop guns** that fire blanks, and a pack of each. In Studio they show as "Free test", so
everything can be tried. In the published game they say "Not yet" until they exist on Roblox.

The game finds them **by name**, so there are no ids to copy. Names, descriptions and suggested prices
are in `listing` in `src/shared/Config/Pranks.luau`. Either create Developer Products with exactly
those names on the Creator Dashboard, or let the script do it:

```
python3 tools/products.py                          # shows the list, touches nothing
python3 tools/products.py --universe 123           # shows what is missing on Roblox
python3 tools/products.py --universe 123 --create  # creates what is missing
```

It needs an Open Cloud API key with developer-product read and write permission in `ROBLOX_API_KEY`.
Products can't be deleted afterwards, only taken off sale.

The rules, all enforced by the server and covered by tests:

- **No pay to win.** Guns hurt nobody, push nobody, and nothing down there hears them.
- **Only your own crew** can be pranked, and anyone can switch pranks off in Settings, which also
  silences other people's guns.
- **Never unfairly.** Not while hiding, being hunted, just caught, or on a speedrun; one screamer every
  25 seconds from anybody, and nobody is got twice in a minute.
- Pranks obey the victim's own comfort settings, and they are told who did it.
- A purchase is saved before Roblox is told it went through, and is never handed over twice.

Press **H** (gamepad: right on the D-pad; phone: PRANKS) to use them. **Click**, R2 or FIRE to
shoot, **G** to put the gun away.

## The lobby

**Blackwater Halt**, a night-bus station beside the campfire, on the way to the station gate. *Enter the
lobby* on the title screen puts you in it, and everyone comes back to it after a chapter.

- **Four buses.** Walking onto one starts a crew or joins the one waiting there; walking off leaves it.
  The first on board picks the chapter and challenges at the machine by the driver, and can keep others
  out with the button by the door. The doors come down, and five seconds later you're there.
- **The departures board** shows every bus, who is on it and how many are underground.
- **Information** lists all crews, including ones already underground that you can join.
- **Lost Property** sells the screamers and prop guns.
- **The Archive** has your evidence pinned up, your endings framed, keepsakes to wear, and the quickest
  times for each chapter.
- A photo booth, a telephone that sometimes rings, and a sign saying when the Night Shift opens.

The title screen still does all of this without walking anywhere. Nothing hunts you here.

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
- **22 achievements** (two hidden) that unlock torch beams and badges. Those are earned, never sold.
- **Four optional challenges**: Nightmare, No Torch, Interference and Speedrun, with best times and
  boards.
- A director picks and spaces the scares, so no two nights are the same. It also moves small things in
  rooms you have already left, stands behind you while you read, and looks into your locker.

**Comfort settings:** scares gentle, reduced or full; flashing lights off; screen shake off; separate
volumes for music, effects, voices and sudden sounds; subtitles and sound captions; brightness; and
pranks from friends on or off.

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
- `src/server/World/Lobby.luau` is the lobby; `src/server/Services/Halt.luau` runs its buses and boards.
- `src/server/Services`: saves, crews, boards, purchases and pranks.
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

`lune run tests/run` (with [Lune](https://github.com/lune-org/lune)) takes under a minute. Add part
of a name to run only some, such as `lune run tests/run crawler`. Bots play every chapter and
reach every ending, meet every creature, join, leave and come back, prank each other, buy things, try to cheat, and open every
screen from a small phone to a television.
