"""Draws the controller for the how-to-play screen, plus the boot and impact star that explain kicking.

Button colors match src/prompts.lua, and src/scenes/controls.lua knows where the buttons are on the controller.
"""
import math

from PIL import Image, ImageDraw, ImageFont

SCALE, SMOOTH = 1.5, 4  # baked size for a docked screen, and oversampling while drawing
UNIT = SCALE * SMOOTH
OUTLINE, LINE = "#241a1e", 3
SHELL, SHELL_EDGE, DARK, LABEL = "#3d4653", "#566273", "#252b34", "#ffffff"
MOVE, JUMP, ROLL, KICK, OTHER = "#4299e6", "#3da65c", "#e08a2b", "#e04d52", "#7d8896"


class Pen:
    def __init__(self, width, height):
        self.size = (int(width * SCALE), int(height * SCALE))
        self.image = Image.new("RGBA", (int(width * UNIT), int(height * UNIT)))
        self.draw = ImageDraw.Draw(self.image)

    def disc(self, x, y, radius, color, line=LINE):
        for grow, fill in ((line, OUTLINE), (0, color)):
            r = radius + grow
            self.draw.ellipse([(x - r) * UNIT, (y - r) * UNIT, (x + r) * UNIT, (y + r) * UNIT], fill=fill)

    def box(self, x1, y1, x2, y2, radius, color, line=LINE):
        for grow, fill in ((line, OUTLINE), (0, color)):
            self.draw.rounded_rectangle([(x1 - grow) * UNIT, (y1 - grow) * UNIT, (x2 + grow) * UNIT, (y2 + grow) * UNIT],
                                        (radius + grow) * UNIT, fill=fill)

    def shape(self, points, color, line=LINE):
        points = [(x * UNIT, y * UNIT) for x, y in points]
        self.draw.polygon(points, fill=color)
        if line:
            self.draw.line(points + points[:2], fill=OUTLINE, width=int(line * UNIT), joint="curve")

    def text(self, x, y, text, font_path, size):
        font = ImageFont.truetype(font_path, int(size * UNIT))
        self.draw.text((x * UNIT, y * UNIT), text, font=font, fill=LABEL, anchor="mm", stroke_width=int(0.6 * UNIT), stroke_fill=LABEL)

    def finish(self):
        return self.image.convert("RGBa").resize(self.size, Image.LANCZOS).convert("RGBA")


def shell(pen, grow, color):
    """The body and both grips as one silhouette."""
    draw = pen.draw
    draw.rounded_rectangle([(52 - grow) * UNIT, (40 - grow) * UNIT, (428 + grow) * UNIT, (226 + grow) * UNIT], (62 + grow) * UNIT, fill=color)
    for flip in (False, True):
        for step in range(41):
            t = step / 40
            x, y, radius = 100 - 38 * t, 150 + 112 * t, 48 - 10 * t + grow
            x = 480 - x if flip else x
            draw.ellipse([(x - radius) * UNIT, (y - radius) * UNIT, (x + radius) * UNIT, (y + radius) * UNIT], fill=color)


def d_pad(pen, x, y):
    half, reach = 12, 35
    for grow, color in ((LINE, OUTLINE), (0, DARK)):
        for w, h in ((half, reach), (reach, half)):
            pen.draw.rounded_rectangle([(x - w - grow) * UNIT, (y - h - grow) * UNIT, (x + w + grow) * UNIT, (y + h + grow) * UNIT], 4 * UNIT, fill=color)
    for dx, dy, color in ((-1, 0, MOVE), (1, 0, MOVE), (0, -1, JUMP), (0, 1, ROLL)):
        middle = (x + dx * 23, y + dy * 23)
        pen.draw.rounded_rectangle([(middle[0] - 11) * UNIT, (middle[1] - 11) * UNIT, (middle[0] + 11) * UNIT, (middle[1] + 11) * UNIT], 3 * UNIT, fill=color)
        tip = [(middle[0] + dx * 6, middle[1] + dy * 6), (middle[0] - dx * 4 + dy * 7, middle[1] - dy * 4 + dx * 7),
               (middle[0] - dx * 4 - dy * 7, middle[1] - dy * 4 - dx * 7)]
        pen.shape(tip, LABEL, line=0)


def controller(font):
    pen = Pen(480, 306)
    for x, name in ((125, "L"), (355, "R")):
        pen.box(x - 56, 6, x + 56, 70, 20, KICK)
        pen.text(x, 23, name, font, 22)
    shell(pen, LINE, OUTLINE)
    shell(pen, 0, SHELL_EDGE)
    shell(pen, -5, SHELL)
    pen.disc(135, 105, 32, DARK)
    pen.disc(135, 105, 22, MOVE)
    for side in (-1, 1):
        pen.shape([(135 + side * 15, 105), (135 + side * 6, 97), (135 + side * 6, 113)], LABEL, line=0)
    d_pad(pen, 190, 180)
    pen.disc(290, 180, 32, DARK)
    pen.disc(290, 180, 22, OTHER)
    for x, name in ((205, "-"), (275, "+")):
        pen.disc(x, 78, 11, OTHER)
        pen.box(x - 5, 77, x + 5, 79, 0, LABEL, line=0)
        if name == "+":
            pen.box(x - 1, 73, x + 1, 83, 0, LABEL, line=0)
    for dx, dy, name, color in ((0, -34, "X", JUMP), (34, 0, "A", KICK), (0, 34, "B", JUMP), (-34, 0, "Y", KICK)):
        pen.disc(345 + dx, 105 + dy, 17, color)
        pen.text(345 + dx, 105 + dy, name, font, 20)
    return pen.finish()


def boot():
    """Marks a kick that is ready."""
    pen = Pen(44, 44)
    pen.shape([(8, 5), (24, 5), (25, 21), (38, 26), (41, 35), (8, 35)], "#d9793b", line=2.5)
    pen.box(7, 34, 41, 39, 1, "#5e3522", line=2)
    pen.box(7, 4, 25, 10, 2, "#f6d9a8", line=2)
    return pen.finish()


def star():
    """The flash where a kick lands."""
    pen = Pen(130, 110)
    for size, color, line in ((1, "#ff7a2f", LINE), (0.72, "#ffd93b", 0)):
        points = []
        for i in range(20):
            reach = size * (1 if i % 2 == 0 else 0.66) * (0.9 if i % 4 == 0 else 1)
            angle = i * math.tau / 20
            points.append((65 + 60 * reach * math.cos(angle), 55 + 50 * reach * math.sin(angle)))
        pen.shape(points, color, line)
    return pen.finish()
