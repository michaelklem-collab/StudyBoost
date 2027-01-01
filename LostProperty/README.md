# Lost Property

A first-person co-op comedy for one to four players, in Unreal Engine 5.9. You run the lost-property office of a railway station whose passengers lose very odd things. Shake it, poke it, weigh it, work out what it is, and give it back to the right person before they get cross.

![The office](Docs/images/room.png)

The Night Express and Moonbase Halt, where the same job is harder:

![The Night Express](Docs/images/train.png)
![Moonbase Halt](Docs/images/moon.png)

*Rendered in Blender from the game's own models and room layout. It is not a screenshot from Unreal.*

## Where this stands

**The Unreal project has not been compiled or run yet.** It was written on a machine that can't install Unreal. Expect to fix some things on the first build, and to tune how it feels once it runs.

| Part | State |
|---|---|
| Rules: objects, clues, customers, shift plans, money, unlocks | Tested with two compilers |
| 116 models, 56 sounds, three places | Tested for damage, size, direction and fit. Nobody has listened to the sounds yet |
| Difficulty and prices | Tuned with simulated players only |
| Unreal code: physics, people, events, networking, screens | Written. Checked against a stand-in for Unreal's API, which can't prove it compiles |
| Steam, voice chat, dedicated servers | Not started |

[Docs/PLAN.md](Docs/PLAN.md) has the technical plan, folder structure, architecture, asset list, checklist, and what to check first.

## Run it

You need Windows 10 or 11, about 100 GB free, and:

1. **Unreal Engine 5.9**, from the Epic Games Launcher. Versions 5.6 to 5.8 may also work.
2. **Visual Studio 2022 or 2026** with the *Desktop development with C++* and *Game development with C++* workloads. Unreal 5.9 is reported to need Visual Studio 2022 17.14 or newer and to prefer compiler 14.50. `BUILD GAME.bat` shows which compiler your copy of Unreal prefers and which you have.

Then double-click `BUILD GAME.bat`. It finds Unreal and the compiler, builds the game and opens it. If the build fails, it writes the errors to `SEND THIS BACK.txt`.

Or by hand:

1. Right-click `LostProperty.uproject` and choose *Generate Visual Studio project files*.
2. Open `LostProperty.sln`, choose *Development Editor* and *Win64*, and build. If it fails, the first error is the one that matters.
3. Open `LostProperty.uproject`. The first time, it makes one material in `Content/LostProperty/Materials`.
4. Press **Play**. The level looks empty in the editor because the room is built when the game starts.

To run it in its own window:

```
"C:\Program Files\Epic Games\UE_5.9\Engine\Binaries\Win64\UnrealEditor.exe" "C:\path\to\LostProperty.uproject" -game -windowed -ResX=1280 -ResY=720 -log
```

### Play with friends

One person chooses *Play with friends*, then *Open the station*. Their pause screen shows the address to share. Everyone else types it in and presses *Join*. Over the internet, the host has to forward UDP port 7777.

To try it on one PC, run the command above twice. Host in one window and join `127.0.0.1` in the other. Both windows use the same save file, so don't judge saved progress this way.

### Controls

| | Keyboard and mouse | Gamepad |
|---|---|---|
| Walk, look, jump | WASD, mouse, Space | Sticks, A |
| Pick up, put down | Left mouse | RT |
| Throw (hold for further) | Right mouse | LT |
| Poke, use, mend | E | X |
| Shake | F | Y |
| Turn the object | Hold R and move the mouse | Hold LB |
| Reach nearer or further | Wheel | – |
| Wave, see yourself | G, V | D-pad up, right stick click |
| Pause | Esc (P in the editor) | Menu |

Keyboard and mouse controls can be changed in the game.

## Test it

None of these need Unreal.

```
cmake -S Tests -B Tests/build && cmake --build Tests/build --config Release
ctest --test-dir Tests/build -C Release --output-on-failure   # rules, art files, sounds, balance
python3 Tests/unreal_check/check.py                           # Unreal code against a stand-in, needs clang++ and nm
```

## Add to it

**An object**
1. Add a row to `Items()` in `Source/LostProperty/Core/LPCatalog.cpp`.
2. Add a model: either a function in `Tools/blender/items.py`, or your own static mesh saved as `/Game/LostProperty/Meshes/SM_<id>`.
3. If it misbehaves, add a class in `Items/LPItemBehaviour.h` and list it in `ULPItemBehaviour::Make`.

The tests fail if it can't be told apart from another object, or if its model doesn't fit its collision shape.

**A customer:** add a row to `Personas()` in the same file, plus models named `body_<id>` and `head_<id>`.

**An event:** add a row to `Events()`, then say what happens in `Begin` and `End` in `Game/LPGameMode.cpp`.

**A place:** add a row to `Places()` in `Source/LostProperty/Core/LPPlace.cpp`, with its walls, view and colours in the same file and its light in `LightAt` in `World/LPStation.cpp`. Every place shares one floor plan.

**Equipment or a hat:** add a row to `Upgrades()`. Equipment is placed in `ALPGameMode::PlaceEquipment`.

To rebuild the art and sound:

```
pip install bpy numpy pillow
cd Tools/blender && python build.py
cd ../audio && python synth.py
```

## Credits

The models, sounds and music were made for this project by the scripts in `Tools`. Fonts are Lilita One and Nunito, both under the SIL Open Font License, included beside them.

## The trailer

`Tools/trailer` makes a one-minute trailer from the game's models, room, theme tune and sounds. People move by a copy of the rules in `LPFigure.cpp`. It's animated in Blender, so it shows what the game is meant to feel like. It isn't gameplay footage, and it says so at the end.

```
export LP_DATA=data.json                                   # Tests/build/dump_data > data.json
cd Tools/trailer
python shots.py pictures all                               # needs the bpy package. About two hours on four cores
python sound.py sound.wav
python cut.py pictures sound.wav trailer.mp4               # needs Pillow and ffmpeg
```

`shots.py pictures <name> --stills` draws three small frames of one shot, and `plan.py` lists the running order.
