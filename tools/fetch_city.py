#!/usr/bin/env python3
"""Downloads the city's vehicle and street models into assets/models/.

The models are from mint.gg's free library, released as CC0 (public domain):
github.com/mintdotgg/free-3d-models. The list is in tools/city_models.json.
A model that cannot be downloaded is skipped and the game uses its own shape
(or leaves that object out). Needs only the standard library.
"""
import json
import pathlib
import sys
import urllib.request

root = pathlib.Path(__file__).resolve().parent.parent
wanted = json.loads((root / "tools" / "city_models.json").read_text())
failed = []
for name, info in wanted.items():
    path = root / "assets" / "models" / f"{name}.glb"
    if path.exists() and path.stat().st_size == info["bytes"]:
        continue
    try:
        request = urllib.request.Request(info["url"], headers={"User-Agent": "grand-theft-lusaka-build"})
        with urllib.request.urlopen(request, timeout=120) as response:
            data = response.read()
        if data[:4] != b"glTF" or len(data) != info["bytes"]:
            raise ValueError("not the expected GLB file")
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(data)
        print("got", name)
    except Exception as error:  # one missing model must not stop the rest
        failed.append(name)
        print(f"skipped {name}: {error}")
print(f"{len(wanted) - len(failed)} of {len(wanted)} city models present")
if failed:
    print("::warning::City models missing: " + ", ".join(failed))
sys.exit(0)
