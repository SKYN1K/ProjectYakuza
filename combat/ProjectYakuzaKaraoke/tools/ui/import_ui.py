"""Import the karaoke UI textures from a local Yakuza 0 PC installation.

Reads PARC/SLLZ v1 containers and converts their DDS textures to RGBA PNG.
Source game files are never modified. Requires Pillow (python -m pip install Pillow).
PARC reference: https://www.watto.org/specs.html?specs=Archive_PAR_PARC
SLLZ reference: https://github.com/gibbed/Gibbed.Yakuza0
"""
from __future__ import annotations

import argparse
import hashlib
import io
import json
from pathlib import Path
import struct

UI_MEMBERS = {"pjcm_mg_karaoke" + suffix for suffix in
              ("", "_menu", "_result", "_saiten", "_window")}
ART_MEMBERS = {"2d_k2_art_" + name + ".dds" for name in
               ("3shine", "bakamitai", "cinderella", "judgement", "mermaid", "rouge_of_love")}
PC_MEMBERS = {"2d_cf_keyglyphs64.png", "2d_cf_keyfont64.png"}
CONTROLLER_MEMBERS = {"2d_cf_icon_button_xbox.dds", "2d_cf_icon_button_ps4.dds"}
# SURB layout pjcm_mg_karaoke.sbb, UV index146: an exact standalone crop
# allows the Zomboid renderer to rotate this completed-note microphone.
CROPS = {
    "mic_complete.png": ("2d_jm_karaoke_01.png", (578, 4, 635, 129)),
    "maraca_complete.png": ("2d_jm_karaoke_01.png", (204, 106, 257, 228)),
    "rank_dragon.png": ("2d_karaoke_result02.png", (3, 2, 385, 88)),
    "rank_king.png": ("2d_karaoke_result02.png", (3, 90, 385, 176)),
    "rank_pro.png": ("2d_karaoke_result02.png", (3, 178, 385, 264)),
    "rank_bozo.png": ("2d_karaoke_result02.png", (3, 265, 385, 351)),
    "rank_tone_deaf.png": ("2d_karaoke_result02.png", (3, 352, 385, 438)),
}


def decompress(data: bytes, expected: int) -> bytes:
    if data[:4] != b"SLLZ" or data[4:6] != b"\x00\x01":
        raise ValueError("Only little-endian SLLZ v1 is supported")
    header, size, packed = struct.unpack_from("<HII", data, 6)
    if header != 16 or size != expected or packed != len(data):
        raise ValueError("Invalid SLLZ size fields")
    out = bytearray()
    pos, bits, flags = 17, 8, data[16]
    while len(out) < size:
        copy = flags & 0x80
        flags = (flags << 1) & 255
        bits -= 1
        if bits == 0:
            flags = data[pos]
            pos += 1
            bits = 8
        if copy:
            value = struct.unpack_from("<H", data, pos)[0]
            pos += 2
            distance, count = 1 + (value >> 4), 3 + (value & 15)
            if distance > len(out) or len(out) + count > size:
                raise ValueError("Invalid SLLZ copy")
            for _ in range(count):
                out.append(out[-distance])
        else:
            out.append(data[pos])
            pos += 1
    if pos != len(data):
        raise ValueError(f"SLLZ trailing data: {len(data) - pos}")
    return bytes(out)


def entries(data: bytes):
    if len(data) < 32 or data[:6] != b"PARC\x02\x01":
        raise ValueError("Unsupported PARC format")
    folders, folder_table, count, table = struct.unpack_from(">4I", data, 16)
    if table + count * 32 > len(data) or 32 + (folders + count) * 64 > len(data):
        raise ValueError("PARC table outside file")
    for i in range(count):
        name = data[32 + (folders + i) * 64:32 + (folders + i + 1) * 64]
        name = name.split(b"\0", 1)[0].decode("utf-8")
        if not name or name in (".", "..") or any(c in name for c in "/\\:"):
            raise ValueError(f"Unsafe PARC member name: {name!r}")
        flags, size, packed, offset = struct.unpack_from(">4I", data, table + i * 32)
        if offset + packed > len(data):
            raise ValueError(f"PARC member outside file: {name}")
        yield name, flags, size, offset, data[offset:offset + packed]


