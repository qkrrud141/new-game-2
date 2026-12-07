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
        "dark": (hexc("4a3c52"), hexc("2a2030")),
        "green": (hexc("3f8a5c"), hexc("22553a")),
        "brass": (hexc("e8bb55"), hexc("b07a2a")),
        "red": (hexc("d8443a"), hexc("8a1e22")),
        "soul": (hexc("8a5ad0"), hexc("4a2a80")),
    }
    for name, (top, bottom) in variants.items():
        save(up(plaque(top, bottom), 2), f"btn_{name}")
        save(up(plaque(top, bottom, "pressed"), 2), f"btn_{name}_pressed")
        save(up(plaque(top, bottom, "disabled"), 2), f"btn_{name}_disabled")
    action_icons()


# Buttons are "demon castle plaques": an iron frame with gold rivets and trim, an enamel
# face, and two bone horns rising from the top corners. Saved at 2x: 9-slice margins are 12 px.
IRON, IRON_LIGHT, IRON_DARK = hexc("3a3140"), hexc("5c5066"), hexc("241d28")
GOLD, GOLD_LIGHT = hexc("d6a447"), hexc("f6d98a")
IVORY, IVORY_DARK = hexc("ece0c4"), hexc("a8987a")

def plaque(top, bottom, state="normal", W=20, H=20):
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    sink = 1 if state == "pressed" else 0
    y0, y1 = 4 + sink, H - 1
    dim = state == "disabled"
    if dim:
        top, bottom = shade(top, -0.55), shade(bottom, -0.55)
    iron, iron_light = (shade(IRON, -0.3), shade(IRON_LIGHT, -0.4)) if dim else (IRON, IRON_LIGHT)
    gold, gold_light = (shade(GOLD, -0.5), shade(GOLD_LIGHT, -0.5)) if dim else (GOLD, GOLD_LIGHT)
    ivory, ivory_dark = (shade(IVORY, -0.5), shade(IVORY_DARK, -0.5)) if dim else (IVORY, IVORY_DARK)
    # body: outline with clipped corners, iron frame, gold trim, enamel face
    d.rectangle([1, y0, W - 2, y1], fill=OUTLINE)
    d.rectangle([0, y0 + 1, W - 1, y1 - 1], fill=OUTLINE)
    d.rectangle([1, y0 + 1, W - 2, y1 - 1], fill=iron)
    d.line([2, y0 + 1, W - 3, y0 + 1], fill=iron_light)
    d.line([2, y1 - 1, W - 3, y1 - 1], fill=IRON_DARK)
    d.rectangle([3, y0 + 3, W - 4, y1 - 3], fill=gold)
    d.line([3, y0 + 3, W - 4, y0 + 3], fill=gold_light)
    face_top, face_bottom = y0 + 4, y1 - 4
    for y in range(face_top, face_bottom + 1):
        t = (y - face_top) / max(1, face_bottom - face_top)
        c = tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3)) + (255,)
        d.line([4, y, W - 5, y], fill=c)
    d.line([4, face_top, W - 5, face_top], fill=shade(top, 0.25))
    # horns rising from the top corners, rooted in the frame
    for side in (0, 1):
        def X(x):
            return x if side == 0 else W - 1 - x
        horn = [(2, y0 + 1, ivory_dark), (3, y0 + 1, ivory_dark), (2, y0, ivory), (3, y0, ivory_dark), (4, y0, ivory_dark),
                (2, y0 - 1, ivory), (3, y0 - 1, ivory_dark), (1, y0 - 2, ivory), (2, y0 - 2, ivory),
                (1, y0 - 3, ivory), (0, y0 - 4, ivory), (1, y0 - 4, ivory_dark)]
        for (x, y, c) in horn:
            img.putpixel((X(x), y), c)
        for (x, y, c) in horn:
            for dx, dy in ((-1, 0), (1, 0), (0, -1), (-1, -1)):
                nx, ny = X(x) + (dx if side == 0 else -dx), y + dy
                if 0 <= nx < W and 0 <= ny < H and img.getpixel((nx, ny))[3] == 0:
                    img.putpixel((nx, ny), OUTLINE)
    # rivets
    for (x, y) in [(2, y0 + 2), (W - 3, y0 + 2), (2, y1 - 2), (W - 3, y1 - 2)]:
        img.putpixel((x, y), gold_light)
    return img



