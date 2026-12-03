#!/usr/bin/env python3
"""Prepare just the character models selected by the game's roster."""

import argparse
from concurrent.futures import ThreadPoolExecutor
import hashlib
import io
import json
from pathlib import Path
import struct
from threading import Lock
import urllib.request
import zipfile

REPO = Path(__file__).resolve().parents[1]
OUTPUT = REPO / "godot/characters"
ATLAS_LOCK = Lock()
BONE_NAMES = (
    "Root", "Hips", "RightThigh", "RightShin", "LeftThigh", "LeftShin",
    "Chest", "RightUpperArm", "RightForearm", "LeftUpperArm", "LeftForearm",
    "Neck", "Head",
)
LOCOMOTION = {"Idle", "Walk", "Run"}
STUDENT_PROPS = {28, 29}
STUDENT_COLORS = (
    {34, 35, 36, 37},          # Shirt
    {25},                      # Hair
    set(range(3, 14)) | {17, 18}, # Skin (including the blink geometry)
    {15, 16},                  # Eyes
    set(range(19, 25)),        # Shoes
)
# Group 14 is the waistband. Groups 0–2 and 26–27 are the backpack.


def accessor(document, binary, index, layout):
    access = document["accessors"][index]
    view = document["bufferViews"][access["bufferView"]]
    offset = view.get("byteOffset", 0) + access.get("byteOffset", 0)
    stride = view.get("byteStride", struct.calcsize(layout))
    return [struct.unpack_from(layout, binary, offset + i * stride)
            for i in range(access["count"])]


def append_view(document, binary, data, component, shape, count, target):
    binary.extend(b"\x00" * (-len(binary) % 4))
    views = document["bufferViews"]
    accesses = document["accessors"]
    views.append({"buffer": 0, "byteOffset": len(binary), "byteLength": len(data), "target": target})
    binary.extend(data)
    accesses.append({"bufferView": len(views) - 1, "componentType": component, "type": shape,
                     "count": count, "normalized": component == 5121})
    return len(accesses) - 1


def prepare_student(document, binary):
    mesh = document["meshes"][0]["primitives"][0]
    position = accessor(document, binary, mesh["attributes"]["POSITION"], "<fff")
    index_accessor = document["accessors"][mesh["indices"]]
    index_layout = {5123: "<H", 5125: "<I"}[index_accessor["componentType"]]
    indices = [value for value, in accessor(document, binary, mesh["indices"], index_layout)]
    welded = [tuple(round(value, 5) for value in point) for point in position]
    parent = {}

    def root(point):
        while point in parent:
            point = parent[point]
        return point

    triangles = list(zip(indices[::3], indices[1::3], indices[2::3]))
    for triangle in triangles:
        for index in triangle[1:]:
            first = root(welded[triangle[0]])
            other = root(welded[index])
            if first != other:
                parent[other] = first
    groups = {}
    for triangle in triangles:
        groups.setdefault(root(welded[triangle[0]]), []).append(triangle)
    if len(groups) != 38:
        raise ValueError("Student mesh changed. Check the prop and wardrobe selections.")

    colors = bytearray(b"\x00\x00\x00\xff" * len(position))
    retained = []
    for group_number, group in enumerate(groups.values()):
        if group_number in STUDENT_PROPS:
            continue
        color = next((i + 1 for i, parts in enumerate(STUDENT_COLORS) if group_number in parts), 0)
        for triangle in group:
            for index in triangle:
                colors[index * 4] = color * 40
            retained.extend(triangle)
    index_data = b"".join(struct.pack(index_layout, i) for i in retained)
    mesh["indices"] = append_view(document, binary, index_data, index_accessor["componentType"],
                                  "SCALAR", len(retained), 34963)
    mesh["attributes"]["COLOR_0"] = append_view(document, binary, colors, 5121,
                                                "VEC4", len(position), 34962)


