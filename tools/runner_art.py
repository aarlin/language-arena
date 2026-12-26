"""Draws the five characters from behind for the lane runner, in the flat outlined style of the original art.

frames(name) returns 8 running frames, then one each of jumping, rolling and kicking to the right (wider, with room for the leg).
"""
import math

from PIL import Image, ImageDraw

WIDTH, KICK_WIDTH, HEIGHT = 120, 180, 166  # drawing units; the game shows a runner about this many pixels wide
SCALE, SMOOTH = 1.5, 4  # baked size for a docked screen, and oversampling while drawing
UNIT = SCALE * SMOOTH
OUTLINE, LINE = "#241a1e", 2.2
RUN_FRAMES = 8

LOOKS = {  # main color, shadow, limbs, limb ends
    "raccoon": ("#9a5f38", "#74432a", "#8a5232", "#5e3522"),
    "sheep": ("#ffffff", "#c3ccd4", "#94797c", "#241a1e"),
    "pig": ("#f0bcac", "#e2927f", "#f0bcac", "#241a1e"),
    "cow": ("#ececec", "#c5c5cb", "#ececec", "#241a1e"),
    "chicken": ("#ffffff", "#ccd8ee", "#e9a13b", "#e9a13b"),
}


class Pen:
    def __init__(self, width=WIDTH):
        self.width = width
        self.image = Image.new("RGBA", (int(width * UNIT), int(HEIGHT * UNIT)))
        self.draw = ImageDraw.Draw(self.image)

    def oval(self, x, y, rx, ry, color, line=LINE):
        box = lambda grow: [(x - rx - grow) * UNIT, (y - ry - grow) * UNIT, (x + rx + grow) * UNIT, (y + ry + grow) * UNIT]
        if line:
            self.draw.ellipse(box(line), fill=OUTLINE)
        self.draw.ellipse(box(0), fill=color)

    def shaded(self, x, y, rx, ry, color, shadow):
        self.oval(x, y, rx, ry, shadow)
        self.oval(x + rx * 0.09, y - ry * 0.07, rx * 0.89, ry * 0.9, color, line=0)

    def shape(self, points, color, line=LINE):
        points = [(x * UNIT, y * UNIT) for x, y in points]
        self.draw.polygon(points, fill=color)
        if line:
            self.draw.line(points + points[:2], fill=OUTLINE, width=int(line * UNIT), joint="curve")

    def limb(self, start, end, thick, color):
        for grow, fill in ((LINE, OUTLINE), (0, color)):
            radius = thick / 2 + grow
            self.draw.line([(start[0] * UNIT, start[1] * UNIT), (end[0] * UNIT, end[1] * UNIT)], fill=fill, width=int(radius * 2 * UNIT))
            for x, y in (start, end):
                self.draw.ellipse([(x - radius) * UNIT, (y - radius) * UNIT, (x + radius) * UNIT, (y + radius) * UNIT], fill=fill)

    def finish(self):
        size = (int(self.width * SCALE), int(HEIGHT * SCALE))
        return self.image.convert("RGBa").resize(size, Image.LANCZOS).convert("RGBA")


def fluff(pen, x, y, rx, ry, color, shadow, count):
    """A woolly outline: a ring of puffs around a filled middle."""
    ring = [(x + rx * math.cos(a), y + ry * math.sin(a)) for a in (i * math.tau / count for i in range(count))]
    size = min(rx, ry) * 0.42
    for px, py in ring:
        pen.oval(px, py, size, size, OUTLINE, line=LINE)
    for px, py in ring:
        pen.oval(px, py, size, size, shadow if px < x - rx * 0.3 else color, line=0)
    pen.oval(x, y, rx, ry, color, line=0)


def legs(pen, name, lifts, base):
    _, _, limb, end = LOOKS[name]
    for side, lift in zip((-1, 1), lifts):
        hip, foot = (60 + side * 12, base), (60 + side * (13 - lift * 3), 157 - lift * 20)
        if name == "chicken":
            pen.limb(hip, foot, 5, limb)
            for toe in (-8, 0, 8):
                pen.limb(foot, (foot[0] + toe, foot[1] + 4 - lift * 7), 3.5, end)
            continue
        pen.limb(hip, foot, 13, limb)
        pen.oval(foot[0], foot[1] + 1, 8.5, 5 + lift * 3, end)


def arms(pen, name, swings, shoulder):
    main, _, limb, end = LOOKS[name]
    for side, swing in zip((-1, 1), swings):
        start, hand = (60 + side * 20, shoulder), (60 + side * (36 - swing * 3), shoulder + 20 - swing * 24)
        if name == "chicken":
            pen.limb(start, hand, 14, main)
            continue
        pen.limb(start, hand, 10, limb)
        pen.oval(hand[0], hand[1], 5.5, 5.5, end, line=0)


def tail(pen, name, sway, y):
    main, shadow, _, _ = LOOKS[name]
    if name == "raccoon":
        for i in range(7):
            pen.oval(60 + sway * i * 1.6, y + 24 - i * 5, 12 - abs(i - 2) * 1.2, 7, "#5e3522" if i % 2 == 0 else "#b5794c", line=LINE if i in (0, 6) else 1.2)
    elif name == "sheep":
        fluff(pen, 60 + sway * 3, y + 6, 8, 7, main, shadow, 7)
    elif name == "pig":
        curl = [(60 + sway * 2 + math.cos(a) * (3 + a), y + math.sin(a) * (3 + a)) for a in (i * 0.45 for i in range(18))]
        for width, color in ((6, OUTLINE), (3, "#e2927f")):
            pen.draw.line([(px * UNIT, py * UNIT) for px, py in curl], fill=color, width=int(width * UNIT), joint="curve")
    elif name == "cow":
        tip = (60 + sway * 12, y + 24)
        pen.limb((60, y - 4), tip, 3, main)
        pen.oval(tip[0], tip[1] + 4, 5, 8, "#6b4027")
    else:
        for spread in (-14, 14, 0):
            pen.shape([(54, y + 8), (60 + spread - 7, y - 18), (60 + spread + 5, y - 22), (66, y + 8)], main if spread == 0 else shadow)


