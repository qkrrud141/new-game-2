"""Draw the 2D floor's pixel art into assets/sprites/*.png.

Every picture is drawn here from code and ASCII pixel maps (no third-party art), at 1 pixel =
1 game pixel; the game shows them 4x larger with nearest-neighbour filtering.
Re-run after changing a drawing:  python3 tools/make_sprites.py
"""
import random
from pathlib import Path

from PIL import Image

OUT = Path(__file__).resolve().parent.parent / "assets" / "sprites"
W, H = 320, 180  # floor background, shown at 4x = 1280x720
rng = random.Random(7)


def hexc(value, alpha=255):
    value = value.lstrip("#")
    return (int(value[0:2], 16), int(value[2:4], 16), int(value[4:6], 16), alpha)


def shade(color, amount):
    r, g, b, a = color
    f = 1.0 + amount
    return (max(0, min(255, int(r * f))), max(0, min(255, int(g * f))), max(0, min(255, int(b * f))), a)


def ascii_sprite(rows, palette):
    width = max(len(r) for r in rows)
    img = Image.new("RGBA", (width, len(rows)), (0, 0, 0, 0))
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch in palette:
                img.putpixel((x, y), palette[ch])
    return img


def save(img, name):
    OUT.mkdir(parents=True, exist_ok=True)
    img.save(OUT / f"{name}.png")


# ------------------------------------------------------------------ palette

OUTLINE = hexc("1b1420")
STONE = [hexc("3b3340"), hexc("40374a"), hexc("362f3c"), hexc("3e3646")]
MORTAR = hexc("231d28")
BRICK = [hexc("5c4646"), hexc("54403f"), hexc("634c4a"), hexc("4d3a3a")]
BRICK_MORTAR = hexc("2a1f24")
WALL_TOP = hexc("2b2229")
CARPET = hexc("7a1f26")
CARPET_DARK = hexc("5a151b")
GOLD = hexc("d6a447")
GOLD_DARK = hexc("9c7130")
RUG = hexc("3d2a4c")
RUG_DARK = hexc("2c1f38")
WOOD = hexc("6b4a2f")
WOOD_DARK = hexc("4a3220")
WOOD_LIGHT = hexc("8c6642")
FELT = hexc("1f5a3c")
FELT_DARK = hexc("17432d")
FELT_LIGHT = hexc("2a7050")
IRON = hexc("4a4a55")


def put(img, x, y, color):
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), color)


def rect(img, x0, y0, x1, y1, color):
    for y in range(y0, y1):
        for x in range(x0, x1):
            put(img, x, y, color)


def darken_rect(img, x0, y0, x1, y1, amount):
    for y in range(max(0, y0), min(img.height, y1)):
        for x in range(max(0, x0), min(img.width, x1)):
            img.putpixel((x, y), shade(img.getpixel((x, y)), amount))


# ------------------------------------------------------------------ background

FLOOR = (16, 32, 304, 164)  # x0, y0, x1, y1
DOOR = (144, 176)            # door gap in the bottom wall
STAIRS = (264, 296)          # stair opening in the top wall
CARPET_X = (148, 172)
TABLES = [(96, 92), (224, 92)]