def share_atlases(document, binary):
    # Many characters use the same atlas. Point their materials at one imported texture.
    for image in document["images"]:
        view = document["bufferViews"][image.pop("bufferView")]
        offset = view.get("byteOffset", 0)
        pixels = binary[offset:offset + view["byteLength"]]
        name = "atlas-" + hashlib.sha256(pixels).hexdigest()[:16] + ".png"
        path = OUTPUT / name
        with ATLAS_LOCK:
            if not path.is_file():
                path.write_bytes(pixels)
        image["uri"] = name
        image.pop("mimeType", None)


def prepare_model(data, player):
    length, = struct.unpack_from("<I", data, 12)
    document = json.loads(data[20:20 + length])
    binary = bytearray(data[28 + length:])
    joints = document["skins"][0]["joints"]
    if len(joints) != len(BONE_NAMES):
        raise ValueError("Unexpected Gobkit humanoid skeleton")
    for index, name in zip(joints, BONE_NAMES):
        document["nodes"][index]["name"] = name
    document["animations"] = [clip for clip in document["animations"] if clip["name"] in LOCOMOTION]
    if {clip["name"] for clip in document["animations"]} != LOCOMOTION:
        raise ValueError("Missing Gobkit locomotion clips")
    if player:
        prepare_student(document, binary)
    share_atlases(document, binary)
    document["buffers"][0]["byteLength"] = len(binary)
    binary.extend(b"\x00" * (-len(binary) % 4))
    packed_json = json.dumps(document, separators=(",", ":")).encode()
    packed_json += b" " * (-len(packed_json) % 4)
    return (struct.pack("<4sII", b"glTF", 2, 28 + len(packed_json) + len(binary))
            + struct.pack("<I4s", len(packed_json), b"JSON") + packed_json
            + struct.pack("<I4s", len(binary), b"BIN\x00") + binary)


def import_pack(source, selections, archive_dir):
    file_name = source["url"].rsplit("/", 1)[1]
    local = archive_dir / file_name if archive_dir else None
    if local and local.is_file():
        data = local.read_bytes()
    else:
        request = urllib.request.Request(source["url"], headers={"User-Agent": "Baby Bucks build"})
        with urllib.request.urlopen(request, timeout=45) as response:
            data = response.read()
    if hashlib.sha256(data).hexdigest() != source["sha256"]:
        raise ValueError(f"Pack archive changed: {file_name}")

    with zipfile.ZipFile(io.BytesIO(data)) as archive:
        license_name = next(name for name in archive.namelist() if Path(name).name == "LICENSE.txt")
        license_text = archive.read(license_name)
        if b"CC0 1.0" not in license_text:
            raise ValueError(f"Missing CC0 declaration: {file_name}")
        (OUTPUT / (Path(file_name).stem + "-LICENSE.txt")).write_bytes(license_text)
        for model, player in selections.items():
            entry = next(name for name in archive.namelist() if Path(name).name == model + ".glb")
            prepared = prepare_model(archive.read(entry), player)
            (OUTPUT / (model + ".glb")).write_bytes(prepared)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--archive-dir", type=Path)
    arguments = parser.parse_args()
    sources = json.loads((REPO / "scripts/gobkit_sources.json").read_text())
    roster = json.loads((REPO / "godot/gobkit_roster.json").read_text())
    selections = {volume: {} for volume in sources}
    for role, entries in roster.items():
        for entry in entries:
            selections[str(entry["pack"])][entry["model"]] = role == "player"
    OUTPUT.mkdir(exist_ok=True)
    with ThreadPoolExecutor(max_workers=6) as pool:
        results = [pool.submit(import_pack, source, selections[volume], arguments.archive_dir)
                   for volume, source in sources.items()]
        for result in results:
            result.result()
    print(f"Prepared {sum(map(len, selections.values()))} characters from {len(selections)} Gobkit packs")


if __name__ == "__main__":
    main()
