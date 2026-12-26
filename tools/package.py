"""Builds dist/LanguageArena.nro from this project and an official LOVE Potion lovepotion.nro.

usage: python tools/package.py path/to/lovepotion.nro

An .nro may carry a trailing asset section (icon, title metadata, romfs). This rewrites the icon and
metadata, keeps LOVE Potion's own romfs, and appends the zipped game, which LOVE Potion mounts at boot.
"""
import io
import pathlib
import struct
import sys
import zipfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
TITLE, AUTHOR, VERSION = "Language Arena", "Aaron Lin", "1.0.0"
ASSET_HEADER = "<4sI6Q"  # magic, version, then offset+size for icon, nacp, romfs
NACP_SIZE, LANGUAGES, LANGUAGE_SIZE, NAME_SIZE, VERSION_AT = 0x4000, 16, 0x300, 0x200, 0x3060


def zip_game() -> bytes:
    files = [ROOT / name for name in ("conf.lua", "main.lua", "config.lua", "constants.lua", "logger.lua")]
    for folder in ("src", "lib", "assets/packed", "assets/voice"):
        files += [path for path in (ROOT / folder).rglob("*") if path.is_file()]
    out = io.BytesIO()
    with zipfile.ZipFile(out, "w") as archive:
        for path in sorted(files):
            # Audio and images stay uncompressed so the console can read them cheaply.
            kind = zipfile.ZIP_DEFLATED if path.suffix == ".lua" else zipfile.ZIP_STORED
            info = zipfile.ZipInfo(path.relative_to(ROOT).as_posix(), (2026, 1, 1, 0, 0, 0))
            archive.writestr(info, path.read_bytes(), kind)
    return out.getvalue()


def rename(nacp: bytes) -> bytes:
    if len(nacp) != NACP_SIZE:
        raise ValueError(f"unexpected NACP size {len(nacp):#x}")
    data = bytearray(nacp)
    entry = TITLE.encode().ljust(NAME_SIZE, b"\0") + AUTHOR.encode().ljust(LANGUAGE_SIZE - NAME_SIZE, b"\0")
    data[: LANGUAGES * LANGUAGE_SIZE] = entry * LANGUAGES
    data[VERSION_AT : VERSION_AT + 16] = VERSION.encode().ljust(16, b"\0")
    return bytes(data)


def split_nro(nro: bytes):
    if nro[0x10:0x14] != b"NRO0":
        raise ValueError("not an NRO file")
    size = struct.unpack_from("<I", nro, 0x18)[0]
    magic, version, _, _, nacp_at, nacp_len, romfs_at, romfs_len = struct.unpack_from(ASSET_HEADER, nro, size)
    if magic != b"ASET" or version != 0:
        raise ValueError("NRO has no asset section")
    part = lambda at, length: nro[size + at : size + at + length]
    return nro[:size], part(nacp_at, nacp_len), part(romfs_at, romfs_len)


def build(nro_path: pathlib.Path) -> None:
    code, nacp, romfs = split_nro(nro_path.read_bytes())
    icon, nacp = (ROOT / "tools" / "icon.jpg").read_bytes(), rename(nacp)
    icon_at = struct.calcsize(ASSET_HEADER)
    nacp_at = icon_at + len(icon)
    romfs_at = (nacp_at + len(nacp) + 0xF) & ~0xF
    header = struct.pack(ASSET_HEADER, b"ASET", 0, icon_at, len(icon), nacp_at, len(nacp), romfs_at, len(romfs))
    assets = (header + icon + nacp).ljust(romfs_at, b"\0") + romfs
    game = zip_game()
    dist = ROOT / "dist"
    dist.mkdir(exist_ok=True)
    (dist / "LanguageArena.love").write_bytes(game)
    (dist / "LanguageArena.nro").write_bytes(code + assets + game)
    print(f"LanguageArena.nro {(len(code) + len(assets) + len(game)) / 1e6:.1f} MB, LanguageArena.love {len(game) / 1e6:.1f} MB")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    build(pathlib.Path(sys.argv[1]))