def ears_behind(pen, name, y):
    main, shadow, limb, _ = LOOKS[name]
    for side in (-1, 1):
        at = lambda *points: [(60 + side * px, y + py) for px, py in points]
        if name == "raccoon":
            pen.shape(at((14, -24), (38, -46), (42, -10)), main)
        elif name == "sheep":
            pen.shape(at((34, -10), (56, -12), (54, 4), (36, 6)), limb)
        elif name == "pig":
            pen.shape(at((12, -26), (38, -42), (40, -10)), shadow)
        elif name == "cow":
            pen.shape(at((30, -20), (56, -26), (50, -6), (34, -6)), main)
            pen.shape(at((12, -28), (20, -48), (27, -24)), "#3a3135")
    if name == "chicken":
        for px, py, radius in ((-13, -34, 9), (0, -41, 11), (13, -34, 9)):
            pen.oval(60 + px, y + py, radius, radius, "#cc3a3d")


def head(pen, name, y):
    main, shadow, _, _ = LOOKS[name]
    if name == "raccoon":
        for side in (-1, 1):
            pen.shape([(60 + side * px, y + py) for px, py in ((26, -8), (50, 12), (42, 14), (45, 23), (24, 26))], "#5e3522")
    if name == "sheep":
        fluff(pen, 60, y, 33, 28, main, shadow, 15)
        return
    pen.shaded(60, y, 40 if name != "chicken" else 36, 33, main, shadow)
    if name == "cow":
        for px, py, rx, ry in ((-16, -12, 11, 9), (18, 4, 13, 10), (-8, 17, 8, 6)):
            pen.oval(60 + px, y + py, rx, ry, "#8d5a37", line=0)


def body(pen, name, y):
    main, shadow, _, _ = LOOKS[name]
    if name == "sheep":
        fluff(pen, 60, y, 23, 24, main, shadow, 12)
        return
    pen.shaded(60, y, 26, 31, main, shadow)
    if name == "cow":
        for px, py, rx, ry in ((-10, -8, 8, 7), (12, 10, 9, 8)):
            pen.oval(60 + px, y + py, rx, ry, "#8d5a37", line=0)


def draw_frame(name, lifts, swings, bob, sway):
    pen = Pen()
    legs(pen, name, lifts, 132 - bob)
    arms(pen, name, swings, 96 - bob)
    body(pen, name, 112 - bob)
    tail(pen, name, sway, 120 - bob)
    ears_behind(pen, name, 56 - bob)
    head(pen, name, 56 - bob)
    return pen.finish()


def draw_roll(name):
    """Tucked into a ball: head down in front, so mostly the back and tail show."""
    main, shadow, _, end = LOOKS[name]
    pen = Pen()
    ears_behind(pen, name, 118)
    if name == "sheep":
        fluff(pen, 60, 122, 34, 28, main, shadow, 14)
    else:
        pen.shaded(60, 122, 42, 36, main, shadow)
    if name == "cow":
        for x, y, rx, ry in ((42, 108, 11, 9), (80, 118, 12, 10), (52, 138, 8, 6)):
            pen.oval(x, y, rx, ry, "#8d5a37", line=0)
    tail(pen, name, 0.4, 112)
    for side in (-1, 1):
        pen.oval(60 + side * 17, 156, 11, 6, end)
    return pen.finish()


def draw_kick(name):
    """Balanced on the left leg, with the right one thrown out sideways."""
    _, _, limb, end = LOOKS[name]
    pen = Pen(KICK_WIDTH)
    hip, foot = (70, 130), (146, 112)
    if name == "chicken":
        pen.limb((50, 132), (48, 157), 5, limb)
        pen.limb(hip, foot, 7, limb)
        for start, toes in (((48, 157), ((-8, 4), (0, 4), (8, 4))), (foot, ((9, -13), (14, -1), (10, 11)))):
            for dx, dy in toes:
                pen.limb(start, (start[0] + dx, start[1] + dy), 4.5, end)
    else:
        pen.limb((50, 132), (47, 157), 13, limb)
        pen.oval(47, 158, 8.5, 5, end)
        pen.limb(hip, foot, 15, limb)
        pen.oval(foot[0] + 7, foot[1] - 3, 9, 15, end)
    arms(pen, name, (1.3, 0.9), 96)
    body(pen, name, 112)
    tail(pen, name, -0.8, 120)
    ears_behind(pen, name, 56)
    head(pen, name, 56)
    return pen.finish()


def frames(name):
    result = []
    for number in range(RUN_FRAMES):
        turn = math.sin(number / RUN_FRAMES * math.tau)
        lifts = (max(0, turn), max(0, -turn))
        result.append(draw_frame(name, lifts, (max(0, -turn), max(0, turn)), abs(turn) * 4, turn))
    result.append(draw_frame(name, (0.9, 0.7), (1.5, 1.5), 4, 0.3))
    result.append(draw_roll(name))
    result.append(draw_kick(name))
    return result
