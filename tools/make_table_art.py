"""Draw the gambling table's pixel art into assets/table/*.png.

Everything is drawn from code (no third-party art). Sizes are in art pixels; UI pieces are
saved already scaled up (nearest neighbour) so they stay chunky next to full-resolution text.
Re-run after changing a drawing:  python3 tools/make_table_art.py
"""
from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parent.parent / "assets" / "table"
CARD_DIR = OUT / "cards"


def hexc(value, alpha=255):
    value = value.lstrip("#")
    return (int(value[0:2], 16), int(value[2:4], 16), int(value[4:6], 16), alpha)


def shade(color, amount):
    r, g, b, a = color
    f = 1.0 + amount
    return (max(0, min(255, int(r * f))), max(0, min(255, int(g * f))), max(0, min(255, int(b * f))), a)


def up(img, factor):
    return img.resize((img.width * factor, img.height * factor), Image.NEAREST)


def save(img, name, folder=OUT):
    folder.mkdir(parents=True, exist_ok=True)
    img.save(folder / f"{name}.png")


def outline(img, color):
    """Adds a 1-pixel outline around every opaque shape."""
    src = img.copy()
    px = src.load()
    out = img.load()
    for y in range(img.height):
        for x in range(img.width):
            if px[x, y][3] != 0:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < img.width and 0 <= ny < img.height and px[nx, ny][3] != 0 and px[nx, ny] != color:
                    out[x, y] = color
                    break
    return img


OUTLINE = hexc("1b1420")
GOLD = hexc("d6a447")
GOLD_DARK = hexc("9c7130")
CREAM = hexc("f2ead8")
INK = hexc("231a24")
RED = hexc("c23b3b")
PANEL = hexc("1e1720")
PANEL_LIGHT = hexc("2a2130")

# ------------------------------------------------------------------ UI skin (9-slice, saved x3)


def frame(fill, border, highlight, size=12):
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([1, 0, size - 2, size - 1], fill=OUTLINE)
    d.rectangle([0, 1, size - 1, size - 2], fill=OUTLINE)
    d.rectangle([1, 1, size - 2, size - 2], fill=border)
    d.rectangle([2, 2, size - 3, size - 3], fill=fill)
    d.line([2, 2, size - 3, 2], fill=highlight)
    return img


def ui_skin():
    save(up(frame(PANEL, GOLD_DARK, PANEL_LIGHT), 3), "panel")
    save(up(frame(hexc("120e14", 235), hexc("5a4a3a"), hexc("1e1720")), 3), "panel_dark")
    save(up(frame(hexc("f2ead8"), hexc("8a7a62"), hexc("ffffff")), 3), "bubble")
    variants = {
        "brass": (hexc("d6a447"), hexc("8c6424"), hexc("f3cf7a")),
        "green": (hexc("2f6b4a"), hexc("1d4430"), hexc("4a9a6c")),
        "red": (hexc("c2453b"), hexc("7a231e"), hexc("e8796b")),
        "dark": (hexc("3a2f3c"), hexc("221a24"), hexc("564859")),
    }
    for name, (fill, border, light) in variants.items():
        save(up(frame(fill, border, light), 3), f"btn_{name}")
        pressed = frame(shade(fill, -0.15), border, shade(fill, -0.15))
        save(up(pressed, 3), f"btn_{name}_pressed")
        disabled = frame(shade(fill, -0.55), shade(border, -0.4), shade(fill, -0.5))
        save(up(disabled, 3), f"btn_{name}_disabled")


# ------------------------------------------------------------------ cards

