"""Builds every model into Content/LostProperty/Meshes. Usage: python build.py [name ...]"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import items, people, places, station
from kit import write_lpm

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../Content/LostProperty/Meshes")


def models():
    yield from (f() for f in items.ALL)
    yield from people.ALL()
    yield from (f() for f in station.ALL)
    yield from (f() for f in places.ALL)


if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    os.makedirs(OUT, exist_ok=True)
    only, total, count = set(sys.argv[1:]), 0, 0
    for m in models():
        if only and m.name not in only:
            continue
        tris = write_lpm(m.finish(), os.path.join(OUT, m.name + ".lpm"))
        total, count = total + tris, count + 1
        if tris > 12000:
            print(f"heavy: {m.name} {tris} triangles")
    print(f"{count} models, {total} triangles")
