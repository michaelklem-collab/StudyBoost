#!/usr/bin/env python3
"""Creates the game's Developer Products on Roblox, from the list in src/shared/Config/Pranks.luau.

    python3 tools/products.py                          shows the list, touches nothing
    python3 tools/products.py --universe 123           shows what is missing on Roblox
    python3 tools/products.py --universe 123 --create  creates what is missing

Needs an Open Cloud API key for the experience, with the developer-product read and write
permissions, in the environment variable ROBLOX_API_KEY. Products that exist already, by
name, are left alone, so running it twice is safe. Roblox has no way to delete a product,
only to take it off sale, so look at the list first. The game finds the products by name.
"""

import argparse
import json
import os
import re
import sys
import time
import urllib.error
import urllib.request
import uuid
from pathlib import Path

API = os.environ.get("ROBLOX_API", "https://apis.roblox.com") + "/developer-products/v2/universes/{}/developer-products"
LIST = Path(__file__).resolve().parent.parent / "src/shared/Config/Pranks.luau"


def wanted():
    row = r'\{ product = "(\w+)", name = "([^"]+)", text = "([^"]+)", robux = (\d+) \}'
    items = [(name, text, int(price)) for _, name, text, price in re.findall(row, LIST.read_text(encoding="utf-8"))]
    if not items:
        sys.exit(f"No products found in {LIST}")
    return items


def call(url, form=None):
    headers = {"x-api-key": os.environ.get("ROBLOX_API_KEY", ""), "Accept": "application/json", "User-Agent": "nightfall-products"}
    body = None
    if form:
        edge = uuid.uuid4().hex
        headers["Content-Type"] = f"multipart/form-data; boundary={edge}"
        body = "".join(f'--{edge}\r\nContent-Disposition: form-data; name="{k}"\r\n\r\n{v}\r\n' for k, v in form.items())
        body = (body + f"--{edge}--\r\n").encode("utf-8")
    for attempt in range(5):
        try:
            with urllib.request.urlopen(urllib.request.Request(url, body, headers), timeout=30) as answer:
                return json.load(answer)
        except urllib.error.HTTPError as problem:
            # Too many requests: nothing was made, so waiting and asking again is safe.
            if problem.code == 429 and attempt < 4:
                time.sleep(2 ** (attempt + 1))
                continue
            sys.exit(f"Roblox answered {problem.code}: {problem.read().decode('utf-8', 'replace')[:400]}")
        except urllib.error.URLError as problem:
            sys.exit(f"Couldn't reach Roblox: {problem.reason}. Run this again to see what exists.")


def existing(universe):
    """Every product's name in lower case. Stops rather than guess if the answer looks odd."""
    names, page = set(), None
    while True:
        answer = call(API.format(universe) + "/creator" + (f"?pageToken={urllib.request.quote(page)}" if page else ""))
        lists = [value for value in answer.values() if isinstance(value, list)] if isinstance(answer, dict) else []
        if len(lists) != 1 or any("name" not in item for item in lists[0]):
            sys.exit("Roblox's list of products has a shape this script doesn't know, so it won't risk making doubles.")
        names |= {item["name"].lower() for item in lists[0]}
        after = answer.get("nextPageToken")
        if not after:
            return names
        if after == page:
            sys.exit("Roblox keeps sending the same page, so this script won't risk making doubles.")
        page = after


def main():
    options = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    options.add_argument("--universe", type=int, help="the experience's universe id")
    options.add_argument("--create", action="store_true", help="create what is missing")
    options = options.parse_args()
    if options.create and not options.universe:
        sys.exit("--create needs --universe")
    have = existing(options.universe) if options.universe else set()
    missing = []
    for name, text, price in wanted():
        there = name.lower() in have
        print(f"{'exists ' if there else 'missing' if options.universe else '       '}  {price:>4} Robux  {name}: {text}")
        if not there:
            missing.append((name, text, price))
    if not options.create or not missing:
        return
    for name, text, price in missing:
        call(API.format(options.universe), {"name": name, "description": text, "isForSale": "true", "price": price})
        print(f"created  {name}")
        time.sleep(0.5)
    left = [name for name, _, _ in missing if name.lower() not in existing(options.universe)]
    print("All there." if not left else f"Not showing up yet: {', '.join(left)}. Look at the Creator Dashboard before trying again.")


if __name__ == "__main__":
    main()
