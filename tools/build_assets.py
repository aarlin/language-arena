"""Packs the source art into the few small textures the game loads at runtime.

usage: python tools/build_assets.py        (needs Pillow; rerun after changing anything in assets/)

The runners seen from behind come from tools/runner_art.py, the controller from tools/controls_art.py. Writes assets/packed/*.png, src/data/atlas.lua, src/data/catalogs.lua and tools/icon.jpg. Words come from
tools/catalogs.json: id, characters, pinyin, English, simplified (for the voice), then an emoji code or a color. The source PNGs are up to 1200 px wide but drawn at
100 px, so frames are resized here once instead of being decoded and shrunk by the console.
"""
import json
import math
import pathlib

from PIL import Image, ImageDraw, ImageFont

import controls_art
import runner_art

ROOT = pathlib.Path(__file__).resolve().parent.parent
ASSETS, PACKED = ROOT / "assets", ROOT / "assets" / "packed"
CHARACTERS = ["raccoon", "sheep", "pig", "cow", "chicken"]
FRAMES = {"dance": 23, "ko": 10}  # shown on the results screen
FRAME_WIDTH = 150
OBJECT_SIZE = 144
PORTRAIT_SIZE = 180
BACKGROUND_SIZE = (1280, 720)
GLYPH_PAD = 1
ASCII = "".join(map(chr, range(32, 127)))
CATALOGS = json.loads((ROOT / "tools" / "catalogs.json").read_text(encoding="utf-8"))
WORDS = [word for catalog in CATALOGS for word in catalog["words"]]
HANZI = "".join(word[1] for word in WORDS)
TITLES = "".join(catalog["title"] for catalog in CATALOGS)
READING = ASCII + "".join(word[2] for word in WORDS) + HANZI + TITLES
FONTS = {"small": (18, READING), "medium": (26, READING), "large": (56, HANZI + ASCII)}
TRAIN_COLORS = [("#e4573d", "#a93423"), ("#3c8fd1", "#235f94"), ("#3fae7c", "#25775a")]  # keep in step with race/view.lua
SMOOTH = 4  # shapes are drawn this much bigger, then shrunk
OUTLINE = "#33262b"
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
    units = 96  # everything below is laid out on a 96x96 square
    image, draw = canvas(units, units)
    final = lambda: image.convert("RGBa").resize((OBJECT_SIZE, OBJECT_SIZE), Image.LANCZOS).convert("RGBA")
    if word[5].startswith("#"):
        middle = units / 2
        blob = [(middle + (39 + 5 * math.sin(5 * a)) * math.cos(a), middle + (39 + 5 * math.sin(5 * a)) * math.sin(a))
                for a in (step * math.tau / 180 for step in range(180))]
        draw.polygon(scaled(blob), fill=word[5])
        draw.line(scaled(blob + blob[:2]), fill=OUTLINE if word[0] != "black" else "#e8e8e8", width=3 * SMOOTH, joint="curve")
        draw.ellipse(scaled([(28, 24), (44, 34)]), fill="#ffffff" if word[0] != "white" else "#dfe3e8")
        return final()
    draw.ellipse(scaled([(2, 2), (94, 94)]), fill="#f4e3b5", outline="#c79a4b", width=3 * SMOOTH)
    image.alpha_composite(load(ASSETS / "words" / f"{word[0]}.png", (66 * SMOOTH, 66 * SMOOTH)), (15 * SMOOTH, 15 * SMOOTH))
    return final()


def pine_tree():
    image, draw = canvas(200, 300)
    draw.rounded_rectangle(scaled([(88, 230), (112, 298)]), 5 * SMOOTH, fill="#6d4a3b", outline=OUTLINE, width=2 * SMOOTH)
    for top, bottom, half in ((130, 255, 92), (70, 185, 74), (10, 115, 54)):
        tier = [(100, top), (100 + half, bottom), (100 + half * 0.5, bottom - 9), (100, bottom + 5), (100 - half * 0.5, bottom - 9), (100 - half, bottom)]
        draw.polygon(scaled(tier), fill="#2f6b4f")
        draw.polygon(scaled([(100, top), (100 + half, bottom), (100 + half * 0.5, bottom - 9), (112, bottom - 2)]), fill="#3f8560")
        draw.line(scaled(tier + tier[:2]), fill=OUTLINE, width=2 * SMOOTH, joint="curve")
    return shrink(image)


def bush():
    image, draw = canvas(180, 100)
    blobs = ((45, 62, 38), (92, 48, 46), (138, 64, 36))
    for grow, color, shift in ((2, OUTLINE, 0), (0, "#4d8f3c", 0), (-9, "#74b84f", -5)):
        for x, y, radius in blobs:
            draw.ellipse(scaled([(x - radius - grow, y - radius - grow + shift), (x + radius + grow, y + radius + grow + shift)]), fill=color)
        if grow >= 0:
            draw.rectangle(scaled([(12 - grow, 72), (170 + grow, 97 + grow)]), fill=color)
    return shrink(image)


def log():
    """A fallen trunk across one lane; runners have to jump it."""
    image, draw = canvas(170, 62)
    draw.rounded_rectangle(scaled([(2, 6), (150, 58)]), 24 * SMOOTH, fill="#7d5642", outline=OUTLINE, width=3 * SMOOTH)
    draw.rounded_rectangle(scaled([(14, 12), (138, 24)]), 6 * SMOOTH, fill="#9c6f55")
    for x, y, length in ((30, 36, 40), (84, 44, 34), (60, 30, 24)):
        draw.line(scaled([(x, y), (x + length, y)]), fill="#5f3f33", width=2 * SMOOTH)
    draw.ellipse(scaled([(122, 6), (167, 58)]), fill="#d9b48a", outline=OUTLINE, width=3 * SMOOTH)
    draw.ellipse(scaled([(133, 19), (156, 45)]), outline="#a87d56", width=2 * SMOOTH)
    return shrink(image)


