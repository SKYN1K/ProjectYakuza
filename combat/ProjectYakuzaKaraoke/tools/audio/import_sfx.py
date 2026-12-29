"""Import original nonmusical karaoke UI/percussion effects from local Yakuza 0.

Requires vgmstream-cli. Only the explicit cue whitelist below is decoded.
No songs, vocals, result jingles, or encrypted HCA streams are imported.
"""
from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path
import struct
import subprocess
import sys
import tempfile
import wave

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "ui"))
from import_ui import entries, unpack

# Original minig_karaoke bank: name -> (cue ID, AWB waveform ID).
CUES = {
    "hand01": (3, 2), "hand02": (4, 3), "hand_long": (5, 4),
    "mar_single01": (6, 15), "mar_single02": (7, 16), "mar_long01": (8, 14),
    "tamb_long01": (9, 19), "tamb_long02": (10, 20),
    "tamb_single01": (11, 21), "tamb_single02": (12, 22),
    "snea_long": (20, 17), "snea_single01": (24, 18),
    "menu_cancel": (18, 8), "menu_select": (21, 13), "menu_decide": (22, 9),
    "karaoke_ui_jacket_in": (25, 10), "karaoke_ui_ld_out": (26, 11),
    "karaoke_ui_result_stamp": (27, 12),
}


def sha(data):
    return hashlib.sha256(data).hexdigest()


def read_utf(data):
    """Read the unencrypted CRI @UTF tables stored in the selected ACB."""
    if data[:4] != b"@UTF":
        raise ValueError("Expected an unencrypted @UTF table")
    size, version, rows, strings, blobs, title, columns, width, count = struct.unpack_from(">IHHIIIHHI", data, 4)
    if size + 8 > len(data) or count > 100000 or columns > 256:
        raise ValueError("Invalid @UTF bounds")
    rows += 8
    strings += 8
    blobs += 8
    def string(offset):
        start = strings + offset
        return data[start:data.index(b"\0", start)].decode("utf-8")
    formats = {0: "B", 1: "b", 2: "H", 3: "h", 4: "I", 5: "i", 6: "Q", 7: "q", 8: "f", 9: "d", 10: "I", 11: "II"}
    def value(kind, pos):
        fmt = ">" + formats[kind]
        values = struct.unpack_from(fmt, data, pos)
        result = values[0]
        if kind == 10:
            result = string(result)
        if kind == 11:
            offset, length = values
            if blobs + offset + length > len(data):
                raise ValueError("@UTF blob outside table")
            result = data[blobs + offset:blobs + offset + length]
        return result, struct.calcsize(fmt)
    schema, pos = [], 32
    for _ in range(columns):
        flags, name = struct.unpack_from(">BI", data, pos)
        pos += 5
        storage, kind, constant = flags & 0xf0, flags & 15, None
        if storage == 0x30:
            constant, length = value(kind, pos)
            pos += length
        if storage not in (0x10, 0x30, 0x50):
            raise ValueError("Unsupported @UTF storage")
        schema.append((string(name), storage, kind, constant))
    result = []
    for row in range(count):
        pos, item = rows + row * width, {}
        for name, storage, kind, constant in schema:
            if storage == 0x50:
                item[name], length = value(kind, pos)
                pos += length
            else:
                item[name] = constant if storage == 0x30 else b"" if kind == 11 else "" if kind == 10 else 0
        if pos != rows + (row + 1) * width:
            raise ValueError("@UTF row width mismatch")
        result.append(item)
    return result


def awb_members(data):
    if data[:8] != b"AFS2\x01\x04\x02\x00":
        raise ValueError("Unsupported AWB header")
    count, alignment, subkey = struct.unpack_from("<IHH", data, 8)
    if not alignment or count > 10000:
        raise ValueError("Invalid AWB bounds")
    ids = struct.unpack_from("<" + str(count) + "H", data, 16)
    offsets = struct.unpack_from("<" + str(count + 1) + "I", data, 16 + count * 2)
    result = {}
    for index, ident in enumerate(ids):
        start = (offsets[index] + alignment - 1) // alignment * alignment
        end = offsets[index + 1]
        if not 0 <= start < end <= len(data) or ident in result:
            raise ValueError("Invalid AWB member bounds")
        result[ident] = (index + 1, data[start:end])
    return result


def require_plain_hca(data):
    """Accept only the known unencrypted HCA header layout; never supply keys."""
    if data[:4] != b"HCA\0" or data[8:12] != b"fmt\0" or data[24:28] != b"comp":
        raise ValueError("Unsupported HCA header; refusing decode")
    header_size = struct.unpack_from(">H", data, 6)[0]
    pos = 40
    if data[pos:pos + 4] == b"loop":
        pos += 16
    if pos + 6 > header_size or data[pos:pos + 6] != b"ciph\0\0":
        raise ValueError("HCA encryption or unknown cipher status; refusing decode")