GLYPHS = {  # 3x5 pixel font
    "2": ["###", "..#", "###", "#..", "###"],
    "3": ["###", "..#", ".##", "..#", "###"],
    "4": ["#.#", "#.#", "###", "..#", "..#"],
    "5": ["###", "#..", "###", "..#", "###"],
    "6": ["###", "#..", "###", "#.#", "###"],
    "7": ["###", "..#", ".#.", ".#.", ".#."],
    "8": ["###", "#.#", "###", "#.#", "###"],
    "9": ["###", "#.#", "###", "..#", "###"],
    "1": [".#", "##", ".#", ".#", ".#"],
    "0": ["###", "#.#", "#.#", "#.#", "###"],
    "J": ["..#", "..#", "..#", "#.#", "###"],
    "Q": ["###", "#.#", "#.#", "##.", ".##"],
    "K": ["#.#", "##.", "#..", "##.", "#.#"],
    "A": [".#.", "#.#", "###", "#.#", "#.#"],
}
SUIT_SMALL = {
    0: [".#.", "###", "###", ".#."],  # spade-ish small
    1: ["#.#", "###", "###", ".#."],
    2: [".#.", "###", "###", ".#."],
    3: [".#.", "###", ".#.", "###"],
}
SUIT_BIG = {
    0: ["....#....", "...###...", "..#####..", ".#######.", "#########", "#########", ".##.#.##.", "....#....", "...###..."],
    1: [".##...##.", "####.####", "#########", "#########", ".#######.", "..#####..", "...###...", "....#....", "........."],
    2: ["....#....", "...###...", "..#####..", ".#######.", "#########", ".#######.", "..#####..", "...###...", "....#...."],
    3: ["...###...", "..#####..", "...###...", ".#.###.#.", "#########", "#########", ".#..#..#.", "....#....", "...###..."],
}
RANK_TEXT = {11: "J", 12: "Q", 13: "K", 14: "A"}
CARD_W, CARD_H = 22, 30


def stamp(img, rows, x0, y0, color):
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch == "#":
                img.putpixel((x0 + x, y0 + y), color)


