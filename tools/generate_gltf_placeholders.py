#!/usr/bin/env python3
"""Generate minimal GLB placeholder models for each Cabinet.modelId."""

import json
import os
import struct

MODEL_IDS = [
    "box",
    "wardrobe_basic",
    "bookcase_basic",
    "tv_stand_basic",
    "cabinet_basic",
    "generic_basic",
]

positions = [
    -1, -1, -1, 1, -1, -1, 1, 1, -1, -1, 1, -1,
    -1, -1, 1, 1, -1, 1, 1, 1, 1, -1, 1, 1,
]
indices = [
    0, 1, 2, 2, 3, 0, 1, 5, 6, 6, 2, 1, 5, 4, 7, 7, 6, 5,
    4, 0, 3, 3, 7, 4, 3, 2, 6, 6, 7, 3, 4, 5, 1, 1, 0, 4,
]

pos_bytes = struct.pack(f"<{len(positions)}f", *positions)
idx_bytes = struct.pack(f"<{len(indices)}H", *indices)
bin_data = pos_bytes + idx_bytes

gltf = {
    "asset": {"version": "2.0"},
    "scene": 0,
    "scenes": [{"nodes": [0]}],
    "nodes": [{"mesh": 0, "name": "body"}],
    "meshes": [{"primitives": [{"attributes": {"POSITION": 0}, "indices": 1, "material": 0}]}],
    "materials": [
        {
            "name": "body",
            "pbrMetallicRoughness": {
                "baseColorFactor": [0.75, 0.72, 0.68, 1.0],
                "metallicFactor": 0.05,
                "roughnessFactor": 0.65,
            },
        }
    ],
    "accessors": [
        {
            "bufferView": 0,
            "componentType": 5126,
            "count": 8,
            "type": "VEC3",
            "max": [1, 1, 1],
            "min": [-1, -1, -1],
        },
        {
            "bufferView": 1,
            "componentType": 5123,
            "count": 36,
            "type": "SCALAR",
        },
    ],
    "bufferViews": [
        {"buffer": 0, "byteOffset": 0, "byteLength": len(pos_bytes)},
        {"buffer": 0, "byteOffset": len(pos_bytes), "byteLength": len(idx_bytes)},
    ],
    "buffers": [{"byteLength": len(bin_data)}],
}

json_str = json.dumps(gltf, separators=(",", ":"))
json_bytes = json_str.encode("utf-8")
json_pad = (4 - len(json_bytes) % 4) % 4
json_bytes += b" " * json_pad
bin_pad = (4 - len(bin_data) % 4) % 4
bin_data_padded = bin_data + b"\x00" * bin_pad

total = 12 + 8 + len(json_bytes) + 8 + len(bin_data_padded)
out = bytearray()
out += struct.pack("<4sII", b"glTF", 2, total)
out += struct.pack("<I4s", len(json_bytes), b"JSON")
out += json_bytes
out += struct.pack("<I4s", len(bin_data_padded), b"BIN\x00")
out += bin_data_padded

root = os.path.join(os.path.dirname(__file__), "..", "assets", "models", "glb")
os.makedirs(root, exist_ok=True)
for name in MODEL_IDS:
    path = os.path.join(root, f"{name}.glb")
    with open(path, "wb") as f:
        f.write(out)
    print(f"Wrote {path} ({len(out)} bytes)")
