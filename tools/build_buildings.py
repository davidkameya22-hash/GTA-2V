#!/usr/bin/env python3
"""Turns reference photos of Lusaka buildings into textured GLB models.

Run from the project root:  python3 tools/build_buildings.py
Needs Pillow only. Facades are cut out of assets/reference/, straightened and
wrapped around simple building shapes. Adverts and brand signs are left out.
"""
import io
import json
import random
import struct

from PIL import Image, ImageEnhance, ImageFilter

OUT = "assets/models/buildings/"


def straighten(path, box, scale, quad, size):
    """Crops `box`, enlarges it, then flattens the quad TL, TR, BR, BL."""
    img = Image.open(path).convert("RGB").crop(box)
    img = img.resize((img.width * scale, img.height * scale), Image.LANCZOS)
    tl, tr, br, bl = quad
    flat = img.transform(size, Image.QUAD, (*tl, *bl, *br, *tr), Image.BICUBIC)
    return ImageEnhance.Contrast(flat.filter(ImageFilter.UnsharpMask(2, 90, 2))).enhance(1.06)


def night_map(day, cols, rows, seed):
    """Warm light behind a random share of the dark window glass."""
    rng = random.Random(seed)
    lit = Image.new("RGB", day.size, (0, 0, 0))
    mask = day.convert("L").point(lambda v: 255 if v < 110 else 0)
    cw, ch = day.width / cols, day.height / rows
    tones = [(255, 214, 140), (255, 240, 208), (170, 205, 255)]
    for cx in range(cols):
        for cy in range(rows):
            if rng.random() < 0.28:
                area = (int(cx * cw), int(cy * ch), int((cx + 1) * cw), int((cy + 1) * ch))
                tone = Image.new("RGB", (area[2] - area[0], area[3] - area[1]), rng.choice(tones))
                lit.paste(tone, area[:2], mask.crop(area))
    return lit


def jpeg(img):
    buf = io.BytesIO()
    img.save(buf, "JPEG", quality=88)
    return buf.getvalue()


class Glb:
    def __init__(self):
        self.bin = bytearray()
        self.j = {"asset": {"version": "2.0", "generator": "gtl build_buildings"},
                  "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0, "name": "Building"}],
                  "meshes": [{"primitives": []}], "materials": [], "textures": [], "images": [],
                  "samplers": [{"magFilter": 9729, "minFilter": 9987, "wrapS": 10497, "wrapT": 10497}],
                  "accessors": [], "bufferViews": []}
        self.quads = {}

    def view(self, data, target=None):
        while len(self.bin) % 4:
            self.bin.append(0)
        v = {"buffer": 0, "byteOffset": len(self.bin), "byteLength": len(data)}
        if target:
            v["target"] = target
        self.bin += data
        self.j["bufferViews"].append(v)
        return len(self.j["bufferViews"]) - 1

    def texture(self, img):
        self.j["images"].append({"bufferView": self.view(jpeg(img)), "mimeType": "image/jpeg"})
        self.j["textures"].append({"source": len(self.j["images"]) - 1, "sampler": 0})
        return len(self.j["textures"]) - 1

    def material(self, name, day=None, night=None, colour=(1, 1, 1), rough=0.8):
        m = {"name": name, "pbrMetallicRoughness": {"baseColorFactor": [*colour, 1], "metallicFactor": 0.05,
                                                    "roughnessFactor": rough}}
        if day is not None:
            m["pbrMetallicRoughness"]["baseColorTexture"] = {"index": self.texture(day)}
        if night is not None:
            m["emissiveTexture"] = {"index": self.texture(night)}
            m["emissiveFactor"] = [1, 1, 1]
        self.j["materials"].append(m)
        return len(self.j["materials"]) - 1

    def quad(self, mat, corners, normal, u=1.0, v=1.0):
        """corners: TL, TR, BR, BL as seen from outside."""
        self.quads.setdefault(mat, []).append((corners, normal, [(0, 0), (u, 0), (u, v), (0, v)]))

    def walls(self, mats, w, d, y0, y1, tile=None):
        x, z = w / 2, d / 2
        faces = [((-x, z), (x, z), (0, 0, 1), w), ((x, z), (x, -z), (1, 0, 0), d),
                 ((x, -z), (-x, -z), (0, 0, -1), w), ((-x, -z), (-x, z), (-1, 0, 0), d)]
        for i, (a, b, n, width) in enumerate(faces):
            u, v = (1, 1) if tile is None else (width / tile[0], (y1 - y0) / tile[1])
            self.quad(mats[i % len(mats)], [(a[0], y1, a[1]), (b[0], y1, b[1]), (b[0], y0, b[1]), (a[0], y0, a[1])], n, u, v)

    def slab(self, mat, w, d, y0, y1):
        x, z = w / 2, d / 2
        self.walls([mat], w, d, y0, y1)
        self.quad(mat, [(-x, y1, -z), (x, y1, -z), (x, y1, z), (-x, y1, z)], (0, 1, 0))
        self.quad(mat, [(-x, y0, z), (x, y0, z), (x, y0, -z), (-x, y0, -z)], (0, -1, 0))

    def accessor(self, fmt, rows, ctype, kind, target, bounds=False):
        data = b"".join(struct.pack("<" + fmt, *r) for r in rows)
        a = {"bufferView": self.view(data, target), "componentType": ctype, "count": len(rows), "type": kind}
        if bounds:
            a["min"] = [min(r[i] for r in rows) for i in range(3)]
            a["max"] = [max(r[i] for r in rows) for i in range(3)]
        self.j["accessors"].append(a)
        return len(self.j["accessors"]) - 1

    def save(self, path):
        for mat, quads in self.quads.items():
            pos, nor, uvs, idx = [], [], [], []
            for corners, normal, uv in quads:
                base = len(pos)
                pos += corners
                nor += [normal] * 4
                uvs += uv
                # glTF front faces wind counter-clockwise.
                idx += [(base,), (base + 3,), (base + 2,), (base,), (base + 2,), (base + 1,)]
            self.j["meshes"][0]["primitives"].append({
                "attributes": {"POSITION": self.accessor("3f", pos, 5126, "VEC3", 34962, True),
                               "NORMAL": self.accessor("3f", nor, 5126, "VEC3", 34962),
                               "TEXCOORD_0": self.accessor("2f", uvs, 5126, "VEC2", 34962)},
                "indices": self.accessor("H", idx, 5123, "SCALAR", 34963), "material": mat})
        while len(self.bin) % 4:
            self.bin.append(0)
        self.j["buffers"] = [{"byteLength": len(self.bin)}]
        for key in ("textures", "images"):
            if not self.j[key]:
                del self.j[key]
        js = json.dumps(self.j, separators=(",", ":")).encode()
        js += b" " * (-len(js) % 4)
        with open(path, "wb") as f:
            f.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(self.bin)))
            f.write(struct.pack("<II", len(js), 0x4E4F534A) + js)
            f.write(struct.pack("<II", len(self.bin), 0x004E4942) + bytes(self.bin))