def low_barrier():
    """A striped board on legs: jump it."""
    image, draw = canvas(140, 78)
    for x in (22, 106):
        draw.rectangle(scaled([(x, 20), (x + 12, 76)]), fill="#6b7480", outline=OUTLINE, width=2 * SMOOTH)
    board, board_draw = canvas(140, 78)
    board_draw.rectangle(scaled([(4, 6), (136, 42)]), fill="#ffffff")
    for x in range(-20, 150, 36):
        board_draw.polygon(scaled([(x, 42), (x + 18, 42), (x + 36, 6), (x + 18, 6)]), fill="#e0413b")
    mask, mask_draw = canvas(140, 78)
    mask_draw.rounded_rectangle(scaled([(4, 6), (136, 42)]), 6 * SMOOTH, fill="white")
    image.paste(board, (0, 0), mask.getchannel("A"))
    draw.rounded_rectangle(scaled([(4, 6), (136, 42)]), 6 * SMOOTH, outline=OUTLINE, width=3 * SMOOTH)
    return shrink(image)


def high_barrier():
    """A sign hanging at head height between two posts: roll under it."""
    image, draw = canvas(150, 180)
    for x in (4, 134):
        draw.rectangle(scaled([(x, 6), (x + 12, 178)]), fill="#6b7480", outline=OUTLINE, width=2 * SMOOTH)
    draw.rounded_rectangle(scaled([(2, 10), (148, 104)]), 8 * SMOOTH, fill="#f6b53c", outline=OUTLINE, width=3 * SMOOTH)
    for y in (30, 58):
        draw.line(scaled([(48, y), (75, y + 24), (102, y)]), fill=OUTLINE, width=9 * SMOOTH, joint="curve")
    return shrink(image)


def train_front(color, dark):
    image, draw = canvas(140, 150)
    draw.rounded_rectangle(scaled([(3, 3), (137, 140)]), 16 * SMOOTH, fill=color, outline=OUTLINE, width=3 * SMOOTH)
    draw.rectangle(scaled([(5, 92), (135, 112)]), fill=dark)
    draw.rounded_rectangle(scaled([(16, 22), (124, 78)]), 9 * SMOOTH, fill="#2b3947", outline=OUTLINE, width=3 * SMOOTH)
    draw.polygon(scaled([(28, 74), (48, 26), (66, 26), (46, 74)]), fill="#5d7488")
    draw.rectangle(scaled([(68, 24), (72, 77)]), fill=OUTLINE)
    for x in (30, 110):
        draw.ellipse(scaled([(x - 11, 91), (x + 11, 113)]), fill="#fff6c9", outline=OUTLINE, width=2 * SMOOTH)
    draw.rounded_rectangle(scaled([(8, 122), (132, 147)]), 6 * SMOOTH, fill="#49505a", outline=OUTLINE, width=3 * SMOOTH)
    return shrink(image)


def warning_sign():
    image, draw = canvas(80, 74)
    draw.polygon(scaled([(40, 4), (77, 70), (3, 70)]), fill="#ffd93b")
    draw.line(scaled([(40, 4), (77, 70), (3, 70), (40, 4), (77, 70)]), fill="#c62828", width=6 * SMOOTH, joint="curve")
    draw.rounded_rectangle(scaled([(36, 26), (44, 50)]), 3 * SMOOTH, fill=OUTLINE)
    draw.ellipse(scaled([(35, 54), (45, 64)]), fill=OUTLINE)
    return shrink(image)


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

    sheet, rects = pack({(name, n): image for name in CHARACTERS for n, image in enumerate(runner_art.frames(name))}, 2048)
    sheet.save(PACKED / "runners.png", optimize=True)
    out.append(f"  runners = {{ width = {sheet.width}, height = {sheet.height}, frames = {{")
    for name in CHARACTERS:
        out.append(f"    {name} = {{" + ",".join(rect(r) for (owner, _), r in sorted(rects.items(), key=lambda item: item[0]) if owner == name) + "},")
    out.append("  } },")
    print(f"runners: {sheet.size}")

    cells, advances = glyph_cells()
    cells["scenery", "tree"], cells["scenery", "bush"], cells["scenery", "log"] = pine_tree(), bush(), log()
    cells["scenery", "low"], cells["scenery", "high"], cells["scenery", "warning"] = low_barrier(), high_barrier(), warning_sign()
    cells["scenery", "controller"] = controls_art.controller(str(ASSETS / "fonts" / "SourceHanSansSC-Regular.otf"))
    cells["scenery", "boot"], cells["scenery", "star"] = controls_art.boot(), controls_art.star()
    for number, (color, dark) in enumerate(TRAIN_COLORS, 1):
        cells["scenery", f"train{number}"] = train_front(color, dark)
    for path in sorted((ASSETS / "falling-objects").glob("*.png")):
        cells["object", path.stem] = load(path, (OBJECT_SIZE, OBJECT_SIZE))
    for word in WORDS:
        if len(word) > 5:
            cells["object", word[0]] = word_picture(word)
    for name in CHARACTERS:
        cells["portrait", name] = load(ASSETS / "characters" / name / f"{name}.png", (PORTRAIT_SIZE, PORTRAIT_SIZE))
    sheet, rects = pack(cells, 2048)
    sheet.save(PACKED / "ui.png", optimize=True)
    print(f"ui: {sheet.size}")
    out.append(f"  ui = {{ width = {sheet.width}, height = {sheet.height}, glyphPad = {GLYPH_PAD},")
    for kind, title in (("object", "objects"), ("portrait", "portraits"), ("scenery", "scenery")):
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