def stone_floor(img):
    x0, y0, x1, y1 = FLOOR
    for ty in range(y0, y1, 16):
        offset = 8 if ((ty - y0) // 16) % 2 else 0
        for tx in range(x0 - offset, x1, 16):
            base = rng.choice(STONE)
            for y in range(ty, min(ty + 16, y1)):
                for x in range(max(tx, x0), min(tx + 16, x1)):
                    c = base
                    n = rng.random()
                    if n < 0.06:
                        c = shade(base, -0.12)
                    elif n < 0.1:
                        c = shade(base, 0.1)
                    if y == ty or x == tx:
                        c = MORTAR
                    elif y == ty + 1 or x == tx + 1:
                        c = shade(base, 0.12)
                    put(img, x, y, c)
            if rng.random() < 0.18:  # a crack
                cx, cy = tx + rng.randint(4, 11), ty + rng.randint(4, 11)
                for _ in range(rng.randint(3, 6)):
                    put(img, cx, cy, shade(base, -0.35))
                    cx += rng.choice((-1, 0, 1))
                    cy += 1
            if rng.random() < 0.12:  # moss
                for _ in range(rng.randint(3, 7)):
                    put(img, tx + rng.randint(2, 13), ty + rng.randint(2, 13), hexc("3f5a3a"))


def brick_wall(img, x0, y0, x1, y1, dark=0.0):
    for row, by in enumerate(range(y0, y1, 6)):
        offset = 0 if row % 2 == 0 else 6
        for bx in range(x0 - offset, x1, 12):
            base = shade(rng.choice(BRICK), dark)
            for y in range(by, min(by + 6, y1)):
                for x in range(max(bx, x0), min(bx + 12, x1)):
                    c = base
                    if y == by or x == bx:
                        c = BRICK_MORTAR
                    elif y == by + 1:
                        c = shade(base, 0.15)
                    elif y == by + 5:
                        c = shade(base, -0.15)
                    elif rng.random() < 0.05:
                        c = shade(base, -0.1)
                    put(img, x, y, c)


def carpet(img):
    cx0, cx1 = CARPET_X
    for y in range(40, 164):
        for x in range(cx0, cx1):
            c = CARPET
            if x in (cx0, cx1 - 1):
                c = CARPET_DARK
            elif x in (cx0 + 1, cx1 - 2):
                c = GOLD
            elif (y + (x - cx0)) % 8 == 0 or (y - (x - cx0)) % 8 == 0:
                c = shade(CARPET, 0.18)
            put(img, x, y, c)
    for x in range(cx0, cx1):  # fringe at the top
        if x % 2 == 0:
            put(img, x, 39, GOLD_DARK)


def rug(img, cx, cy):
    x0, y0, x1, y1 = cx - 38, cy - 24, cx + 38, cy + 26
    for y in range(y0, y1):
        for x in range(x0, x1):
            edge = min(x - x0, x1 - 1 - x, y - y0, y1 - 1 - y)
            if edge == 0:
                c = RUG_DARK
            elif edge == 2:
                c = GOLD_DARK
            elif edge < 4:
                c = RUG_DARK
            else:
                dx, dy = abs(x - cx), abs(y - cy)
                c = RUG
                if (dx + dy) % 10 == 0:
                    c = shade(GOLD_DARK, -0.2)
            put(img, x, y, c)
    for x in range(x0, x1, 2):  # tassels
        put(img, x, y0 - 1, GOLD_DARK)
        put(img, x, y1, GOLD_DARK)


def banner(img, x0, y0):
    rows = [
        "KKKKKKKKKKKKKKKKKKKKKKKK",
        "KrrrrrrrrrrrrrrrrrrrrrrK",
        "KrRRRRRRRRRRRRRRRRRRRRrK",
        "KrRRRRRRRRRRRRRRRRRRRRrK",
        "KrRRgRRRRRRRRRRRRRRgRRrK",
        "KrRRRgRRRRRRRRRRRRgRRRrK",
        "KrRRRRggRRRRRRRRggRRRRrK",
        "KrRRRRRgggggggggRRRRRRrK",
        "KrRRRRRgwwgggwwgRRRRRRrK",
        "KrRRRRRgwKgggwKgRRRRRRrK",
        "KrRRRRRgggggggggRRRRRRrK",
        "KrRRRRRRggggggggRRRRRRrK",
        "KrRRRRRRRgKgKgRRRRRRRRrK",
        "KrRRRRRRRRggggRRRRRRRRrK",
        "KrRRRRRRRRRRRRRRRRRRRRrK",
        "KrRRRRRRRRRRRRRRRRRRRRrK",
        "KrRRRRRRRRRRRRRRRRRRRRrK",
        "KrRRRRRRRRRRRRRRRRRRRRrK",
        "KrRRRRRRRRRRRRRRRRRRRRrK",
        "KrRRRRRRRRRRRRRRRRRRRRrK",
        ".KrRRRRRRRRRRRRRRRRRRrK.",
        "..KrRRRRRRRRRRRRRRRRrK..",
        "...KrRRRRRRRRRRRRRRrK...",
        "....KrRRRRRRRRRRRRrK....",
        ".....KKKKKKKKKKKKKK.....",
    ]
    pal = {"K": OUTLINE, "r": hexc("5a151b"), "R": hexc("8c2129"), "g": GOLD, "w": hexc("f0e6c8")}
    sprite = ascii_sprite(rows, pal)
    img.alpha_composite(sprite, (x0, y0))


def stairs(img):
    sx0, sx1 = STAIRS
    rect(img, sx0, 2, sx1, 32, hexc("0e0a10"))
    for i, y in enumerate(range(26, 4, -5)):
        width_cut = i * 2
        rect(img, sx0 + 2 + width_cut, y, sx1 - 2 - width_cut, y + 3, shade(STONE[0], 0.05 - i * 0.08))
        rect(img, sx0 + 2 + width_cut, y, sx1 - 2 - width_cut, y + 1, shade(STONE[0], 0.25 - i * 0.08))
    for y in range(2, 32):  # arch frame
        put(img, sx0, y, OUTLINE)
        put(img, sx0 + 1, y, shade(BRICK[0], 0.3))
        put(img, sx1 - 1, y, OUTLINE)
        put(img, sx1 - 2, y, shade(BRICK[0], 0.3))
    rect(img, sx0, 0, sx1, 2, shade(BRICK[0], 0.3))


def door(img):
    dx0, dx1 = DOOR
    rect(img, dx0, 164, dx1, 180, WOOD_DARK)
    for x in range(dx0 + 2, dx1 - 2):
        for y in range(166, 180):
            c = WOOD if (x - dx0) % 5 else WOOD_DARK
            put(img, x, y, c)
    rect(img, dx0 + 15, 166, dx0 + 17, 180, OUTLINE)
    put(img, dx0 + 13, 172, GOLD)
    put(img, dx0 + 18, 172, GOLD)
    for x in range(dx0, dx1):
        put(img, x, 164, OUTLINE)


def chains(img, x, y):
    for i in range(0, 20, 3):
        put(img, x, y + i, IRON)
        put(img, x + 1, y + i + 1, shade(IRON, 0.3))
        put(img, x, y + i + 2, shade(IRON, -0.3))


THEMES = {
    "floor1_bg": {},
    "floor2_bg": {
        "STONE": [hexc("2f3545"), hexc("343b4c"), hexc("2b3140"), hexc("323a4a")],
        "MORTAR": hexc("1b1f2a"),
        "BRICK": [hexc("3f4658"), hexc("394052"), hexc("454d60"), hexc("353b4b")],
        "BRICK_MORTAR": hexc("1a1d26"),
        "WALL_TOP": hexc("1c2029"),
        "CARPET": hexc("3f2a5c"),
        "CARPET_DARK": hexc("2c1d42"),
        "RUG": hexc("1f4a4a"),
        "RUG_DARK": hexc("153535"),
    },
    # Floor 3, the guards' barracks: warm grey stone, a dark red runner, iron-grey rugs.
    "floor3_bg": {
        "STONE": [hexc("3a3a3e"), hexc("403f44"), hexc("353539"), hexc("3d3c41")],
        "MORTAR": hexc("222126"),
        "BRICK": [hexc("57504c"), hexc("4f4945"), hexc("5e5651"), hexc("48423f")],
        "BRICK_MORTAR": hexc("28231f"),
        "WALL_TOP": hexc("29241f"),
        "CARPET": hexc("5e1a1e"),
        "CARPET_DARK": hexc("431216"),
        "RUG": hexc("3a3d48"),
        "RUG_DARK": hexc("2a2c35"),
    },
    # Floor 4, the forbidden archive: dusky violet stone, a deep teal runner, plum rugs.
    "floor4_bg": {
        "STONE": [hexc("332e3d"), hexc("383244"), hexc("2f2a38"), hexc("363041")],
        "MORTAR": hexc("1e1a26"),
        "BRICK": [hexc("4a4256"), hexc("443c50"), hexc("50475d"), hexc("3f384a")],
        "BRICK_MORTAR": hexc("221d2a"),
        "WALL_TOP": hexc("241f2c"),
        "CARPET": hexc("1d4a4e"),
        "CARPET_DARK": hexc("14363a"),
        "RUG": hexc("4a2a4c"),
        "RUG_DARK": hexc("361e38"),
    },
    # Floor 6, the torture chamber: soot-black stone with a rust tint, a dull iron runner, dried-blood rugs.
    "floor6_bg": {
        "STONE": [hexc("34302f"), hexc("393433"), hexc("2e2a2a"), hexc("373231")],
        "MORTAR": hexc("1c1818"),
        "BRICK": [hexc("4e403a"), hexc("473a35"), hexc("554540"), hexc("40332f")],
        "BRICK_MORTAR": hexc("201a18"),
        "WALL_TOP": hexc("231d1b"),
        "CARPET": hexc("3c3a40"),
        "CARPET_DARK": hexc("2a2830"),
        "RUG": hexc("4a2323"),
        "RUG_DARK": hexc("361818"),
    },
}


def background(name="floor1_bg"):
    global STONE, MORTAR, BRICK, BRICK_MORTAR, WALL_TOP, CARPET, CARPET_DARK, RUG, RUG_DARK
    saved = (STONE, MORTAR, BRICK, BRICK_MORTAR, WALL_TOP, CARPET, CARPET_DARK, RUG, RUG_DARK)
    theme = THEMES[name]
    STONE = theme.get("STONE", STONE)
    MORTAR = theme.get("MORTAR", MORTAR)
    BRICK = theme.get("BRICK", BRICK)
    BRICK_MORTAR = theme.get("BRICK_MORTAR", BRICK_MORTAR)
    WALL_TOP = theme.get("WALL_TOP", WALL_TOP)
    CARPET = theme.get("CARPET", CARPET)
    CARPET_DARK = theme.get("CARPET_DARK", CARPET_DARK)
    RUG = theme.get("RUG", RUG)
    RUG_DARK = theme.get("RUG_DARK", RUG_DARK)
    rng.seed(7 if name == "floor1_bg" else 11)
    img = Image.new("RGBA", (W, H), hexc("120d14"))
    stone_floor(img)
    brick_wall(img, 0, 0, W, 32)
    rect(img, 0, 0, W, 3, WALL_TOP)
    rect(img, 0, 30, W, 32, shade(BRICK_MORTAR, -0.2))
    brick_wall(img, 0, 32, 16, 164, dark=-0.3)
    brick_wall(img, 304, 32, 320, 164, dark=-0.3)
    rect(img, 15, 32, 16, 164, OUTLINE)
    rect(img, 304, 32, 305, 164, OUTLINE)
    brick_wall(img, 0, 164, W, 180, dark=-0.35)
    for x in range(W):
        put(img, x, 164, OUTLINE)
    # Shadows the walls cast on the floor.
    for i, amount in enumerate((-0.45, -0.35, -0.25, -0.15, -0.08)):
        darken_rect(img, 16, 32 + i, 304, 33 + i, amount)
        darken_rect(img, 16 + i, 32, 17 + i, 164, amount * 0.8)
        darken_rect(img, 303 - i, 32, 304 - i, 164, amount * 0.8)
    carpet(img)
    for cx, cy in TABLES:
        rug(img, cx, cy)
    stairs(img)
    door(img)
    banner(img, 148, 3)
    chains(img, 40, 6)
    chains(img, 46, 8)
    chains(img, 212, 6)
    if name == "floor2_bg":
        # Prison cells: iron bars set into the side walls.
        for y0 in (60, 112):
            for x in range(4, 14, 3):
                for y in range(y0, y0 + 26):
                    put(img, x, y, IRON)
                    put(img, 319 - x, y, IRON)
    if name == "floor3_bg":
        # Weapon racks on the side walls: a wooden rail with spears leaning on it.
        for y0 in (62, 114):
            for side in (0, 1):
                rx = 3 if side == 0 else 305
                rect(img, rx, y0 + 18, rx + 12, y0 + 19, WOOD_DARK)
                for k, sx in enumerate(range(rx + 2, rx + 12, 4)):
                    for y in range(y0 + 2, y0 + 24):
                        put(img, sx, y, WOOD)
                    put(img, sx, y0, IRON)
                    put(img, sx, y0 + 1, shade(IRON, 0.35))
    if name == "floor4_bg":
        # Bookshelves on the side walls: dark wood frames, rows of coloured spines.
        spines = [hexc("7a2e34"), hexc("2f5a6a"), hexc("6a5a2a"), hexc("4a3a6a"), hexc("2f6a45"), hexc("8a6a3a")]
        for y0 in (58, 110):
            for side in (0, 1):
                rx = 2 if side == 0 else 305
                rect(img, rx, y0, rx + 13, y0 + 30, WOOD_DARK)
                for shelf in range(3):
                    sy = y0 + 2 + shelf * 9
                    for k, bx in enumerate(range(rx + 1, rx + 12, 2)):
                        color = spines[(k + shelf * 2 + y0 + side) % len(spines)]
                        top = sy + (k + shelf) % 2
                        for y in range(top, sy + 7):
                            put(img, bx, y, color)
                    rect(img, rx, sy + 7, rx + 13, sy + 8, WOOD)
    if name == "floor6_bg":
        # Torture racks on the side walls: a plank bed with end rollers, iron cuffs hanging on chains above.
        for y0 in (58, 110):
            for side in (0, 1):
                rx = 2 if side == 0 else 305
                rect(img, rx, y0 + 8, rx + 13, y0 + 30, WOOD_DARK)
                rect(img, rx + 1, y0 + 9, rx + 12, y0 + 29, WOOD)
                for ly in range(y0 + 12, y0 + 29, 4):
                    rect(img, rx + 1, ly, rx + 12, ly + 1, WOOD_DARK)
                rect(img, rx, y0 + 8, rx + 13, y0 + 10, IRON)
                rect(img, rx, y0 + 28, rx + 13, y0 + 30, IRON)
                for cx in (rx + 3, rx + 9):
                    for cy in range(y0, y0 + 8, 2):
                        put(img, cx, cy, IRON)
                    rect(img, cx - 1, y0 + 6, cx + 2, y0 + 8, shade(IRON, 0.3))
                    put(img, cx, y0 + 7, OUTLINE)
        # A rusty cage hanging in the top wall, and iron pegs with tools.
        for hx in (80, 244):
            for hy in range(3, 14, 2):
                put(img, hx, hy, IRON)
            rect(img, hx - 5, 14, hx + 6, 26, IRON)
            rect(img, hx - 4, 15, hx + 5, 25, hexc("1c1818"))
            for bx in range(hx - 3, hx + 5, 3):
                rect(img, bx, 15, bx + 1, 25, shade(IRON, 0.2))
    save(img, name)
    (STONE, MORTAR, BRICK, BRICK_MORTAR, WALL_TOP, CARPET, CARPET_DARK, RUG, RUG_DARK) = saved


# ------------------------------------------------------------------ characters

PLAYER_PAL = {
    "K": OUTLINE, "H": hexc("6b4430"), "h": hexc("4d2f21"), "F": hexc("e6b98f"), "f": hexc("c4946e"),
    "E": OUTLINE, "S": hexc("c23b3b"), "C": hexc("3f4f75"), "c": hexc("2c3656"), "G": GOLD,
    "P": hexc("3a2f2a"), "B": hexc("2a1f1a"),
}

PLAYER_DOWN = [
    "....KKKK....",
    "...KHHHHK...",
    "..KHHHHHHK..",
    "..KHhFFhHK..",
    "..KhEFFEhK..",
    "..KhFFFFhK..",
    "...KSSSSK...",
    "..KCSSSSCK..",
    ".KCCCSSCCCK.",
    ".KCcCGGCcCK.",
    ".KCcCCCCcCK.",
    ".KKcCCCCcKK.",
    "..KCCCCCCK..",
    "..KPPKKPPK..",
    "..KBBK.KBBK.",
    "..KKK..KKK..",
]
PLAYER_DOWN_STEP = PLAYER_DOWN[:13] + [
    "..KPPK.KPPK.",
    ".KBBK..KBBK.",
    ".KKK....KKK.",
]
PLAYER_UP = [
    "....KKKK....",
    "...KHHHHK...",
    "..KHHHHHHK..",
    "..KHHhhHHK..",
    "..KHhhhhHK..",
    "..KhHHHHhK..",
    "...KSSSSK...",
    "..KCCCCCCK..",
    ".KCCCCCCCCK.",
    ".KCcCCCCcCK.",
    ".KCcCCCCcCK.",
    ".KKcCCCCcKK.",
    "..KCCCCCCK..",
    "..KPPKKPPK..",
    "..KBBK.KBBK.",
    "..KKK..KKK..",
]
PLAYER_UP_STEP = PLAYER_UP[:13] + PLAYER_DOWN_STEP[13:]
PLAYER_SIDE = [
    "...KKKK.....",
    "..KHHHHK....",
    ".KHHHHHHK...",
    ".KHHhFFFK...",
    ".KHhFFEFK...",
    ".KHhFFFFK...",
    "..KhSSSK....",
    "..KCSSSCK...",
    ".KCCCCCCK...",
    ".KCcCCGCK...",
    ".KCcCCCCK...",
    ".KCcCCCCK...",
    "..KCCCCCK...",
    "..KPPPPK....",
    "..KBBKBBK...",
    "..KKK.KKK...",
]
PLAYER_SIDE_STEP = PLAYER_SIDE[:13] + [
    "..KPPKPPK...",
    ".KBBK.KBBK..",
    ".KKK...KKK..",
]

GOBLIN_PAL = {
    "K": OUTLINE, "g": hexc("4f8a3a"), "G": hexc("6fae4c"), "l": hexc("8fcb66"), "Y": hexc("f2d45c"),
    "O": GOLD, "M": hexc("3a1f1f"), "V": hexc("5b3a7a"), "v": hexc("432a5c"), "W": hexc("efe6cf"),
}
GOBLIN = [
    "K..............K",
    "KgK..........KgK",
    ".KgK..KKKK..KgK.",
    ".KggKKGGGGKKggK.",
    "..KggGGlGGGGggK.",
    "...KGGGGGGGGGK..",
    "...KGYKGGOOOGK..",
    "...KGGGGGOYKOK..",
    "...KGGGGGOOOGK..",
    "....KGGMMMGGK...",
    "....KGGWMWGGK...",
    ".....KKGGGKK....",
    "....KVVKKKVVK...",
    "...KGVvVVVvVGK..",
    "...KGVVVOVVVGK..",
    "...KKVvVVVvVKK..",
    "....KVVVOVVVK...",
    "....KKKKKKKKK...",
]
GOBLIN_BLINK = GOBLIN[:6] + ["...KGKKGGOOOGK.."] + GOBLIN[7:]

RAT_PAL = {
    "K": OUTLINE, "a": hexc("7d757f"), "A": hexc("9a929c"), "l": hexc("b8b0ba"), "p": hexc("d98a9a"),
    "E": hexc("e04848"), "R": hexc("b8302e"), "r": hexc("86201f"), "W": hexc("efe6cf"), "N": hexc("2a2028"),
}
RAT = [
    "..KKK......KKK..",
    ".KpppK....KpppK.",
    ".KpaaKKKKKKaapK.",
    "..KaAAAAAAAAaK..",
    "..KAAAlAAAAAAK..",
    ".KAAAEKAAEKAAAK.",
    ".KAAAAAAAAAAAAK.",
    "..KAAAAlllAAAK..",
    "K.KAAAlpplAAK..K",
    ".KKKAAlNNlAKKK..",
    "K..KKAAWWAAK...K",
    "....KRRRRRRK....",
    "...KRrRRRRrRK...",
    "...KAKRRRRKAK...",
    "...KAAKRRKAAK...",
    "...KAAAAAAAAK...",
    "....KAAAAAAK....",
    "....KKKKKKKK....",
]
RAT_BLINK = RAT[:5] + [".KAAAKKAAKKAAAK."] + RAT[6:]

DEALER_PAL = {
    "K": OUTLINE, "b": hexc("cfc6ad"), "B": hexc("ebe3cc"), "E": hexc("120c10"), "V": hexc("2f9a5a"),
    "v": hexc("216b40"), "S": hexc("f2efe6"), "D": hexc("1b1714"), "d": hexc("2e2724"), "R": hexc("c23b3b"),
}
DEALER = [
    "...KKKKKK...",
    "..KVVVVVVK..",
    ".KvVVVVVVVK.",
    "..KBBBBBBK..",
    "..KBEBBEBK..",
    "..KBEBBEBK..",
    "..KbBBBBbK..",
    "...KBKBKK...",
    "....KbbK....",
    "..KDDRRDDK..",
    ".KDDdSSdDDK.",
    ".KDdDSSDdDK.",
    ".KBKDSSDKBK.",
    "..K.KDDK.K..",
    "....KddK....",
    "....KKKK....",
]

TABLE_ROWS = None


def table_sprite():
    w, h = 60, 38
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    # Shadow, legs, rim, felt.
    rect(img, 4, h - 4, w - 4, h - 1, (0, 0, 0, 90))
    for lx in (8, w - 10):
        rect(img, lx, h - 10, lx + 3, h - 2, WOOD_DARK)
    rect(img, 1, 3, w - 1, h - 9, WOOD)
    rect(img, 1, h - 11, w - 1, h - 9, WOOD_DARK)
    rect(img, 1, 3, w - 1, 5, WOOD_LIGHT)
    rect(img, 5, 6, w - 5, h - 13, FELT)
    rect(img, 5, 6, w - 5, 7, FELT_DARK)
    for x in range(6, w - 6, 4):
        put(img, x, 12, FELT_LIGHT)
    # outline
    for x in range(1, w - 1):
        put(img, x, 2, OUTLINE)
        put(img, x, h - 9, OUTLINE)
    for y in range(2, h - 8):
        put(img, 0, y, OUTLINE)
        put(img, w - 1, y, OUTLINE)
    # cards on the felt
    for cx in (22, 27, 32):
        rect(img, cx, 14, cx + 4, 20, hexc("f2efe6"))
        put(img, cx + 1, 16, hexc("c23b3b") if cx == 27 else OUTLINE)
    # chip stacks
    for (sx, sy, col) in ((12, 18, hexc("e2553a")), (15, 16, GOLD), (44, 17, hexc("4a7fd0")), (41, 19, hexc("e2553a"))):
        rect(img, sx, sy, sx + 3, sy + 3, col)
        put(img, sx + 1, sy, shade(col, 0.4))
    return img


TORCH_BRACKET = [
    "..KKKK..",
    ".KIIIIK.",
    ".KIiiIK.",
    "..KIIK..",
    "..KWWK..",
    "..KWWK..",
    "..KWwK..",
    "...KK...",
]
FLAME_A = [
    "...O....",
    "..OYO...",
    "..OYYO..",
    ".OYWYO..",
    ".OYWWYO.",
    "..OYYO..",
]
FLAME_B = [
    "....O...",
    "...OYO..",
    "..OYYO..",
    "..OYWYO.",
    ".OYWWYO.",
    "..OYYO..",
]
TORCH_PAL = {"K": OUTLINE, "I": IRON, "i": shade(IRON, 0.4), "W": WOOD, "w": WOOD_DARK,
             "O": hexc("e0602a"), "Y": hexc("f7b13c"), "W2": hexc("fff3c4")}

BARREL = [
    "...KKKKKKKK...",
    "..KwWWWWWWwK..",
    ".KwWWLWWLWWwK.",
    ".KIIIIIIIIIIK.",
    "KwWWWLWWLWWWwK",
    "KwWWWLWWLWWWwK",
    "KwWWWLWWLWWWwK",
    "KIIIIIIIIIIIIK",
    "KwWWWLWWLWWWwK",
    "KwWWWLWWLWWWwK",
    ".KIIIIIIIIIIK.",
    ".KwWWLWWLWWwK.",
    "..KwWWWWWWwK..",
    "...KKKKKKKK...",
]
CRATE = [
    "KKKKKKKKKKKKKKKK",
    "KLLLLLLLLLLLLLLK",
    "KLwWWWWWWWWWWwLK",
    "KLWLwWWWWWWwLWLK",
    "KLWWLwWWWWwLWWLK",
    "KLWWWLwWWwLWWWLK",
    "KLWWWWLwwLWWWWLK",
    "KLWWWWWLLWWWWWLK",
    "KLWWWWWLLWWWWWLK",
    "KLWWWWLwwLWWWWLK",
    "KLWWWLwWWwLWWWLK",
    "KLWWLwWWWWwLWWLK",
    "KLWLwWWWWWWwLWLK",
    "KLwWWWWWWWWWWwLK",
    "KLLLLLLLLLLLLLLK",
    "KKKKKKKKKKKKKKKK",
]
BONES = [
    ".KK.......KK..",
    "KBBK.....KBBK.",
    ".KBBKKKKKBBK..",
    "..KBBBBBBBK...",
    ".KBBKKKKKBBK..",
    "KBBK.....KBBK.",
    ".KK.......KK..",
]
SKULL = [
    "..KKKKK..",
    ".KBBBBBK.",
    "KBBBBBBBK",
    "KBKKBKKBK",
    "KBKKBKKBK",
    "KBBBKBBBK",
    ".KBKBKBK.",
    "..KKKKK..",
]
PROP_PAL = {"K": OUTLINE, "W": WOOD, "w": WOOD_DARK, "L": WOOD_LIGHT, "I": IRON, "B": hexc("e6dec7")}


def chip_icon():
    return ascii_sprite([
        "..KKKK..",
        ".KRWRWK.",
        "KRRRRRRK",
        "KWRWWRWK",
        "KWRWWRWK",
        "KRRRRRRK",
        ".KRWRWK.",
        "..KKKK..",
    ], {"K": OUTLINE, "R": hexc("e2553a"), "W": hexc("f2efe6")})


def mini_mimic(lid_open=False):
    """Floor-2 mimic: a treasure chest with one eye, teeth, a tongue and stick legs."""
    from PIL import ImageDraw
    img = Image.new("RGBA", (16, 19), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    wood, wood_dark, gold = hexc("6b3a1e"), hexc("4a2612"), hexc("e8b830")
    lift = -2 if lid_open else 0
    # lid
    d.rectangle([2, 1 + lift, 13, 5 + lift], fill=wood)
    d.rectangle([2, 1 + lift, 13, 1 + lift], fill=gold)
    d.rectangle([2, 5 + lift, 13, 5 + lift], fill=gold)
    d.rectangle([5, 1 + lift, 5, 5 + lift], fill=gold)
    d.rectangle([10, 1 + lift, 10, 5 + lift], fill=gold)
    if lid_open:
        d.rectangle([3, 4, 12, 5], fill=hexc("2a1408"))
    # body with eye, teeth and tongue
    d.rectangle([2, 6, 13, 13], fill=wood)
    d.rectangle([2, 13, 13, 13], fill=gold)
    d.rectangle([2, 6, 2, 13], fill=gold)
    d.rectangle([13, 6, 13, 13], fill=gold)
    d.rectangle([6, 6, 9, 9], fill=hexc("f2efe6"))
    d.rectangle([7, 7, 8, 8], fill=OUTLINE)
    d.rectangle([4, 10, 11, 11], fill=wood_dark)
    for x in (4, 6, 9, 11):
        d.point((x, 10), fill=hexc("f2efe6"))
    d.rectangle([7, 11, 8, 14], fill=hexc("e8708a"))
    d.point((1, 9), fill=hexc("f2efe6"))
    d.point((14, 9), fill=hexc("f2efe6"))
    # stick legs and white shoes
    d.line([5, 14, 5, 16], fill=wood_dark)
    d.line([10, 14, 10, 16], fill=wood_dark)
    d.rectangle([3, 17, 6, 18], fill=hexc("f2efe6"))
    d.rectangle([9, 17, 12, 18], fill=hexc("f2efe6"))
    return outline_mini(img)


def mini_imp(wings_up=False):
    """Floor-2 imp: a small red devil with horns, yellow eyes and a toothy grin."""
    from PIL import ImageDraw
    img = Image.new("RGBA", (18, 19), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    red, red_dark, belly = hexc("d8262a"), hexc("8e1418"), hexc("f08a80")
    lift = -2 if wings_up else 0
    d.polygon([(5, 8), (0, 4 + lift), (1, 10 + lift), (4, 11)], fill=red_dark)
    d.polygon([(12, 8), (17, 4 + lift), (16, 10 + lift), (13, 11)], fill=red_dark)
    d.polygon([(5, 4), (4, 0), (7, 3)], fill=red_dark)
    d.polygon([(12, 4), (13, 0), (10, 3)], fill=red_dark)
    d.point((8, 0), fill=red)
    d.point((9, 0), fill=red)
    d.ellipse([4, 1, 13, 10], fill=red)
    d.rectangle([5, 6, 12, 6], fill=hexc("3a8a4a"))
    d.point((6, 5), fill=hexc("f2d23a"))
    d.point((11, 5), fill=hexc("f2d23a"))
    d.rectangle([6, 8, 11, 8], fill=hexc("f2efe6"))
    d.rectangle([6, 11, 11, 15], fill=red)
    d.rectangle([7, 12, 10, 15], fill=belly)
    d.line([3, 11, 6, 12], fill=red)
    d.line([14, 11, 11, 12], fill=red)
    d.line([7, 16, 7, 18], fill=red)
    d.line([10, 16, 10, 18], fill=red)
    d.line([12, 15, 15, 17], fill=red_dark)
    return outline_mini(img)


def outline_mini(img):
    src = img.copy()
    px = src.load()
    for y in range(img.height):
        for x in range(img.width):
            if px[x, y][3] != 0:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < img.width and 0 <= ny < img.height and px[nx, ny][3] != 0:
                    img.putpixel((x, y), OUTLINE)
                    break
    return img


def altar(frame=0):
    """The infamy altar on floor 1: a stone plinth with a purple flame and a skull."""
    from PIL import ImageDraw
    img = Image.new("RGBA", (18, 26), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    stone, stone_dark, stone_light = hexc("5a5262"), hexc("3e3846"), hexc("7a7084")
    d.rectangle([3, 12, 14, 24], fill=stone)
    d.rectangle([11, 12, 14, 24], fill=stone_dark)
    d.line([3, 12, 3, 24], fill=stone_light)
    d.rectangle([1, 22, 16, 25], fill=stone_dark)
    d.rectangle([1, 10, 16, 12], fill=stone_light)
    d.rectangle([1, 12, 16, 12], fill=stone_dark)
    # carved rune
    d.point((8, 16), fill=hexc("b07ae0"))
    d.line([7, 17, 9, 17], fill=hexc("b07ae0"))
    d.point((8, 18), fill=hexc("b07ae0"))
    # skull on the front ledge
    bone = hexc("e6dcc2")
    d.ellipse([5, 19, 11, 24], fill=bone)
    d.point((7, 21), fill=OUTLINE)
    d.point((9, 21), fill=OUTLINE)
    # purple flame in the bowl
    outer, mid, core = hexc("7a3ad0"), hexc("b07ae0"), hexc("f0dcff")
    sway = 1 if frame else 0
    d.polygon([(4, 10), (8 + sway, 0 + frame), (13, 10)], fill=outer)
    d.polygon([(6, 10), (8 + sway, 3 + frame), (11, 10)], fill=mid)
    d.rectangle([8, 7, 9, 9], fill=core)
    return outline_mini(img)


def main():
    background("floor1_bg")
    background("floor2_bg")
    save(mini_mimic(), "mimic_0")
    save(mini_mimic(True), "mimic_1")
    save(mini_imp(), "imp_0")
    save(mini_imp(True), "imp_1")
    save(ascii_sprite(PLAYER_DOWN, PLAYER_PAL), "player_down_0")
    save(ascii_sprite(PLAYER_DOWN_STEP, PLAYER_PAL), "player_down_1")
    save(ascii_sprite(PLAYER_UP, PLAYER_PAL), "player_up_0")
    save(ascii_sprite(PLAYER_UP_STEP, PLAYER_PAL), "player_up_1")
    save(ascii_sprite(PLAYER_SIDE, PLAYER_PAL), "player_side_0")
    save(ascii_sprite(PLAYER_SIDE_STEP, PLAYER_PAL), "player_side_1")
    save(ascii_sprite(GOBLIN, GOBLIN_PAL), "goblin_0")
    save(ascii_sprite(GOBLIN_BLINK, GOBLIN_PAL), "goblin_1")
    save(ascii_sprite(RAT, RAT_PAL), "rat_0")
    save(ascii_sprite(RAT_BLINK, RAT_PAL), "rat_1")
    save(ascii_sprite(DEALER, DEALER_PAL), "dealer")
    save(table_sprite(), "table")
    torch_pal = dict(TORCH_PAL)
    torch_pal["W"] = WOOD
    save(ascii_sprite(TORCH_BRACKET, torch_pal), "torch")
    flame_pal = {"O": hexc("e0602a"), "Y": hexc("f7b13c"), "W": hexc("fff3c4")}
    save(ascii_sprite(FLAME_A, flame_pal), "flame_0")
    save(ascii_sprite(FLAME_B, flame_pal), "flame_1")
    cold_pal = {"O": hexc("2a6be0"), "Y": hexc("5cc8f7"), "W": hexc("e6fbff")}
    save(ascii_sprite(FLAME_A, cold_pal), "flame_cold_0")
    save(ascii_sprite(FLAME_B, cold_pal), "flame_cold_1")
    save(ascii_sprite(BARREL, PROP_PAL), "barrel")
    save(ascii_sprite(CRATE, PROP_PAL), "crate")
    save(ascii_sprite(BONES, PROP_PAL), "bones")
    save(ascii_sprite(SKULL, PROP_PAL), "skull")
    save(chip_icon(), "chip_icon")
    save(altar(0), "altar_0")
    save(altar(1), "altar_1")
    print("wrote", sorted(p.name for p in OUT.glob("*.png")))


if __name__ == "__main__":
    main()