def tower():
    src, box = "assets/reference/tower.jpg", (290, 130, 540, 560)
    sunny = straighten(src, box, 3, [(368, 372), (630, 532), (688, 1262), (386, 1218)], (512, 1024))
    shade = straighten(src, box, 3, [(72, 537), (354, 366), (383, 1218), (66, 1222)], (512, 1024))
    crown = straighten(src, box, 3, [(72, 388), (350, 196), (352, 292), (74, 456)], (512, 192))
    g = Glb()
    a = g.material("facade_sun", sunny, night_map(sunny, 14, 26, 1))
    b = g.material("facade_shade", shade, night_map(shade, 14, 26, 2))
    c = g.material("facade_crown", crown, night_map(crown, 14, 3, 3))
    concrete = g.material("concrete", colour=(0.42, 0.32, 0.21))
    g.walls([b, a], 13, 13, 0, 38)
    g.slab(concrete, 14.2, 14.2, 38, 39)
    g.slab(concrete, 16.4, 16.4, 40, 40.8)
    g.walls([c], 16, 16, 40.8, 46)
    g.slab(concrete, 16.6, 16.6, 46, 48.6)
    g.slab(concrete, 12, 12, 39, 40)
    g.save(OUT + "finance_tower.glb")


def offices():
    src = "assets/reference/cairo_road.jpg"
    # Three window bays by four floors, repeated over each wall.
    day = straighten(src, (480, 450, 736, 981), 3, [(289, 479), (716, 486), (692, 1196), (264, 1190)], (512, 1024))
    night = night_map(day, 6, 8, 4)
    for name, (w, d, h) in {"office_bank": (10, 12, 15), "office_unity": (12, 14, 19), "office_long": (12, 28, 17)}.items():
        g = Glb()
        face = g.material("facade", day, night)
        shop = g.material("shopfront", colour=(0.03, 0.025, 0.02), rough=0.25)
        stone = g.material("stone", colour=(0.55, 0.40, 0.25))
        g.walls([shop], w, d, 0, 3.6)
        g.walls([face], w, d, 3.6, h - 1.2, tile=(8.4, 12.0))
        g.slab(stone, w + 0.5, d + 0.5, h - 1.2, h)
        g.slab(stone, w + 0.3, d + 0.3, 3.3, 3.7)
        g.save(OUT + name + ".glb")


if __name__ == "__main__":
    tower()
    offices()
    print("Built models in", OUT)