def action_icons():
    """12x12 icons for the betting buttons: fold, call/check, raise, all-in."""
    def canvas():
        img = Image.new("RGBA", (12, 12), (0, 0, 0, 0))
        return img, ImageDraw.Draw(img)

    # fold: two face-down cards tossed aside
    img, d = canvas()
    d.rectangle([1, 3, 6, 10], fill=hexc("8a2a2e"))
    d.rectangle([2, 4, 5, 9], fill=hexc("b8484a"))
    d.polygon([(5, 2), (10, 1), (11, 8), (6, 9)], fill=hexc("8a2a2e"))
    d.polygon([(6, 3), (9, 2), (10, 7), (7, 8)], fill=hexc("b8484a"))
    save(up(outline(img, OUTLINE), 3), "icon_fold")
    # call: one soul chip
    img, d = canvas()
    d.ellipse([1, 1, 10, 10], fill=hexc("c8323a"))
    for (x, y) in [(5, 1), (1, 5), (10, 5), (5, 10)]:
        d.point((x, y), fill=hexc("f4ead8"))
    d.ellipse([3, 3, 8, 8], fill=hexc("2a1430"))
    d.point((5, 5), fill=hexc("c090ff"))
    d.point((6, 5), fill=hexc("a060e8"))
    save(up(outline(img, OUTLINE), 3), "icon_call")
    # raise: a chip stack with an up arrow
    img, d = canvas()
    for k, y in enumerate((9, 7, 5)):
        d.rectangle([0, y, 6, y + 1], fill=hexc("d6a447") if k % 2 == 0 else hexc("f6d98a"))
    d.polygon([(9, 0), (12, 4), (10, 4), (10, 10), (8, 10), (8, 4), (6, 4)], fill=hexc("f2ead8"))
    save(up(outline(img, OUTLINE), 3), "icon_raise")
    # all-in: a skull wreathed in soul fire
    img, d = canvas()
    d.polygon([(1, 6), (2, 1), (4, 4), (6, 0), (8, 4), (10, 1), (11, 6)], fill=hexc("a060e8"))
    d.ellipse([2, 3, 9, 9], fill=hexc("ece0c4"))
    d.rectangle([3, 8, 8, 11], fill=hexc("ece0c4"))
    d.rectangle([3, 5, 4, 6], fill=OUTLINE)
    d.rectangle([7, 5, 8, 6], fill=OUTLINE)
    d.point((5, 8), fill=OUTLINE)
    d.point((6, 8), fill=OUTLINE)
    for x in (4, 6, 8):
        d.point((x, 11), fill=hexc("a8987a"))
    save(up(outline(img, OUTLINE), 3), "icon_allin")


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


# ------------------------------------------------------------------ 3D table props


def felt_top():
    """The felt seen from above: oval cloth, shadow under the rail, gold betting line, pot ring."""
    import math
    import random
    w, h = 192, 130
    rnd = random.Random(7)
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    base = [hexc("1f5a3c"), hexc("1b5034"), hexc("236444"), hexc("1d5538")]
    cx, cy = (w - 1) / 2, (h - 1) / 2
    for y in range(h):
        for x in range(w):
            d = math.hypot((x - cx) / (w / 2), (y - cy) / (h / 2))
            if d > 1.0:
                continue
            c = base[0] if rnd.random() > 0.18 else rnd.choice(base[1:])
            if d > 0.93:
                c = shade(c, -0.45)
            elif d > 0.88:
                c = shade(c, -0.22)
            else:
                c = shade(c, 0.06 * (1 - d))
            px[x, y] = c
    d = ImageDraw.Draw(img)
    gold = hexc("c9a24a")
    gold_dim = hexc("8d7136")
    # betting line: a thin gold oval with a darker inner twin
    for k, col in ((0.80, gold), (0.765, gold_dim)):
        rx, ry = w / 2 * k, h / 2 * k
        d.ellipse((cx - rx, cy - ry, cx + rx, cy + ry), outline=col, width=2)
    # pot ring with two little horns
    pcx, pcy = 96, 91
    for r, col in ((17, gold), (13, gold_dim)):
        d.ellipse((pcx - r, pcy - r * 0.7, pcx + r, pcy + r * 0.7), outline=col, width=2)
    for side in (-1, 1):
        hx = pcx + side * 12
        d.line((hx, pcy - 10, hx + side * 4, pcy - 15), fill=gold, width=2)
    # suit pips on the line, left and right
    pips = {
        "spade": ["..#..", ".###.", "#####", "..#..", ".###."],
        "heart": [".#.#.", "#####", "#####", ".###.", "..#.."],
        "diamond": ["..#..", ".###.", "#####", ".###.", "..#.."],
        "club": [".###.", ".###.", "#####", "#####", "..#.."],
    }
    def pip(name, x0, y0, col):
        for yy, row in enumerate(pips[name]):
            for xx, ch in enumerate(row):
                if ch == "#":
                    px[x0 + xx, y0 + yy] = col
    pip("spade", 24, 56, gold)
    pip("heart", 24, 68, hexc("b8483a"))
    pip("diamond", 163, 56, hexc("b8483a"))
    pip("club", 163, 68, gold)
    save(img, "felt_top")


