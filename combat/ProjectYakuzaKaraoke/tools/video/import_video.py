"""Prepare the user's own silent karaoke clips. Run manually, outside the game."""
from pathlib import Path
import os
import stat
import struct
import subprocess
import tempfile


ROOT = Path.home() / "Zomboid"
LIMIT = 16 * 1024 * 1024  # Viewpoint's per-file limit
SECONDS = 48
SLOTS = (4, 5, 6)


def directory(parent, name, create=False):
    child = parent / name
    if create:
        child.mkdir(exist_ok=True)
    if child.is_symlink() or child.resolve() != child or not child.is_dir():
        raise ValueError(f"Expected a local directory without redirects: {child}")
    return child


def regular(path):
    info = path.lstat()
    if not stat.S_ISREG(info.st_mode) or info.st_nlink != 1 or path.resolve() != path:
        raise ValueError(f"Expected a regular file without links: {path.name}")


def pack(stream):
    # image2pipe writes self-contained JPEGs without a container. Metadata is
    # disabled at encode time so the EOI/SOI boundary is unambiguous.
    if not stream.startswith(b"\xff\xd8") or not stream.endswith(b"\xff\xd9"):
        raise ValueError("The decoder produced no complete video stream.")
    frames = stream[2:-2].split(b"\xff\xd9\xff\xd8")
    if not 1 <= len(frames) <= 960:
        raise ValueError("Unexpected video length.")
    data = bytearray(struct.pack(">4sI", b"PYK1", len(frames)))
    for frame in frames:
        size = len(frame) + 4
        if size > 262144:
            raise ValueError("Oversized frame.")
        data.extend(struct.pack(">I", size))
        data.extend(b"\xff\xd8")
        data.extend(frame)
        data.extend(b"\xff\xd9")
    return data, len(frames)


def encode(path, ffmpeg):
    regular(path)
    # Pass a single open file via stdin. No input paths or URLs reach FFmpeg.
    with path.open("rb") as source:
        for fps, quality in ((20, 6), (18, 9), (15, 13), (12, 19)):
            source.seek(0)
            filters = (f"fps={fps},scale=640:360:force_original_aspect_ratio=decrease,"
                       "pad=640:360:(ow-iw)/2:(oh-ih)/2,setsar=1")
            args = [ffmpeg, "-nostdin", "-hide_banner", "-loglevel", "error", "-xerror",
                    "-protocol_whitelist", "fd,pipe", "-f", "usm", "-i", "fd:",
                    "-map", "0:v:0", "-map_metadata", "-1", "-an", "-sn", "-dn",
                    "-vf", filters, "-frames:v", str(SECONDS * fps),
                    "-pix_fmt", "yuvj420p", "-c:v", "mjpeg", "-threads", "2",
                    "-q:v", str(quality), "-fs", str(LIMIT), "-f", "image2pipe", "pipe:1"]
            result = subprocess.run(args, stdin=source, stdout=subprocess.PIPE,
                                    check=True, timeout=180, cwd=Path(ffmpeg).parent)
            if len(result.stdout) >= LIMIT:
                continue
            data, count = pack(result.stdout)
            if len(data) <= LIMIT:
                return data, count
    raise ValueError("Clip exceeds the 16 MiB playback cache. Use a shorter clip.")


def save(path, data):
    if path.exists() or path.is_symlink():
        regular(path)
        with path.open("rb") as old:
            if old.read(4) != b"PYK1":
                raise ValueError(f"Existing {path.name} is not a karaoke cache.")
    scratch = None
    try:
        with tempfile.NamedTemporaryFile(dir=path.parent, delete=False) as tmp:
            scratch = Path(tmp.name)
            tmp.write(data)
        scratch.replace(path)
    finally:
        if scratch is not None:
            scratch.unlink(missing_ok=True)


def main():
    if not ROOT.is_dir() or ROOT.resolve() != ROOT:
        raise ValueError("Expected the local Zomboid profile directory.")
    source = directory(directory(ROOT, "mod_storage", True), "ProjectYakuzaKaraoke", True)
    paths = [(slot, source / f"PYK_0{slot}.usm") for slot in SLOTS]
    chosen = [(slot, path) for slot, path in paths if path.is_file()]
    if not chosen:
        print(f"Put your own PYK_04.usm, PYK_05.usm or PYK_06.usm in {source} and run again.")
        return 0
    # Exclude the current directory and relative paths when locating the installed codec.
    paths = (Path(p) / "ffmpeg.exe" for p in os.get_exec_path() if Path(p).is_absolute())
    ffmpeg = next((str(path.resolve()) for path in paths if path.is_file()), None)
    if not ffmpeg:
        raise ValueError("FFmpeg with CRI USM support must be installed on PATH.")
    library = directory(directory(ROOT, "viewpoint-addons", True), "py.karaokevideo", True)
    failed = False
    for slot, path in chosen:
        try:
            data, count = encode(path, ffmpeg)
            save(library / f"slot{slot}.bin", data)
            print(f"{path.name} ready ({count} silent frames, {len(data)/1048576:.1f} MiB)")
        except (ValueError, OSError, subprocess.SubprocessError) as exc:
            print(f"{path.name} unavailable ({exc})")
            failed = True
    return int(failed)


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except (OSError, ValueError) as exc:
        raise SystemExit(str(exc))
