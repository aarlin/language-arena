"""Packs the source art into the few small textures the game loads at runtime.

usage: python tools/build_assets.py        (needs Pillow; rerun after changing anything in assets/)

Writes assets/packed/*.png, src/data/atlas.lua, src/data/catalogs.lua and tools/icon.jpg. Words come from
tools/catalogs.json: id, characters, pinyin, English, simplified (for the voice), then an emoji code or a color. The source PNGs are up to 1200 px wide but drawn at
100 px, so frames are resized here once instead of being decoded and shrunk by the console.
"""
import json
import math
import pathlib
import random

from PIL import Image, ImageDraw, ImageFont

ROOT = pathlib.Path(__file__).resolve().parent.parent
ASSETS, PACKED = ROOT / "assets", ROOT / "assets" / "packed"
CHARACTERS = ["raccoon", "sheep", "pig", "cow", "chicken"]
FRAMES = {"idle": 23, "walk": 12, "run": 12, "jump": 8, "kick": 6, "ko": 10}  # keep in step with components/animation.lua
FRAME_WIDTH = 100  # Constants.PLAYER_WIDTH: every frame is drawn exactly this wide
OBJECT_SIZE = 96  # drawn at 48
PORTRAIT_SIZE = 130  # character select box width minus padding
BACKGROUND_SIZE = (1920, 1080)
GLYPH_PAD = 1
ASCII = "".join(map(chr, range(32, 127)))
CATALOGS = json.loads((ROOT / "tools" / "catalogs.json").read_text(encoding="utf-8"))
WORDS = [word for catalog in CATALOGS for word in catalog["words"]]
HANZI = "".join(word[1] for word in WORDS)
TITLES = "".join(catalog["title"] for catalog in CATALOGS)
READING = ASCII + "".join(word[2] for word in WORDS) + HANZI + TITLES
FONTS = {"small": (14, READING), "medium": (24, READING), "large": (56, HANZI)}
SMOOTH = 4  # shapes are drawn this much bigger, then shrunk
GRASS, GRASS_LIGHT, GRASS_DARK = "#7cb342", "#aed158", "#4d7c2f"
SOIL, SOIL_DARK, STONE, OUTLINE = "#7a5648", "#5b3f3a", "#9b8078", "#33262b"
GAP = 2


def trimmed(path):
    """Some frames sit in a large empty square, which would make the character tiny; cut those down to the art."""
    image = Image.open(path).convert("RGBA")
    return image.crop(image.getchannel("A").getbbox()) if image.size == (800, 800) else image


def load(path, size):
    """Resizes with premultiplied alpha so transparent pixels do not darken the edges."""
    return trimmed(path).convert("RGBa").resize(size, Image.LANCZOS).convert("RGBA")


