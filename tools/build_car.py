#!/usr/bin/env python3
"""Converts the Khronos "Car Concept" (CC BY 4.0) into a light, game-ready sedan.

Usage: python3 tools/build_car.py <path to glTF-Sample-Assets/Models/CarConcept/glTF-JPG>
Needs numpy. Writes assets/models/vehicles/sedan.glb (front faces -Z, metres),
with nodes Body, Glass, Paint, Head, Tail and four Wheel* nodes.
"""
import json
import pathlib
import struct
import sys

import numpy as np

LENGTH = 4.6
CELL = 0.03  # weld vertices closer than this, in the source model's metres
SKIP = ("Engine", "BodyWindshieldWipers", "InteriorPedal", "InteriorCage", "InteriorFloor", "License", "Axles")
# source material index -> (node, colour, metallic, roughness, alpha)
LOOK = {
    "paint": ("Paint", (0.6, 0.02, 0.02), 0.65, 0.18, 1), "glass": ("Glass", (0.03, 0.05, 0.08), 0.9, 0.04, 0.55),
    "head": ("Head", (0.9, 0.9, 0.8), 0.2, 0.15, 1), "tail": ("Tail", (0.35, 0.01, 0.01), 0.2, 0.2, 1),
    "chrome": ("Body", (0.75, 0.77, 0.8), 1.0, 0.14, 1), "black": ("Body", (0.012, 0.012, 0.014), 0.2, 0.55, 1),
    "trim": ("Body", (0.035, 0.035, 0.04), 0.6, 0.25, 1), "cabin": ("Body", (0.01, 0.01, 0.012), 0.0, 0.8, 1),
    "rubber": ("Body", (0.008, 0.008, 0.009), 0.0, 0.92, 1), "rim": ("Body", (0.3, 0.31, 0.33), 1.0, 0.25, 1),
    "caliper": ("Body", (0.55, 0.01, 0.01), 0.4, 0.35, 1),
}
GROUP = {11: "paint", 1: "glass", 14: "head", 13: "tail", 12: "tail", 5: "chrome", 15: "chrome", 10: "trim",
         20: "rim", 21: "rim", 17: "chrome", 16: "caliper", 18: "rubber", 19: "rubber",
         3: "cabin", 4: "cabin", 6: "cabin", 7: "cabin", 8: "cabin"}

src = pathlib.Path(sys.argv[1])
J = json.loads((src / "CarConcept.gltf").read_text())
BIN = (src / J["buffers"][0]["uri"]).read_bytes()


def accessor(i):
    a = J["accessors"][i]
    v = J["bufferViews"][a["bufferView"]]
    dtype = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}[a["componentType"]]
    n = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
    start = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    stride = v.get("byteStride", n * dtype().itemsize)
    raw = np.frombuffer(BIN, np.uint8, stride * (a["count"] - 1) + n * dtype().itemsize, start)
    rows = np.lib.stride_tricks.as_strided(raw, (a["count"], n * dtype().itemsize), (stride, 1))
    return np.ascontiguousarray(rows).view(dtype).reshape(a["count"], n)


