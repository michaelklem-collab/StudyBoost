#!/usr/bin/env python3
"""Creates everything the Robux shop sells as developer products on Roblox.

  export ROBLOX_API_KEY=...        # Creator Dashboard > Open Cloud > API keys,
                                   # "developer-products" read + write for your game
  python3 tools/setup-shop.py --universe 1234567890

The universe id is on create.roblox.com: your game > the three dots > Copy Universe ID.
Names and prices come from src/shared/Defs/Shop.luau. A product that is already there is
left alone, so the script can be run again. The game finds the products by their names.
"""
import argparse, json, os, re, sys, urllib.error, urllib.parse, urllib.request, uuid
from pathlib import Path

SHOP = Path(__file__).resolve().parent.parent / "src/shared/Defs/Shop.luau"
API = os.environ.get("ROBLOX_API", "https://apis.roblox.com")


def items():
    text = SHOP.read_text()
    out = []
    for name, robux in re.findall(r'\{ name = "([IV]+)",.*?robux = (\d+) \}', text):
        if name != "I":
            out.append((f"Tier {name} vehicle", int(robux), "Unlocks one vehicle of this tier for ever."))
    part = text[text.index("Shop.PACKS = {"):text.index("Shop.ITEMS = ")]
    for line in part.splitlines():
        m = re.search(r'name = "([^"]+)".*?robux = (\d+)', line)
        if m:
            c, t = re.search(r"credits = (\d+)", line), re.search(r'text = "([^"]+)"', line)
            out.append((m[1], int(m[2]), f"{int(c[1]):,} credits to unlock vehicles with." if c else t[1] if t else m[1]))
    return out


def call(key, path, body=None, kind=None):
    req = urllib.request.Request(API + path, data=body, headers={"x-api-key": key})
    if kind:
        req.add_header("Content-Type", kind)
    try:
        with urllib.request.urlopen(req, timeout=60) as r:
            return json.load(r)
    except urllib.error.HTTPError as e:
        why = e.read().decode(errors="replace")[:400]
        tip = "\nThe key needs developer-products read and write for this game." if e.code in (401, 403) else ""
        sys.exit(f"Roblox refused the request ({e.code}): {why}{tip}")
    except urllib.error.URLError as e:
        sys.exit(f"Could not reach Roblox: {e.reason}")


def existing(key, base):
    names, token = set(), None
    while True:
        q = {"pageSize": 50, **({"pageToken": token} if token else {})}
        page = call(key, f"{base}/creator?{urllib.parse.urlencode(q)}")
        names |= {p["name"].strip().lower() for p in page["developerProducts"]}
        token = page.get("nextPageToken")
        if not token:
            return names


def create(key, base, name, robux, text):
    edge = uuid.uuid4().hex
    fields = {"name": name, "description": text, "isForSale": "true", "price": str(robux)}
    body = "".join(f'--{edge}\r\nContent-Disposition: form-data; name="{k}"\r\n\r\n{v}\r\n' for k, v in fields.items())
    return call(key, base, (body + f"--{edge}--\r\n").encode(), f"multipart/form-data; boundary={edge}")


def main():
    a = argparse.ArgumentParser(description="Creates the products of the Robux shop.")
    a.add_argument("--universe", type=int, help="universe id of the published game")
    a.add_argument("--dry-run", action="store_true", help="only list what would be created")
    o = a.parse_args()
    todo = items()
    if len(todo) < 5:
        sys.exit("Could not read the products from Shop.luau")
    if o.dry_run:
        for name, robux, text in todo:
            print(f"{robux:5} Robux  {name}  ({text})")
        return
    key = os.environ.get("ROBLOX_API_KEY")
    if not o.universe or not key:
        sys.exit("Set ROBLOX_API_KEY and pass --universe (see the top of this file).")
    base = f"/developer-products/v2/universes/{o.universe}/developer-products"
    have = existing(key, base)
    for name, robux, text in todo:
        if name.lower() in have:
            print(f"{name}: already there")
        else:
            print(f"{name}: created, id {create(key, base, name, robux, text)['productId']}, {robux} Robux")
    print("Done. In the game: HOST > ROBUX SHOP: SET UP > LOOK AGAIN, or just start a new server.")


if __name__ == "__main__":
    main()