def flame(d, x, y, frame, cold=False, tall=5):
    outer = hexc("4a8cff") if cold else hexc("e8642a")
    mid = hexc("8fd0ff") if cold else hexc("ffb43a")
    core = hexc("eefaff") if cold else hexc("fff4c4")
    sway = (0, 1, -1)[frame % 3]
    t = tall + (1 if frame == 1 else 0)
    d.rectangle((x - 1, y - t + 2, x + 1, y), fill=outer)
    d.rectangle((x + sway - 1 if sway < 0 else x, y - t, x + sway if sway > 0 else x, y - t + 2), fill=outer)
    d.rectangle((x, y - t + 2, x, y - 1), fill=mid)
    d.point((x, y - 1), fill=core)


def candles():
    wax, wax_dark, wax_light = hexc("e9dcc0"), hexc("b9a888"), hexc("fff6e2")
    for frame in range(3):
        img = Image.new("RGBA", (24, 30), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        # brass dish
        d.ellipse((1, 24, 22, 29), fill=GOLD_DARK)
        d.ellipse((2, 24, 21, 27), fill=GOLD)
        d.line((5, 25, 17, 25), fill=hexc("f2d58a"))
        for x0, height, wick in ((4, 10, 0), (9, 16, 1), (16, 7, 2)):
            top = 25 - height
            d.rectangle((x0, top, x0 + 3, 25), fill=wax)
            d.line((x0 + 3, top + 1, x0 + 3, 25), fill=wax_dark)
            d.line((x0, top, x0, top + height // 2), fill=wax_light)
            d.point((x0 + 1, top + 2), fill=wax_light)
            d.line((x0 + 2, top, x0 + 2, top + 3 + wick), fill=wax_light)  # drip
            d.point((x0 + 1, top - 1), fill=INK)
            flame(d, x0 + 1, top - 2, frame + wick)
        save(outline(img, OUTLINE), f"candle_{frame}")


def torches():
    for cold in (False, True):
        for frame in range(3):
            img = Image.new("RGBA", (12, 26), (0, 0, 0, 0))
            d = ImageDraw.Draw(img)
            d.rectangle((4, 12, 7, 25), fill=hexc("5a3d26"))
            d.line((5, 12, 5, 25), fill=hexc("7d5838"))
            d.rectangle((2, 10, 9, 13), fill=hexc("3a3440"))
            d.rectangle((2, 20, 9, 21), fill=hexc("3a3440"))
            d.line((3, 10, 8, 10), fill=hexc("6a6470"))
            # big flame
            outer = hexc("3f7cf0") if cold else hexc("d8501f")
            mid = hexc("8fd0ff") if cold else hexc("ffa83a")
            core = hexc("eefaff") if cold else hexc("fff2b8")
            sway = (0, 1, -1)[frame]
            d.ellipse((2, 3, 9, 11), fill=outer)
            d.polygon([(3 + sway, 4), (6 + sway, -1 + (frame == 1)), (8 + sway, 4)], fill=outer)
            d.ellipse((4, 5, 7, 10), fill=mid)
            d.rectangle((5, 7, 6, 9), fill=core)
            save(outline(img, OUTLINE), f"torch{'_cold' if cold else ''}_{frame}")


def goblet():
    img = Image.new("RGBA", (12, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.polygon([(1, 1), (10, 1), (9, 6), (7, 8), (4, 8), (2, 6)], fill=GOLD)
    d.line((2, 1, 9, 1), fill=hexc("7a1a24"))
    d.line((3, 2, 8, 2), fill=hexc("a8283a"))
    d.line((2, 3, 3, 6), fill=hexc("f2d58a"))
    d.rectangle((5, 8, 6, 12), fill=GOLD_DARK)
    d.rectangle((2, 13, 9, 14), fill=GOLD)
    d.point((7, 4), fill=hexc("c23b3b"))  # a ruby
    save(outline(img, OUTLINE), "goblet")


def skull_prop():
    img = Image.new("RGBA", (14, 12), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    bone, bone_dark = hexc("e6dcc2"), hexc("a89c80")
    d.ellipse((1, 0, 12, 9), fill=bone)
    d.rectangle((3, 7, 10, 11), fill=bone)
    d.rectangle((3, 4, 5, 6), fill=INK)
    d.rectangle((8, 4, 10, 6), fill=INK)
    d.point((6, 7), fill=INK)
    d.point((7, 7), fill=INK)
    for x in (4, 6, 8):
        d.point((x, 10), fill=bone_dark)
    d.line((11, 2, 12, 6), fill=bone_dark)
    save(outline(img, OUTLINE), "skull")


def banners():
    for cold in (False, True):
        cloth = hexc("2b3f7a") if cold else hexc("8a1f2a")
        cloth_dark = shade(cloth, -0.35)
        img = Image.new("RGBA", (22, 46), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        d.rectangle((0, 0, 21, 2), fill=hexc("5a3d26"))
        d.point((0, 1), fill=GOLD)
        d.point((21, 1), fill=GOLD)
        d.polygon([(2, 3), (19, 3), (19, 44), (11, 37), (2, 44)], fill=cloth)
        d.line((2, 3, 2, 44), fill=GOLD_DARK)
        d.line((19, 3, 19, 44), fill=GOLD_DARK)
        for x in range(4, 18, 4):
            d.line((x, 4, x, 36), fill=cloth_dark)
        # horned skull crest
        d.ellipse((6, 13, 15, 22), fill=GOLD)
        d.rectangle((8, 20, 13, 24), fill=GOLD)
        d.rectangle((8, 16, 9, 18), fill=cloth_dark)
        d.rectangle((12, 16, 13, 18), fill=cloth_dark)
        d.line((6, 14, 4, 9), fill=GOLD)
        d.line((15, 14, 17, 9), fill=GOLD)
        d.line((5, 8, 4, 9), fill=GOLD)
        d.line((16, 8, 17, 9), fill=GOLD)
        d.line((4, 28, 17, 28), fill=GOLD_DARK)
        save(outline(img, OUTLINE), "banner_cold" if cold else "banner")


def eyes_and_dust():
    for name, col in (("eyes", hexc("ffd84a")), ("eyes_red", hexc("ff4a3a"))):
        img = Image.new("RGBA", (8, 2), (0, 0, 0, 0))
        for x in (0, 1, 6, 7):
            img.putpixel((x, 0), col)
            img.putpixel((x, 1), shade(col, -0.3))
        save(img, name)
    dust = Image.new("RGBA", (4, 4), (0, 0, 0, 0))
    for (x, y), a in {(1, 1): 255, (2, 1): 200, (1, 2): 200, (2, 2): 160}.items():
        dust.putpixel((x, y), (255, 236, 200, a))
    save(dust, "dust")


def props():
    felt_top()
    candles()
    torches()
    goblet()
    skull_prop()
    banners()
    eyes_and_dust()


def main():
    ui_skin()
    cards()
    portraits()
    surfaces()
    props()
    print("table art written to", OUT)


if __name__ == "__main__":
    main()
