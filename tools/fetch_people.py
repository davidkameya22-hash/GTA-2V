#!/usr/bin/env python3
"""Copies chosen Microsoft Rocketbox avatars (MIT licence) into assets/people/.

Usage: python3 tools/fetch_people.py <path to a checkout of microsoft/Microsoft-Rocketbox>
Needs Pillow only. Textures are resized to 1024 px.
"""
import pathlib
import shutil
import sys

from PIL import Image

PEOPLE = {
    "kondwani": "Male_Adult_12", "chanda": "Business_Male_05", "police": "Police_Male_01",
    "mutale": "Male_Adult_18", "temba": "Male_Adult_04", "lubinda": "Male_Adult_17",
    "ped_1": "Female_Party_02", "ped_2": "Female_Adult_03", "ped_3": "Business_Female_01",
    "ped_4": "Construction_Male_03",
}
CLIPS = {"idle": "static/{}_idle_neutral_01", "wave": "static/{}_wave_01",
         "talk": "static/{}_gestic_talk_neutral_01", "walk": "xy/{}_walk_neutral", "run": "xy/{}_run_neutral"}

src = pathlib.Path(sys.argv[1]) / "Assets"
out = pathlib.Path("assets/people")
(out / "anims").mkdir(parents=True, exist_ok=True)
for slot, avatar in PEOPLE.items():
    home = next(src.glob(f"Avatars/*/{avatar}"))
    (out / slot).mkdir(exist_ok=True)
    shutil.copy(home / "Export" / f"{avatar}.fbx", out / slot / f"{slot}.fbx")
    for tga in sorted((home / "Textures").glob("*.tga")):
        name = tga.stem
        if not name.endswith(("_color", "_normal")) or "wrinkle" in name:
            continue
        image = Image.open(tga)
        image.thumbnail((1024, 1024), Image.LANCZOS)
        if "opacity" in name:
            image.save(out / slot / f"{name}.png")
        else:
            image.convert("RGB").save(out / slot / f"{name}.jpg", quality=88)
for gender in "mf":
    for key, pattern in CLIPS.items():
        path = src / "Animations" / f"all_animations_max_motextr_{pattern.format(gender)}.max.fbx"
        shutil.copy(path, out / "anims" / f"{gender}_{key}.fbx")
# The police shirt carries another country's flag and badge: cover them with plain cloth.
badge = out / "police" / "m220_body_color.jpg"
image = Image.open(badge).convert("RGB")
for x, y, w, h in [(114, 511, 70, 50), (838, 506, 68, 68)]:
    image.paste(image.crop((x, y + h + 8, x + w, y + 2 * h + 8)), (x, y))
image.save(badge, quality=88)

ANIMALS = {"dog": "Dog_GermanShepard_01", "goat_brown": "Goat_Brown_01", "goat_white": "Goat_White_01",
           "chicken": "Bird_Chicken_Brown_01", "rooster": "Bird_Rooster_Brown_01", "cow": "Cow_Brown_01"}
for slot, animal in ANIMALS.items():
    home = src / "Animals" / animal
    target = pathlib.Path("assets/animals") / slot
    target.mkdir(parents=True, exist_ok=True)
    shutil.copy(home / "Export" / f"{animal}.fbx", target / f"{slot}.fbx")
    image = Image.open(next((home / "Textures").glob("*_color.tga"))).convert("RGB")
    image.thumbnail((1024, 1024), Image.LANCZOS)
    image.save(target / "color.jpg", quality=88)

shutil.copy(src.parent / "LICENSE.md", out / "LICENSE-Rocketbox.md")
print("People copied to", out)
