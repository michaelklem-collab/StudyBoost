"""Builds every model into Content/Flight/Meshes. Usage: python build.py [name ... | file:plane]"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import importlib
from kit import write_ffm

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../Content/Flight/Meshes")
FILES = ("items", "people", "plane", "parts", "world", "stage")


def models(files):
    for name in files:
        mod = importlib.import_module(name)
        if name == "people":
            yield from mod.ALL()
            continue
        for f in mod.ALL:
            yield f()
        for f in getattr(mod, "MANY", []):
            yield from f()


if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    os.makedirs(OUT, exist_ok=True)
    args = sys.argv[1:]
    files = [a[5:] for a in args if a.startswith("file:")] or FILES
    only, total, count = {a for a in args if not a.startswith("file:")}, 0, 0
    for m in models(files):
        if only and m.name not in only:
            continue
        tris = write_ffm(m.finish(), os.path.join(OUT, m.name + ".ffm"))
        total, count = total + tris, count + 1
        if tris > 9000:
            print(f"heavy: {m.name} {tris} triangles")
    print(f"{count} models, {total} triangles")