def add_wave_loop(path, rate, samples, loop):
    """Append standard RIFF smpl metadata; source PCM stays byte-identical.

    vgmstream uses an exclusive loop end; RIFF smpl stores the last sample.
    """
    data = path.read_bytes()
    if data[:4] != b"RIFF" or data[8:12] != b"WAVE":
        raise ValueError("Expected RIFF WAVE output")
    pos = 12
    while pos + 8 <= len(data):
        size = struct.unpack_from("<I", data, pos + 4)[0]
        if data[pos:pos + 4] == b"smpl":
            raise ValueError("Decoder unexpectedly supplied smpl metadata")
        pos += 8 + size + size % 2
    if pos != len(data) or not 0 <= loop["start"] < loop["end"] <= samples:
        raise ValueError("Invalid RIFF chunk or loop bounds")
    smpl = struct.pack("<15I", 0, 0, round(1_000_000_000 / rate), 60, 0, 0, 0, 1, 0,
                       0, 0, loop["start"], loop["end"] - 1, 0, 0)
    result = data + b"smpl" + struct.pack("<I", len(smpl)) + smpl
    result = result[:4] + struct.pack("<I", len(result) - 8) + result[8:]
    path.write_bytes(result)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("game", type=Path)
    parser.add_argument("--decoder", required=True, type=Path, help="Existing vgmstream-cli executable")
    parser.add_argument("--output", type=Path, default=Path(__file__).resolve().parents[2] / "42/media/sound/PYKaraokeSFX")
    args = parser.parse_args()
    archive_path = args.game / "media/data/soundpar/sound.par"
    archive = archive_path.read_bytes()
    entry = next(item for item in entries(archive) if item[0] == "4a17.acb")
    bank = unpack(entry)
    header = read_utf(bank)[0]
    if header["Name"] != "minig_karaoke":
        raise ValueError("Unexpected cue bank")
    cue_table = read_utf(header["CueTable"])
    cue_names = {item["CueName"]: cue_table[item["CueIndex"]]["CueId"] for item in read_utf(header["CueNameTable"])}
    members = awb_members(header["AwbFile"])
    for name, (cue_id, waveform_id) in CUES.items():
        if cue_names.get(name) != cue_id:
            raise ValueError("Cue identity changed: " + name)
        require_plain_hca(members[waveform_id][1])
    args.output.mkdir(parents=True, exist_ok=True)
    manifest = {"source": archive_path.relative_to(args.game).as_posix(), "archive_sha256": sha(archive),
                "bank": entry[0], "bank_name": header["Name"], "bank_sha256": sha(bank),
                "acb_volume": header["AcbVolume"], "decoder": args.decoder.name,
                "decoder_sha256": sha(args.decoder.read_bytes()), "sounds": []}
    with tempfile.TemporaryDirectory(prefix="pykaraoke-sfx-") as temp:
        bank_path = Path(temp) / "4a17.acb"
        bank_path.write_bytes(bank)
        for name, (cue_id, waveform_id) in CUES.items():
            stream_index, hca = members[waveform_id]
            meta = json.loads(subprocess.check_output([str(args.decoder), "-I", "-m", "-s", str(stream_index), str(bank_path)]))
            if meta["streamInfo"]["name"] != name or meta["encoding"] != "CRI HCA":
                raise ValueError("Decoder cue mismatch: " + name)
            output = args.output / (name + ".wav")
            subprocess.run([str(args.decoder), "-i", "-s", str(stream_index), "-o", str(output), str(bank_path)], check=True, capture_output=True)
            with wave.open(str(output), "rb") as wav:
                if (wav.getframerate(), wav.getnchannels(), wav.getnframes(), wav.getsampwidth()) != (meta["sampleRate"], meta["channels"], meta["numberOfSamples"], 2):
                    raise ValueError("PCM output differs from source metadata: " + name)
                pcm = wav.readframes(wav.getnframes())
            if meta["loopingInfo"]:
                add_wave_loop(output, meta["sampleRate"], meta["numberOfSamples"], meta["loopingInfo"])
                with wave.open(str(output), "rb") as wav:
                    if wav.readframes(wav.getnframes()) != pcm:
                        raise ValueError("Loop metadata altered PCM: " + name)
            manifest["sounds"].append({"cue": name, "cue_id": cue_id, "waveform_id": waveform_id,
                "stream_index": stream_index, "hca_cipher": 0, "hca_sha256": sha(hca),
                "output": output.name, "wav_sha256": sha(output.read_bytes()), "sample_rate": meta["sampleRate"],
                "channels": meta["channels"], "samples": meta["numberOfSamples"],
                "duration_seconds": meta["numberOfSamples"] / meta["sampleRate"],
                "pcm_sha256": sha(pcm), "loop": meta["loopingInfo"],
                "loop_end_exclusive": True, "wav_smpl_loop": bool(meta["loopingInfo"]),
                "decoder_version": meta["version"]})
            print(f"{name}: {meta['numberOfSamples'] / meta['sampleRate']:.3f}s, {meta['sampleRate']} Hz")
    (args.output / "source-manifest.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