def matrix(node):
    if "matrix" in node:
        return np.array(node["matrix"]).reshape(4, 4).T
    x, y, z, w = node.get("rotation", [0, 0, 0, 1])
    r = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                  [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                  [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
    m = np.eye(4)
    m[:3, :3] = r * node.get("scale", [1, 1, 1])
    m[:3, 3] = node.get("translation", [0, 0, 0])
    return m


parts = {}  # (owner, group) -> list of (positions, normals, triangles)


def walk(i, parent, owner):
    node = J["nodes"][i]
    name = node.get("name", "")
    if name.startswith(SKIP):
        return
    world = parent @ matrix(node)
    if owner == "" and name.startswith("Wheel"):
        owner = name  # WheelFrontL and so on
    if "mesh" in node:
        for p in J["meshes"][node["mesh"]]["primitives"]:
            group = GROUP.get(p.get("material"), "black")
            pos = accessor(p["attributes"]["POSITION"]).astype(np.float64)
            nor = accessor(p["attributes"]["NORMAL"]).astype(np.float64)
            pos = pos @ world[:3, :3].T + world[:3, 3]
            nor = nor @ np.linalg.inv(world[:3, :3])
            tri = accessor(p["indices"]).astype(np.int64).reshape(-1, 3)
            if np.linalg.det(world[:3, :3]) < 0:
                tri = tri[:, ::-1]
            parts.setdefault((owner, group), []).append((pos, nor, tri))
    for c in node.get("children", []):
        walk(c, world, owner)


for root in J["scenes"][J.get("scene", 0)]["nodes"]:
    walk(root, np.eye(4), "")


def weld(chunks, cell):
    pos = np.vstack([c[0] for c in chunks])
    nor = np.vstack([c[1] for c in chunks])
    nor /= np.linalg.norm(nor, axis=1, keepdims=True) + 1e-12
    offset = np.cumsum([0] + [len(c[0]) for c in chunks[:-1]])
    tri = np.vstack([c[2] + o for c, o in zip(chunks, offset)])
    # Keep creases: vertices only merge if they also face roughly the same way.
    key = np.hstack([np.floor(pos / cell), np.round(nor * 1.4)]).astype(np.int64)
    _, inverse = np.unique(key, axis=0, return_inverse=True)
    inverse = inverse.ravel()
    count = np.bincount(inverse)
    new_pos = np.stack([np.bincount(inverse, pos[:, k]) / count for k in range(3)], 1)
    new_nor = np.stack([np.bincount(inverse, nor[:, k]) for k in range(3)], 1)
    new_nor /= np.linalg.norm(new_nor, axis=1, keepdims=True) + 1e-12
    tri = inverse[tri]
    tri = tri[(tri[:, 0] != tri[:, 1]) & (tri[:, 1] != tri[:, 2]) & (tri[:, 0] != tri[:, 2])]
    _, first = np.unique(np.sort(tri, 1), axis=0, return_index=True)
    return new_pos, new_nor, tri[np.sort(first)]


welded = {k: weld(v, CELL) for k, v in parts.items()}


def straighten():
    """The source car is posed with its front wheels turned. A wheel spins about X
    in the game, so turn each one until its axle lies along X, and leave the
    brake calipers on the body so they stay still."""
    axles = {}
    for owner in sorted({k[0] for k in welded if k[0].startswith("Wheel")}):
        pos, _, tri = welded[(owner, "rubber")]
        corners = pos[tri]
        area = np.linalg.norm(np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0]), axis=1)
        d = corners.mean(1) - (corners.mean(1) * area[:, None]).sum(0) / area.sum()
        axis = np.linalg.eigh((d * area[:, None]).T @ d)[1][:, 0]  # the narrow way through a tyre
        if axis[0] < 0:
            axis = -axis
        a = np.arctan2(axis[2], axis[0])
        turn_y = np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]])
        middle = (pos.min(0) + pos.max(0)) / 2
        for key in [k for k in welded if k[0] == owner]:
            p, n, t = welded[key]
            welded[key] = ((p - middle) @ turn_y.T + middle, n @ turn_y.T, t)
        p = welded[(owner, "rubber")][0]
        axles[owner] = (p.min(0) + p.max(0)) / 2
    calipers = [welded.pop(k) for k in list(welded) if k[0].startswith("Wheel") and k[1] == "caliper"]
    if calipers:
        offset = np.cumsum([0] + [len(c[0]) for c in calipers[:-1]])
        welded[("", "caliper")] = (np.vstack([c[0] for c in calipers]), np.vstack([c[1] for c in calipers]),
                                   np.vstack([c[2] + i for c, i in zip(calipers, offset)]))
    return axles


