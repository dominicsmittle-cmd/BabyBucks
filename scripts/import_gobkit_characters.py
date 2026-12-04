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
# Preview and player variants remove held props and mark the mesh islands used
# by the wardrobe shader. The numbered islands are pinned to the source archives.
BASE_SKIN = set(range(11))
PLAYER_MESHES = {
    "AirTraveller": (
        70, set(range(52, 64)),
        ({64, 65, 66}, {34, 35, 36, 37}, set(range(10, 21)) | {26, 27},
         {24, 25}, set(range(28, 34))),
    ),
    "Schoolboy": (
        49, set(range(25, 29)),
        ({41, 42, 43, 44, 45}, {22, 23}, BASE_SKIN | {16, 17},
         {14, 15}, set(range(18, 22))),
    ),
    "OfficeWorker": (
        43, {23, 24, 25, 26, 30, 31, 32, 33, 34},
        ({35, 36, 37, 38, 39}, {22}, BASE_SKIN | {16, 17},
         {14, 15}, set(range(18, 22))),
    ),
    "Accountant": (
        55, set(range(37, 51)),
        ({51}, {33}, set(range(2, 13)) | {18, 19},
         {16, 17}, set(range(29, 33))),
    ),
    "OfficeLady": (
        45, {25, 26, 27, 28, 34, 35},
        ({11, 36, 37, 38, 39, 40}, {22, 23, 24}, BASE_SKIN | {14, 15},
         {12, 13}, set(range(16, 22))),
    ),
    "ToteBagSaleswoman": (
        38, set(range(27, 32)),
        ({13, 32, 33, 34}, {22, 23, 24, 25}, set(range(2, 13)) | {16, 17},
         {14, 15}, set(range(18, 22))),
    ),
    "Schoolgirl": (
        67, set(range(39, 47)),
        (set(range(11, 15)) | {18, 19, 20, 21, 22, 26, 27, 64, 65, 66},
         {36, 37}, BASE_SKIN | {30, 31}, {28, 29}, set(range(32, 36))),
    ),
    "Receptionist": (
        39, set(range(31, 35)),
        ({11, 35, 36, 37, 38}, {23, 24}, BASE_SKIN | {14, 15},
         {12, 13}, set(range(19, 23))),
    ),
    "FarmHand": (
        65, set(range(38, 42)) | set(range(43, 50)),
        (set(range(5)) | {24, 25, 26}, {37}, set(range(9, 20)) | {29, 30},
         {27, 28}, set(range(31, 37))),
    ),
    "ItEngineer": (
        55, {47, 48},
        (set(range(49, 55)), set(range(33, 41)), BASE_SKIN | {16, 17},
         {14, 15}, set(range(27, 33))),
    ),
}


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


def prepare_player(document, binary, player):
    island_count, props, wardrobe = PLAYER_MESHES[player]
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
    if len(groups) != island_count:
        raise ValueError(f"Player mesh changed: {player}")

    colors = bytearray(b"\x00\x00\x00\xff" * len(position))
    retained = []
    for group_number, group in enumerate(groups.values()):
        if group_number in props:
            continue
        color = next((i + 1 for i, parts in enumerate(wardrobe) if group_number in parts), 0)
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
    # The character controller drives the shared skeleton from gameplay movement.
    document.pop("animations", None)
    if player:
        prepare_player(document, binary, player)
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
        for model, player in selections:
            entry = next(name for name in archive.namelist() if Path(name).name == model + ".glb")
            prepared = prepare_model(archive.read(entry), model if player else None)
            asset = "Player" + model if player else model
            (OUTPUT / (asset + ".glb")).write_bytes(prepared)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--archive-dir", type=Path)
    arguments = parser.parse_args()
    sources = json.loads((REPO / "scripts/gobkit_sources.json").read_text())
    roster = json.loads((REPO / "godot/gobkit_roster.json").read_text())
    selections = {volume: set() for volume in sources}
    for role, entries in roster.items():
        for entry in entries:
            selections[str(entry["pack"])].add((entry["model"], role == "player"))
    OUTPUT.mkdir(exist_ok=True)
    with ThreadPoolExecutor(max_workers=6) as pool:
        results = [pool.submit(import_pack, source, selections[volume], arguments.archive_dir)
                   for volume, source in sources.items()]
        for result in results:
            result.result()
    print(f"Prepared {sum(map(len, selections.values()))} characters from {len(selections)} Gobkit packs")


if __name__ == "__main__":
    main()