def unpack(entry):
    name, flags, size, offset, data = entry
    result = decompress(data, size) if flags & 0x80000000 else data
    if len(result) != size:
        raise ValueError(f"Size mismatch: {name}")
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("game", type=Path, help="Yakuza 0 installation directory")
    parser.add_argument("--output", type=Path, default=Path(__file__).resolve().parents[2] / "42/media/textures/PYKaraoke")
    parser.add_argument("--raw", type=Path, help="Optional directory for original extracted DDS/SBB files")
    args = parser.parse_args()
    from PIL import Image

    archive_path = args.game / "media/data/2dpar/ui_e.par"
    archive = archive_path.read_bytes()
    args.output.mkdir(parents=True, exist_ok=True)
    if args.raw:
        args.raw.mkdir(parents=True, exist_ok=True)
    manifest = {"source": archive_path.relative_to(args.game).as_posix(), "sha256": hashlib.sha256(archive).hexdigest(),
                "textures": [], "native_pngs": [], "crops": []}
    outputs = {}
    def save_texture(name, raw, source):
        out_name = Path(name).stem + ".png"
        digest = hashlib.sha256(raw).hexdigest()
        if out_name in outputs and outputs[out_name] != digest:
            raise ValueError(f"Different source textures share a name: {out_name}")
        outputs[out_name] = digest
        image = Image.open(io.BytesIO(raw)).convert("RGBA")
        image.save(args.output / out_name)
        if args.raw:
            (args.raw / name).write_bytes(raw)
        manifest["textures"].append({"archive_member": source, "texture": name, "output": out_name,
                                    "width": image.width, "height": image.height,
                                    "dds_sha256": digest,
                                    "png_sha256": hashlib.sha256((args.output / out_name).read_bytes()).hexdigest()})
        print(f"{out_name}: {image.width} x {image.height}")
    for entry in entries(archive):
        name = entry[0]
        if Path(name).stem not in UI_MEMBERS:
            continue
        if name.endswith(".sbb"):
            if args.raw:
                (args.raw / name).write_bytes(unpack(entry))
            continue
        if not name.endswith(".par"):
            continue
        nested = unpack(entry)
        for texture in entries(nested):
            if not texture[0].endswith(".dds"):
                continue
            save_texture(texture[0], unpack(texture), name)
    art_path = args.game / "media/data/minigame/karaoke_e.par"
    art_archive = art_path.read_bytes()
    manifest["art_source"] = art_path.relative_to(args.game).as_posix()
    manifest["art_sha256"] = hashlib.sha256(art_archive).hexdigest()
    for entry in entries(art_archive):
        if entry[0] in ART_MEMBERS:
            save_texture(entry[0], unpack(entry), "karaoke_e.par")
    pc_path = args.game / "media/data/2dpar/sprite_c.par"
    pc_archive = pc_path.read_bytes()
    manifest["pc_source"] = pc_path.relative_to(args.game).as_posix()
    manifest["pc_sha256"] = hashlib.sha256(pc_archive).hexdigest()
    for entry in entries(pc_archive):
        name = entry[0]
        if name in CONTROLLER_MEMBERS:
            save_texture(name, unpack(entry), "sprite_c.par")
            continue
        if name not in PC_MEMBERS:
            continue
        raw = unpack(entry)
        image = Image.open(io.BytesIO(raw))
        image.load()
        if image.format != "PNG":
            raise ValueError(f"Expected a native PNG: {name}")
        # These PC keyboard atlases are already PNG: preserve their exact bytes.
        (args.output / name).write_bytes(raw)
        if args.raw:
            (args.raw / name).write_bytes(raw)
        manifest["native_pngs"].append({"archive_member": "sprite_c.par", "texture": name,
                                       "output": name, "width": image.width, "height": image.height,
                                       "png_sha256": hashlib.sha256(raw).hexdigest()})
        print(f"{name}: {image.width} x {image.height} (original PNG)")
    for output, (atlas, rect) in CROPS.items():
        image = Image.open(args.output / atlas).crop(rect)
        image.save(args.output / output)
        manifest["crops"].append({"output": output, "atlas": atlas,
                                 "rect_ltrb": rect, "width": image.width, "height": image.height,
                                 "png_sha256": hashlib.sha256((args.output / output).read_bytes()).hexdigest()})
    (args.output / "source-manifest.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
