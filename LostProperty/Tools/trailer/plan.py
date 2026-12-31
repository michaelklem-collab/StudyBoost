"""The running order. Times snap to the music, which is the game's own theme at 132 beats a minute."""
FPS = 24
BEAT = 60 / 132
BAR = 4 * BEAT
# name, seconds, step (2 = a new picture every other frame: still cameras only)
SHOTS = [
    ("train", 3.5, 1), ("belt", 2.7, 1), ("bell", 1.1, 1), ("ask", 4.4, 2), ("stare", 2.4, 2),
    ("office", 2 * BAR, 1),                                                           # the music starts here
    ("shake", BAR, 1), ("poke", BAR, 1), ("weigh", BAR, 1), ("give", BAR, 1), ("wrong", 1.5 * BAR, 2), ("lights", .5 * BAR, 1),
    ("dark", 3.0, 2),                                                                 # silence
    ("overdrive", BAR, 1), ("umbrella", BAR, 1), ("gravity", 2 * BAR, 1), ("shelf", 1.5 * BAR, 1),
    ("vase", 2.9, 1), ("sorry", 3.9, 2),                                              # slow, then silence again
    ("team", 2 * BAR, 1), ("title", 2.5 * BAR, 1), ("ghost", 4.2, 2),
]


def timeline():
    out, t = {}, 0
    for name, length, step in SHOTS:
        a, t = t, t + length
        out[name] = dict(start=a, frame=round(a * FPS), frames=round(t * FPS) - round(a * FPS), step=step, length=length)
    return out, t


if __name__ == "__main__":
    shots, total = timeline()
    for k, v in shots.items():
        print(f"{k:10} {v['start']:6.2f}  {v['frames']:3} frames, {len(range(0, v['frames'], v['step']))} drawn")
    print(f"{total:.1f} s, {sum(len(range(0, v['frames'], v['step'])) for v in shots.values())} pictures")
