"""Title logo for Soul Stakes: chunky pixel letters in gold, the O of SOUL is a soul chip.

Drawn at 1 px per pixel; the game scales it up with nearest filtering.
Writes assets/ui/logo.png and assets/ui/soul_chip.png.
"""
import os

from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "ui")

GLYPHS = {
    "S": [".#####.", "##...##", "##.....", "##.....", ".#####.", ".....##", ".....##", "##...##", ".#####."],
    "U": ["##...##"] * 8 + [".#####."],
    "L": ["##....."] * 8 + ["#######"],
    "T": ["#######"] + ["..###.."] * 8,
    "A": ["..###..", ".##.##.", "##...##", "##...##", "#######", "##...##", "##...##", "##...##", "##...##"],
    "K": ["##...##", "##..##.", "##.##..", "####...", "###....", "####...", "##.##..", "##..##.", "##...##"],
    "E": ["#######", "##.....", "##.....", "##.....", "######.", "##.....", "##.....", "##.....", "#######"],
    "R": ["######.", "##...##", "##...##", "##...##", "######.", "####...", "##.##..", "##..##.", "##...##"],
    " ": ["...."] * 9,
}
# The START button: candy red with a white rim, like an arcade start sign.
START_FILL = ["ff9aa8", "ff7f90", "ff6478", "f54e66", "e83c57", "d8304c", "c42642", "b01e3a", "9c1834"]
WHITE = (255, 248, 240, 255)
MAROON = (70, 8, 24, 255)
# Gold, light at the top and burnt at the bottom.
FILL = ["fff3b0", "ffe48a", "f8cf5a", "f2bf44", "e9a935", "e0982c", "d68626", "c97420", "b8641c"]
OUTLINE = (34, 16, 10, 255)
SHADOW = (110, 16, 30, 255)


def hexc(value):
    return tuple(int(value[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


def soul_chip():
    """A 9x9 poker chip with a purple soul flame in the middle, standing in for the letter O."""
    rows = [
        "..RRRRR..",
        ".RWRRRWR.",
        "RRRDDDRRR",
        "RWDDPDDWR",
        "RRDPCPDRR",
        "RWDDPDDWR",
        "RRRDDDRRR",
        ".RWRRRWR.",
        "..RRRRR..",
    ]
    colors = {"R": hexc("c8323a"), "W": hexc("f4ead8"), "D": hexc("2a1430"), "P": hexc("a060e8"), "C": hexc("f0dcff")}
    img = Image.new("RGBA", (9, 9), (0, 0, 0, 0))
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch in colors:
                img.putpixel((x, y), colors[ch])
    return img


def logo(text="SOUL STAKES"):
    pad = 2
    chip = soul_chip()
    widths = []
    for i, ch in enumerate(text):
        widths.append(9 if (ch == "O") else len(GLYPHS[ch][0]))
    width = sum(widths) + (len(text) - 1) + pad * 2
    height = 9 + pad * 2 + 2
    letters = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    x = pad
    for ch, w in zip(text, widths):
        if ch == "O":
            letters.paste(chip, (x, pad), chip)
        else:
            for y, row in enumerate(GLYPHS[ch]):
                for gx, cell in enumerate(row):
                    if cell == "#":
                        letters.putpixel((x + gx, pad + y), hexc(FILL[y]))
        x += w + 1
    # Outline, then a dark red drop shadow two pixels down.
    out = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    src = letters.load()
    for y in range(height):
        for x in range(width):
            if src[x, y][3] == 0:
                continue
            for dy in (0, 1, 2, 3):
                for dx in (-1, 0, 1):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < width and 0 <= ny < height:
                        out.putpixel((nx, ny), SHADOW if dy >= 2 else OUTLINE)
    for y in range(height):
        for x in range(width):
            if src[x, y][3]:
                for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < width and 0 <= ny < height and src[nx, ny][3] == 0:
                        out.putpixel((nx, ny), OUTLINE)
    out.alpha_composite(letters)
    return out


def start_word(pressed=False):
    """START in chunky letters: red fill, white rim, maroon outline and a thick drop shadow."""
    text = "START"
    pad = 3
    widths = [len(GLYPHS[ch][0]) for ch in text]
    width = sum(widths) + (len(text) - 1) * 2 + pad * 2
    depth = 1 if pressed else 3
    height = 9 + pad * 2 + 3
    top = pad + (2 if pressed else 0)
    letters = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    x = pad
    for ch, w in zip(text, widths):
        for y, row in enumerate(GLYPHS[ch]):
            for gx, cell in enumerate(row):
                if cell == "#":
                    color = hexc(START_FILL[y])
                    if pressed:
                        color = tuple(int(c * 0.85) for c in color[:3]) + (255,)
                    letters.putpixel((x + gx, top + y), color)
        x += w + 2
    src = letters.load()
    out = Image.new("RGBA", (width, height), (0, 0, 0, 0))

    def ring(points, color, reach):
        for (px, py) in points:
            for dy in range(-reach, reach + 1):
                for dx in range(-reach, reach + 1):
                    nx, ny = px + dx, py + dy
                    if 0 <= nx < width and 0 <= ny < height:
                        out.putpixel((nx, ny), color)

    filled = [(x, y) for y in range(height) for x in range(width) if src[x, y][3]]
    # Shadow first (pushed down), then maroon outline, then the white rim hugging the letters.
    for d in range(1, depth + 1):
        ring([(x, y + d) for x, y in filled], MAROON, 2)
    ring(filled, MAROON, 2)
    ring(filled, WHITE, 1)
    out.alpha_composite(letters)
    # A glint on the top-left of each letter.
    for (x, y) in filled:
        if y == top and (x - 1, y) not in filled:
            out.putpixel((x, y), WHITE)
    return out


def main():
    os.makedirs(OUT, exist_ok=True)
    logo().save(os.path.join(OUT, "logo.png"))
    soul_chip().save(os.path.join(OUT, "soul_chip.png"))
    start_word().save(os.path.join(OUT, "start.png"))
    start_word(True).save(os.path.join(OUT, "start_pressed.png"))
    print("title art written to", os.path.abspath(OUT))


if __name__ == "__main__":
    main()