def card_base(fill):
    img = Image.new("RGBA", (CARD_W, CARD_H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([1, 0, CARD_W - 2, CARD_H - 1], fill=OUTLINE)
    d.rectangle([0, 1, CARD_W - 1, CARD_H - 2], fill=OUTLINE)
    d.rectangle([1, 1, CARD_W - 2, CARD_H - 2], fill=fill)
    return img


def card_face(card):
    rank = card % 13 + 2
    suit = card // 13
    color = RED if suit in (1, 2) else INK
    img = card_base(CREAM)
    d = ImageDraw.Draw(img)
    d.line([1, CARD_H - 2, CARD_W - 2, CARD_H - 2], fill=hexc("d6cbb2"))
    text = RANK_TEXT.get(rank, str(rank))
    x = 2
    for ch in text:
        stamp(img, GLYPHS[ch], x, 2, color)
        x += len(GLYPHS[ch][0]) + 1
    stamp(img, SUIT_SMALL[suit], 2, 8, color)
    stamp(img, SUIT_BIG[suit], 7, 13, color)
    return img


def card_back():
    img = card_base(hexc("7a1f26"))
    for y in range(2, CARD_H - 2):
        for x in range(2, CARD_W - 2):
            if (x + y) % 4 == 0 or (x - y) % 4 == 0:
                img.putpixel((x, y), hexc("5a151b"))
    d = ImageDraw.Draw(img)
    d.rectangle([2, 2, CARD_W - 3, CARD_H - 3], outline=GOLD_DARK)
    stamp(img, ["..#..", ".###.", "#####", ".###.", "..#.."], 8, 12, GOLD)
    return img


def card_slot():
    img = Image.new("RGBA", (CARD_W, CARD_H), (0, 0, 0, 0))
    for x in range(1, CARD_W - 1, 2):
        img.putpixel((x, 0), hexc("f2ead8", 90))
        img.putpixel((x, CARD_H - 1), hexc("f2ead8", 90))
    for y in range(1, CARD_H - 1, 2):
        img.putpixel((0, y), hexc("f2ead8", 90))
        img.putpixel((CARD_W - 1, y), hexc("f2ead8", 90))
    return img


def cards():
    for card in range(52):
        save(up(card_face(card), 4), f"card_{card:02d}", CARD_DIR)
    save(up(card_back(), 4), "card_back", CARD_DIR)
    save(up(card_slot(), 4), "card_slot", CARD_DIR)


# ------------------------------------------------------------------ portraits

EXPRESSIONS = ["idle", "blink", "look", "smug", "angry", "worried", "tap"]


def eyes(d, cx, cy, expr, white, pupil, brow, mono=False):
    for i, ex in enumerate((cx - 7, cx + 7)):
        if expr == "blink":
            d.line([ex - 3, cy, ex + 3, cy], fill=pupil)
            continue
        d.ellipse([ex - 3, cy - 3, ex + 3, cy + 3], fill=white)
        px = ex + (2 if expr == "look" else 0)
        py = cy + (1 if expr == "worried" else 0)
        d.rectangle([px - 1, py - 1, px, py + 1], fill=pupil)
        if expr == "smug":
            d.rectangle([ex - 3, cy - 3, ex + 3, cy - 1], fill=brow)
        if expr == "angry":
            if i == 0:
                d.line([ex - 4, cy - 6, ex + 3, cy - 3], fill=brow, width=2)
            else:
                d.line([ex - 3, cy - 3, ex + 4, cy - 6], fill=brow, width=2)
        if expr == "worried":
            if i == 0:
                d.line([ex - 3, cy - 4, ex + 3, cy - 6], fill=brow, width=1)
            else:
                d.line([ex - 3, cy - 6, ex + 3, cy - 4], fill=brow, width=1)
    if mono and expr != "blink":
        d.ellipse([cx + 7 - 5, cy - 5, cx + 7 + 5, cy + 5], outline=GOLD)
        d.line([cx + 12, cy + 2, cx + 14, cy + 12], fill=GOLD)


def mouth(d, cx, cy, expr, dark, tooth):
    if expr in ("smug",):
        d.line([cx - 6, cy, cx + 6, cy - 2], fill=dark, width=2)
        d.rectangle([cx + 1, cy - 1, cx + 3, cy], fill=tooth)
    elif expr == "angry":
        d.rectangle([cx - 5, cy - 2, cx + 5, cy + 2], fill=dark)
        for x in range(cx - 4, cx + 5, 2):
            d.point((x, cy - 1), fill=tooth)
    elif expr == "worried":
        for i, x in enumerate(range(cx - 5, cx + 6)):
            d.point((x, cy + (i % 2)), fill=dark)
    else:
        d.line([cx - 5, cy, cx + 5, cy], fill=dark, width=1)
        d.point((cx + 3, cy + 1), fill=tooth)


def hands(d, skin, expr, y=58):
    lift = 5 if expr == "tap" else 0
    d.ellipse([8, y - 4, 20, y + 4], fill=skin)
    d.ellipse([44, y - 4 - lift, 56, y + 4 - lift], fill=skin)
    d.line([47, y - 2 - lift, 47, y + 1 - lift], fill=shade(skin, -0.35))
    d.line([50, y - 2 - lift, 50, y + 1 - lift], fill=shade(skin, -0.35))


def goblin(expr):
    img = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    skin, skin_dark, skin_light = hexc("6fae4c"), hexc("4f8a3a"), hexc("8fcb66")
    vest, vest_dark = hexc("5b3a7a"), hexc("432a5c")
    if expr == "angry":
        skin, skin_dark = hexc("9aa24a"), hexc("7a7a36")
    # shoulders and vest
    d.ellipse([10, 40, 54, 76], fill=vest)
    d.polygon([(26, 40), (38, 40), (32, 56)], fill=hexc("efe6cf"))
    d.line([32, 44, 32, 62], fill=vest_dark)
    d.point((34, 50), fill=GOLD)
    d.point((34, 56), fill=GOLD)
    # ears
    d.polygon([(19, 20), (2, 8), (6, 14), (18, 30)], fill=skin)
    d.polygon([(45, 20), (62, 8), (58, 14), (46, 30)], fill=skin)
    d.polygon([(17, 22), (7, 14), (17, 27)], fill=skin_dark)
    d.polygon([(47, 22), (57, 14), (47, 27)], fill=skin_dark)
    # head
    d.ellipse([16, 9, 48, 41], fill=skin)
    d.ellipse([18, 10, 44, 24], fill=skin_light)
    d.ellipse([16, 26, 48, 41], fill=skin_dark)
    d.ellipse([18, 24, 46, 39], fill=skin)
    eyes(d, 32, 24, expr, hexc("f2d45c"), OUTLINE, skin_dark, mono=True)
    d.rectangle([31, 28, 33, 30], fill=skin_dark)
    mouth(d, 32, 34, expr, hexc("3a1f1f"), hexc("efe6cf"))
    hands(d, skin, expr)
    if expr == "worried":
        d.ellipse([46, 14, 49, 19], fill=hexc("8fd0ff"))
    return outline(img, OUTLINE)


def rat(expr):
    img = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    fur, fur_dark, fur_light = hexc("9a929c"), hexc("7d757f"), hexc("b8b0ba")
    pink = hexc("d98a9a")
    if expr == "angry":
        fur, fur_dark = hexc("b08a8c"), hexc("8a6a6c")
    # body and bandana
    d.ellipse([12, 42, 52, 78], fill=fur_dark)
    d.polygon([(18, 44), (46, 44), (40, 52), (32, 56), (24, 52)], fill=RED)
    d.polygon([(30, 52), (34, 52), (38, 62), (26, 62)], fill=hexc("86201f"))
    # ears
    d.ellipse([6, 4, 24, 22], fill=fur)
    d.ellipse([10, 8, 21, 19], fill=pink)
    d.ellipse([40, 4, 58, 22], fill=fur)
    d.ellipse([43, 8, 54, 19], fill=pink)
    # head and snout
    d.ellipse([15, 11, 49, 43], fill=fur)
    d.ellipse([18, 12, 44, 26], fill=fur_light)
    d.ellipse([24, 30, 40, 46], fill=fur_light)
    d.ellipse([29, 38, 35, 43], fill=pink)
    eyes(d, 32, 26, expr, hexc("f4eef0"), hexc("c23030"), fur_dark)
    mouth(d, 32, 45, expr, hexc("2a2028"), GOLD)  # gold tooth
    for side in (-1, 1):  # whiskers
        for k in range(2):
            d.line([32 + side * 7, 40 + k * 2, 32 + side * 16, 38 + k * 3], fill=hexc("e8e2ea"))
    hands(d, fur_light, expr)
    if expr == "worried":
        d.ellipse([47, 16, 50, 21], fill=hexc("8fd0ff"))
    return outline(img, OUTLINE)


def skeleton(expr):
    """Floor 2: skeleton gambler in a top hat. Tell frame ("tap"): rattling jaw."""
    img = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    bone, bone_dark = hexc("ebe3cc"), hexc("bdb39a")
    if expr == "angry":
        bone, bone_dark = hexc("f0c8b8"), hexc("c99a8a")
    # jacket and shirt
    d.ellipse([10, 42, 54, 78], fill=hexc("2e2724"))
    d.polygon([(26, 42), (38, 42), (32, 58)], fill=hexc("f2efe6"))
    d.polygon([(28, 44), (36, 44), (32, 48)], fill=RED)
    # skull
    d.ellipse([16, 14, 48, 44], fill=bone)
    d.ellipse([18, 30, 46, 46], fill=bone_dark)
    jaw_drop = 4 if expr == "tap" else 0
    d.rounded_rectangle([22, 34 + jaw_drop, 42, 44 + jaw_drop], radius=3, fill=bone)
    for x in range(24, 41, 3):
        d.line([x, 34 + jaw_drop, x, 37 + jaw_drop], fill=OUTLINE)
    if jaw_drop:
        d.rectangle([24, 34, 40, 37], fill=OUTLINE)
        for x0 in (12, 50):  # rattle lines
            d.line([x0, 36, x0 + 2, 40], fill=bone)
    d.polygon([(30, 30), (34, 30), (32, 33)], fill=OUTLINE)
    # eye sockets with green glow
    for i, ex in enumerate((25, 39)):
        d.ellipse([ex - 5, 21, ex + 5, 30], fill=OUTLINE)
        if expr == "blink":
            continue
        gx = ex + (2 if expr == "look" else 0)
        gy = 25 + (1 if expr == "worried" else 0)
        d.rectangle([gx - 1, gy - 1, gx + 1, gy + 1], fill=hexc("6fd39a"))
        if expr == "smug":
            d.rectangle([ex - 5, 21, ex + 5, 24], fill=bone)
        if expr == "angry":
            d.line([ex - 5, 20 if i == 0 else 23, ex + 5, 23 if i == 0 else 20], fill=bone_dark, width=2)
    if expr == "smug":  # cigar
        d.line([40, 40, 50, 38], fill=hexc("8c5a32"), width=2)
        d.point((51, 37), fill=hexc("f7b13c"))
    if expr == "worried":
        d.ellipse([47, 18, 50, 23], fill=hexc("8fd0ff"))
    # top hat
    d.rectangle([20, 2, 44, 16], fill=hexc("1b1714"))
    d.rectangle([20, 11, 44, 14], fill=RED)
    d.rectangle([12, 15, 52, 18], fill=hexc("1b1714"))
    hands(d, bone, "idle")
    if expr == "tap":
        d.ellipse([44, 49, 56, 57], fill=bone)
    return outline(img, OUTLINE)


def bat(expr):
    """Floor 2: bat swindler. Tell frame ("tap"): wings flapping up."""
    img = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    fur, fur_dark, wing, wing_dark = hexc("6a4a8a"), hexc("4f3668"), hexc("3d2a52"), hexc("2a1c3a")
    if expr == "angry":
        fur, fur_dark = hexc("8a4a6a"), hexc("6a3650")
    lift = -10 if expr == "tap" else 0
    for side in (-1, 1):  # wings behind the body
        cx = 32 + side * 18
        pts = [(32 + side * 8, 40), (cx + side * 14, 14 + lift), (cx + side * 12, 34 + lift),
               (cx + side * 6, 30 + lift), (cx + side * 2, 44 + lift // 2), (32 + side * 10, 50)]
        d.polygon(pts, fill=wing)
        d.line([32 + side * 8, 40, cx + side * 14, 14 + lift], fill=wing_dark, width=1)
    d.ellipse([14, 40, 50, 76], fill=fur_dark)
    # ears
    d.polygon([(19, 22), (14, 2), (28, 16)], fill=fur)
    d.polygon([(45, 22), (50, 2), (36, 16)], fill=fur)
    d.polygon([(20, 18), (17, 7), (25, 15)], fill=hexc("d98a9a"))
    d.polygon([(44, 18), (47, 7), (39, 15)], fill=hexc("d98a9a"))
    d.ellipse([17, 13, 47, 43], fill=fur)
    d.ellipse([22, 28, 42, 42], fill=hexc("8a6aa8"))
    eyes(d, 32, 25, expr, hexc("f2d45c"), OUTLINE, fur_dark)
    d.polygon([(30, 31), (34, 31), (32, 33)], fill=hexc("2a2028"))
    mouth(d, 32, 37, expr, hexc("2a2028"), hexc("f2efe6"))
    d.polygon([(27, 37), (29, 37), (28, 40)], fill=hexc("f2efe6"))  # fangs
    d.polygon([(35, 37), (37, 37), (36, 40)], fill=hexc("f2efe6"))
    if expr == "tap":
        for x0 in (4, 56):
            d.line([x0, 8, x0 + 2, 14], fill=hexc("b8a0d0"))
    hands(d, fur, "idle")
    if expr == "worried":
        d.ellipse([46, 16, 49, 21], fill=hexc("8fd0ff"))
    return outline(img, OUTLINE)


def dealer(pose):
    img = Image.new("RGBA", (44, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    bone, bone_dark = hexc("ebe3cc"), hexc("bdb39a")
    # body: black vest over white shirt
    d.ellipse([6, 34, 38, 74], fill=hexc("1b1714"))
    d.polygon([(17, 34), (27, 34), (24, 56), (20, 56)], fill=hexc("f2efe6"))
    d.polygon([(16, 35), (22, 38), (16, 41)], fill=RED)
    d.polygon([(28, 35), (22, 38), (28, 41)], fill=RED)
    # skull
    d.ellipse([10, 10, 34, 34], fill=bone)
    d.ellipse([12, 24, 32, 36], fill=bone_dark)
    d.ellipse([14, 23, 30, 34], fill=bone)
    d.ellipse([14, 18, 20, 25], fill=OUTLINE)
    d.ellipse([24, 18, 30, 25], fill=OUTLINE)
    d.point((17, 20), fill=hexc("6fd39a"))
    d.point((27, 20), fill=hexc("6fd39a"))
    d.polygon([(21, 26), (23, 26), (22, 28)], fill=OUTLINE)
    for x in range(16, 29, 3):
        d.line([x, 30, x, 32], fill=OUTLINE)
    # green visor
    d.ellipse([7, 10, 37, 18], fill=hexc("2f9a5a"))
    d.rectangle([10, 8, 34, 13], fill=hexc("216b40"))
    d.line([10, 13, 34, 13], fill=hexc("4fc07a"))
    # bony hands
    if pose == "deal":
        d.line([34, 48, 42, 44], fill=bone, width=3)
        d.ellipse([38, 40, 44, 46], fill=bone)
        d.rectangle([39, 34, 43, 40], fill=CREAM)
    else:
        d.ellipse([30, 54, 38, 60], fill=bone)
    d.ellipse([6, 54, 14, 60], fill=bone)
    return outline(img, OUTLINE)


def portraits():
    for expr in EXPRESSIONS:
        save(goblin(expr), f"goblin_{expr}")
        save(rat(expr), f"rat_{expr}")
        save(skeleton(expr), f"skeleton_{expr}")
        save(bat(expr), f"bat_{expr}")
    save(dealer("idle"), "dealer_idle")
    save(dealer("deal"), "dealer_deal")


# ------------------------------------------------------------------ 3D surface textures


def noise_tile(base, spots, size=32, seed=1):
    import random
    rnd = random.Random(seed)
    img = Image.new("RGBA", (size, size), base)
    for _ in range(size * size // 6):
        x, y = rnd.randrange(size), rnd.randrange(size)
        img.putpixel((x, y), rnd.choice(spots))
    return img


def surfaces():
    felt = noise_tile(hexc("1f5a3c"), [hexc("1b5034"), hexc("236444"), hexc("1d5538")], seed=2)
    save(felt, "felt")
    wood = Image.new("RGBA", (32, 32), hexc("6b4a2f"))
    for y in range(32):
        for x in range(32):
            if (y * 3 + (x // 8)) % 7 == 0:
                wood.putpixel((x, y), hexc("5a3d26"))
            elif (y + x // 5) % 11 == 0:
                wood.putpixel((x, y), hexc("7d5838"))
    save(wood, "wood")
    bg = Image.open(Path(__file__).resolve().parent.parent / "assets" / "sprites" / "floor1_bg.png")
    save(bg.crop((0, 0, 64, 32)), "wall")
    save(bg.crop((48, 64, 112, 128)), "stone")
    rug = bg.crop((60, 70, 132, 114))
    save(rug, "rug")
    cold = Image.open(Path(__file__).resolve().parent.parent / "assets" / "sprites" / "floor2_bg.png")
    save(cold.crop((0, 0, 64, 32)), "wall_cold")
    save(cold.crop((48, 64, 112, 128)), "stone_cold")
    save(cold.crop((60, 70, 132, 114)), "rug_cold")


def main():
    ui_skin()
    cards()
    portraits()
    surfaces()
    print("table art written to", OUT)


if __name__ == "__main__":
    main()
