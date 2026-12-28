#!/usr/bin/env python3
"""Asks Roblox about every sound in Sounds.luau: is it still there, is it audio,
who made it, and may other people's games use it?

    python3 tools/check_sounds.py

Exits with 1 if anything is missing. Needs only Python and an internet connection.
"""
import json
import pathlib
import re
import sys
import urllib.request

FILE = pathlib.Path(__file__).parent.parent / "src/shared/Config/Sounds.luau"
URL = "https://apis.roblox.com/toolbox-service/v1/items/details?assetIds="
AUDIO = 3


def ask(ids):
    with urllib.request.urlopen(URL + ",".join(map(str, ids)), timeout=30) as reply:
        return json.load(reply)["data"]


def main():
    ids = sorted({int(n) for n in re.findall(r"\b\d{8,}\b", FILE.read_text())})
    found = {}
    for i in range(0, len(ids), 30):
        for item in ask(ids[i : i + 30]):
            found[item["asset"]["id"]] = item
    bad, makers = [], {}
    for n in ids:
        item = found.get(n)
        if item is None:
            bad.append(f"{n}: not in the Creator Store")
            continue
        if item["asset"].get("typeId") != AUDIO:
            bad.append(f"{n}: is not a sound ({item['asset'].get('typeId')})")
        name = item["creator"]["name"]
        makers[name] = makers.get(name, 0) + 1
    print(f"{len(ids)} sounds, {len(ids) - len(bad)} fine")
    for name, count in sorted(makers.items(), key=lambda pair: -pair[1]):
        print(f"  {count:4}  {name}")
    for line in bad:
        print("  BAD ", line)
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