AXLES = straighten()
every = np.vstack([v[0] for v in welded.values()])
lo, hi = every.min(0), every.max(0)
front = np.vstack([v[0] for k, v in welded.items() if k[0].startswith("WheelFront")]).mean(0)
back = np.vstack([v[0] for k, v in welded.items() if k[0].startswith("WheelRear")]).mean(0)
flip = -1.0 if front[2] > back[2] else 1.0  # the game's cars face -Z
centre = np.array([(lo[0] + hi[0]) / 2, lo[1], (lo[2] + hi[2]) / 2])
scale = LENGTH / (hi[2] - lo[2])
turn = np.array([flip, 1.0, flip])

out_bin = bytearray()
G = {"asset": {"version": "2.0", "generator": "gtl build_car", "copyright":
               "Car Concept, Khronos glTF Sample Assets, CC BY 4.0; modified"},
     "scene": 0, "scenes": [{"nodes": []}], "nodes": [], "meshes": [], "materials": [], "accessors": [], "bufferViews": []}


def add(data, ctype, kind, count, target, bounds=None):
    while len(out_bin) % 4:
        out_bin.append(0)
    G["bufferViews"].append({"buffer": 0, "byteOffset": len(out_bin), "byteLength": len(data), "target": target})
    out_bin.extend(data)
    a = {"bufferView": len(G["bufferViews"]) - 1, "componentType": ctype, "count": count, "type": kind}
    if bounds:
        a["min"], a["max"] = bounds
    G["accessors"].append(a)
    return len(G["accessors"]) - 1


materials = {}
for group, (_, colour, metal, rough, alpha) in LOOK.items():
    m = {"name": group, "pbrMetallicRoughness": {"baseColorFactor": [*colour, alpha], "metallicFactor": metal,
                                                 "roughnessFactor": rough}}
    if alpha < 1:
        m["alphaMode"] = "BLEND"
    materials[group] = len(G["materials"])
    G["materials"].append(m)

nodes = {}
for (owner, group), (pos, nor, tri) in welded.items():
    nodes.setdefault(owner or LOOK[group][0], []).append((group, pos, nor, tri))
total = 0
for name, prims in sorted(nodes.items()):
    node = {"name": name, "mesh": len(G["meshes"])}
    origin = np.zeros(3)
    if name.startswith("Wheel"):
        origin = (AXLES[name] - centre) * turn * scale
        node["translation"] = origin.tolist()
    mesh = {"primitives": []}
    for group, pos, nor, tri in prims:
        p = ((pos - centre) * turn * scale - origin).astype(np.float32)
        n = (nor * turn).astype(np.float32)
        total += len(tri)
        mesh["primitives"].append({"attributes": {
            "POSITION": add(p.tobytes(), 5126, "VEC3", len(p), 34962, (p.min(0).tolist(), p.max(0).tolist())),
            "NORMAL": add(n.tobytes(), 5126, "VEC3", len(n), 34962)},
            "indices": add(tri.astype(np.uint32).tobytes(), 5125, "SCALAR", tri.size, 34963), "material": materials[group]})
    G["meshes"].append(mesh)
    G["scenes"][0]["nodes"].append(len(G["nodes"]))
    G["nodes"].append(node)

while len(out_bin) % 4:
    out_bin.append(0)
G["buffers"] = [{"byteLength": len(out_bin)}]
js = json.dumps(G, separators=(",", ":")).encode()
js += b" " * (-len(js) % 4)
path = pathlib.Path("assets/models/vehicles/sedan.glb")
path.parent.mkdir(parents=True, exist_ok=True)
with open(path, "wb") as f:
    f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(out_bin)))
    f.write(struct.pack("<II", len(js), 0x4E4F534A) + js)
    f.write(struct.pack("<II", len(out_bin), 0x004E4942) + bytes(out_bin))
print("triangles", total, "nodes", sorted(nodes), "bytes", path.stat().st_size)
