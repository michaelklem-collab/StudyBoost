#!/usr/bin/env python3
"""Uploads audio/*.ogg to your Roblox account and writes the ids into Config.luau.

  export ROBLOX_API_KEY=...        # Creator Dashboard > Open Cloud > API keys, "assets" read + write
  python3 tools/upload-audio.py --user 123456        (or --group 123456)

The account that owns the audio must also own the experience, or grant it permission.
Roblox limits how many sounds an account can upload each month. Sounds that already
have an id are skipped, so the script can be run again after an interruption.
"""
import argparse, json, os, re, sys, time, urllib.error, urllib.request, uuid
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CONFIG = ROOT / "src/shared/Config.luau"
API = "https://apis.roblox.com/assets/v1/"


def call(key, path, body=None, kind=None):
    req = urllib.request.Request(API + path, data=body, headers={"x-api-key": key})
    if kind:
        req.add_header("Content-Type", kind)
    try:
        with urllib.request.urlopen(req, timeout=60) as r:
            return json.load(r)
    except urllib.error.HTTPError as e:
        sys.exit(f"Roblox refused the request ({e.code}): {e.read().decode(errors='replace')[:400]}")


def upload(key, creator, path):
    meta = {"assetType": "Audio", "displayName": f"SH {path.stem}", "description": "Steel Horizon sound effect",
            "creationContext": {"creator": creator}}
    edge = uuid.uuid4().hex
    body = (f'--{edge}\r\nContent-Disposition: form-data; name="request"\r\n\r\n{json.dumps(meta)}\r\n'
            f'--{edge}\r\nContent-Disposition: form-data; name="fileContent"; filename="{path.name}"\r\n'
            f"Content-Type: audio/ogg\r\n\r\n").encode() + path.read_bytes() + f"\r\n--{edge}--\r\n".encode()
    op = call(key, "assets", body, f"multipart/form-data; boundary={edge}")
    for _ in range(40):
        if op.get("done"):
            if "response" not in op:
                sys.exit(f"{path.name}: {op.get('error')}")
            return int(op["response"]["assetId"])
        time.sleep(1.5)
        op = call(key, "operations/" + op["path"].split("/")[-1])
    sys.exit(f"{path.name}: still processing after a minute; run again later")


def main():
    a = argparse.ArgumentParser()
    g = a.add_mutually_exclusive_group(required=True)
    g.add_argument("--user")
    g.add_argument("--group")
    a.add_argument("--dry-run", action="store_true", help="list what would be uploaded")
    o = a.parse_args()
    key = os.environ.get("ROBLOX_API_KEY")
    if not key and not o.dry_run:
        sys.exit("Set ROBLOX_API_KEY first.")
    creator = {"userId": o.user} if o.user else {"groupId": o.group}
    for path in sorted((ROOT / "audio").glob("*.ogg")):
        text = CONFIG.read_text()
        m = re.search(rf"\b{path.stem} = (\d+)", text)
        if not m:
            sys.exit(f"{path.stem} is not listed in Config.SOUNDS")
        if m[1] != "0":
            print(f"{path.stem}: already {m[1]}")
        elif o.dry_run:
            print(f"{path.stem}: would upload")
        else:
            n = upload(key, creator, path)
            CONFIG.write_text(text[:m.start(1)] + str(n) + text[m.end(1):])
            print(f"{path.stem}: {n}")


if __name__ == "__main__":
    main()