def pack(cells, width):
    """Places {key: image} on shelves, tallest first. Returns the sheet and {key: (x, y, w, h)}."""
    rects, x, y, row = {}, GAP, GAP, 0
    for key, image in sorted(cells.items(), key=lambda item: -item[1].height):
        if x + image.width + GAP > width:
            x, y, row = GAP, y + row + GAP, 0
        rects[key] = (x, y, image.width, image.height)
        x, row = x + image.width + GAP, max(row, image.height)
    sheet = Image.new("RGBA", (width, (y + row + GAP + 3) // 4 * 4))
    for key, image in cells.items():
        sheet.paste(image, rects[key][:2])
    return sheet, rects


def character_cells(name):
    cells = {}
    for state, count in FRAMES.items():
        for number in range(1, count + 1):
            path = ASSETS / "characters" / name / state / f"{number:04}.png"
            if not path.exists():
                print(f"warning: {path.relative_to(ROOT)} is missing, repeating the frame before it")
                cells[state, number] = cells[state, number - 1]
                continue
            source = trimmed(path)
            height = round(source.height * FRAME_WIDTH / source.width)
            cells[state, number] = load(path, (FRAME_WIDTH, height))
    return cells


def glyph_cells():
    cells, advances = {}, {}
    for name, (size, chars) in FONTS.items():
        font = ImageFont.truetype(str(ASSETS / "fonts" / "SourceHanSansSC-Regular.otf"), size)
        height = sum(font.getmetrics())
        for char in sorted(set(chars)):
            advances[name, char] = font.getlength(char)
            mask = Image.new("L", (math.ceil(advances[name, char]) + 2 * GLYPH_PAD, height))
            ImageDraw.Draw(mask).text((GLYPH_PAD, 0), char, font=font, fill=255)
            cells[name, char] = Image.new("RGBA", mask.size, "white")
            cells[name, char].putalpha(mask)
    return cells, advances


def canvas(width, height):
    image = Image.new("RGBA", (width * SMOOTH, height * SMOOTH))
    return image, ImageDraw.Draw(image)


def shrink(image):
    size = (image.width // SMOOTH, image.height // SMOOTH)
    return image.convert("RGBa").resize(size, Image.LANCZOS).convert("RGBA")


def scaled(points):
    return [(x * SMOOTH, y * SMOOTH) for x, y in points]


def word_picture(word):
    """A color becomes a paint blob; an emoji is set on a round backdrop like the older animal pictures."""
    image, draw = canvas(OBJECT_SIZE, OBJECT_SIZE)
    if word[5].startswith("#"):
        middle = OBJECT_SIZE / 2
        blob = [(middle + (39 + 5 * math.sin(5 * a)) * math.cos(a), middle + (39 + 5 * math.sin(5 * a)) * math.sin(a))
                for a in (step * math.tau / 180 for step in range(180))]
        draw.polygon(scaled(blob), fill=word[5])
        draw.line(scaled(blob + blob[:2]), fill=OUTLINE if word[0] != "black" else "#e8e8e8", width=3 * SMOOTH, joint="curve")
        draw.ellipse(scaled([(28, 24), (44, 34)]), fill="#ffffff" if word[0] != "white" else "#dfe3e8")
        return shrink(image)
    draw.ellipse(scaled([(2, 2), (94, 94)]), fill="#f4e3b5", outline="#c79a4b", width=3 * SMOOTH)
    image = shrink(image)
    image.alpha_composite(load(ASSETS / "words" / f"{word[0]}.png", (66, 66)), (15, 15))
    return image


def grass(draw, width, depth, rng, wrap):
    """A band of turf along the top whose lower edge hangs down in uneven tufts."""
    xs = list(range(0, width + 1, 8))
    drops = [depth + rng.uniform(-3, 5) for _ in xs]
    if wrap:
        drops[-1] = drops[0]
    edge = list(zip(xs, drops))
    draw.polygon(scaled([(0, 0), (width, 0)] + [(x, y + 2) for x, y in edge[::-1]]), fill=GRASS_DARK)
    draw.polygon(scaled([(0, 0), (width, 0)] + edge[::-1]), fill=GRASS)
    draw.rectangle(scaled([(0, 0), (width, 3)]), fill=GRASS_LIGHT)


def floating_platform():
    rng, width, height = random.Random(4), 200, 48
    image, draw = canvas(width, height)
    under = [(x, 24 + 20 * math.sin(math.pi * x / width) ** 0.6 + rng.uniform(-3, 3)) for x in range(190, 9, -12)]
    shape = [(4, 6), (196, 6), (194, 22)] + under + [(6, 22)]
    draw.polygon(scaled(shape), fill=SOIL)
    for x, y, r in ((38, 25, 6), (84, 33, 8), (128, 27, 5), (160, 26, 7)):
        draw.ellipse(scaled([(x - r * 1.4, y - r * 0.7), (x + r * 1.4, y + r * 0.7)]), fill=STONE, outline=SOIL_DARK, width=SMOOTH)
    draw.line(scaled(shape + shape[:2]), fill=OUTLINE, width=2 * SMOOTH, joint="curve")
    turf, turf_draw = canvas(width, height)
    grass(turf_draw, width, 12, rng, wrap=False)
    mask, mask_draw = canvas(width, height)
    mask_draw.rounded_rectangle(scaled([(0, 0), (width - 1, 40)]), 8 * SMOOTH, fill="white")
    image.paste(turf, (0, 0), Image.composite(turf, mask, mask).getchannel("A"))
    return shrink(image)


def bouncy_platform():
    """A long mushroom cap: red with white spots, so it reads as springy."""
    width, height = 200, 48
    image, draw = canvas(width, height)
    draw.polygon(scaled([(78, 20), (122, 20), (114, 46), (86, 46)]), fill="#f3e3c8", outline=OUTLINE, width=2 * SMOOTH)
    draw.rounded_rectangle(scaled([(12, 14), (188, 27)]), 6 * SMOOTH, fill="#e8cfae", outline=OUTLINE, width=2 * SMOOTH)
    draw.rounded_rectangle(scaled([(0, 0), (199, 21)]), 10 * SMOOTH, fill="#e0413b", outline=OUTLINE, width=2 * SMOOTH)
    draw.rounded_rectangle(scaled([(10, 3), (189, 6)]), 2 * SMOOTH, fill="#f47a6d")
    for x, r in ((26, 5), (62, 6), (100, 5), (138, 6), (174, 5)):
        draw.ellipse(scaled([(x - r * 1.5, 12 - r), (x + r * 1.5, 12 + r)]), fill="#fff6ea")
    return shrink(image)


def ground_tile():
    rng, width, height = random.Random(9), 320, 50
    image, draw = canvas(width, height)
    draw.rectangle([0, 0, image.width, image.height], fill=SOIL)
    draw.rectangle(scaled([(0, 38), (width, height)]), fill=SOIL_DARK)
    for x, y, r in ((40, 31, 7), (110, 40, 9), (170, 29, 5), (232, 36, 8), (290, 28, 6)):
        draw.ellipse(scaled([(x - r * 1.5, y - r * 0.7), (x + r * 1.5, y + r * 0.7)]), fill=STONE, outline=OUTLINE, width=SMOOTH)
    grass(draw, width, 14, rng, wrap=True)
    tile = shrink(image)
    # One extra column each side, copied from the far edge, so scaled-up tiles do not show seams.
    padded = Image.new("RGBA", (width + 2, height))
    for x in (1 - width, 1 + width, 1):
        padded.paste(tile, (x, 0))
    return padded


def lua_text(text):
    return '"' + text.replace("\\", "\\\\").replace('"', '\\"') + '"'


def write_catalogs():
    out = ["-- Generated by tools/build_assets.py from tools/catalogs.json. Do not edit.", "return {"]
    for catalog in CATALOGS:
        out.append(f"  {{ id = {lua_text(catalog['id'])}, name = {lua_text(catalog['name'])}, title = {lua_text(catalog['title'])}, words = {{")
        for word in catalog["words"]:
            keys = zip(("id", "character", "pinyin", "meaning"), word)
            out.append("    { " + ", ".join(f"{key} = {lua_text(value)}" for key, value in keys) + " },")
        out.append("  } },")
    (ROOT / "src" / "data" / "catalogs.lua").write_text("\n".join(out + ["}", ""]), encoding="utf-8", newline="\n")


def rect(values):
    return "{" + ",".join(f"{v:g}" for v in values) + "}"


def main():
    PACKED.mkdir(exist_ok=True)
    out = ["-- Generated by tools/build_assets.py. Do not edit. Rectangles are x, y, w, h; glyphs add their advance.", "return {"]

    out.append("  characters = {")
    for name in CHARACTERS:
        sheet, rects = pack(character_cells(name), 1024)
        sheet.save(PACKED / f"{name}.png", optimize=True)
        out.append(f"    {name} = {{ width = {sheet.width}, height = {sheet.height}, frames = {{")
        for state, count in FRAMES.items():
            out.append(f"      {state} = {{" + ",".join(rect(rects[state, n]) for n in range(1, count + 1)) + "},")
        out.append("    } },")
        print(f"{name}: {sheet.size}")
    out.append("  },")

    cells, advances = glyph_cells()
    cells["platform", "floating"] = floating_platform()
    cells["platform", "bouncy"] = bouncy_platform()
    cells["platform", "ground"] = ground_tile()
    for path in sorted((ASSETS / "falling-objects").glob("*.png")):
        cells["object", path.stem] = load(path, (OBJECT_SIZE, OBJECT_SIZE))
    for word in WORDS:
        if len(word) > 5:
            cells["object", word[0]] = word_picture(word)
    for name in CHARACTERS:
        cells["portrait", name] = load(ASSETS / "characters" / name / f"{name}.png", (PORTRAIT_SIZE, PORTRAIT_SIZE))
    sheet, rects = pack(cells, 1024)
    x, y, w, h = rects["platform", "ground"]
    rects["platform", "ground"] = (x + 1, y, w - 2, h)
    sheet.save(PACKED / "ui.png", optimize=True)
    print(f"ui: {sheet.size}")
    out.append(f"  ui = {{ width = {sheet.width}, height = {sheet.height}, glyphPad = {GLYPH_PAD},")
    for kind, title in (("object", "objects"), ("portrait", "portraits"), ("platform", "platforms")):
        out.append(f"    {title} = {{" + ", ".join(f"{k[1]} = {rect(r)}" for k, r in rects.items() if k[0] == kind) + "},")
    out.append("    glyphs = {")
    for name in FONTS:
        out.append(f"      {name} = {{")
        for (kind, char), r in rects.items():
            if kind == name:
                out.append(f"        [{lua_text(char)}] = {rect((*r, round(advances[kind, char], 2)))},")
        out.append("      },")
    out += ["    },", "  },", "}", ""]
    (ROOT / "src" / "data" / "atlas.lua").write_text("\n".join(out), encoding="utf-8", newline="\n")
    write_catalogs()

    forest = Image.open(ASSETS / "background" / "forest.jpg").convert("RGB").resize(BACKGROUND_SIZE, Image.LANCZOS)
    forest.save(PACKED / "forest.png")
    load(ASSETS / "characters" / "raccoon" / "raccoon.png", (256, 256)).convert("RGB").save(ROOT / "tools" / "icon.jpg", quality=92)


if __name__ == "__main__":
    main()
