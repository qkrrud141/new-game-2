"""Draw floor 5's pixel art (the rest floor: the demon army's game room) without touching other files.

Writes only:
  assets/sprites/floor5_bg.png, booth_*.png          (2D floor, 1 px = 1 game px)
  assets/rest/*.png                                   (mini-game boards, shown 4x)
No new characters: the booths are run by the existing dealer.
Re-run after changing a drawing:  python3 tools/make_floor5_art.py
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import make_sprites as ms  # noqa: E402

REST = Path(__file__).resolve().parent.parent / "assets" / "rest"
H = ms.hexc
OUT = ms.OUTLINE
GOLD, GOLD_DARK = ms.GOLD, ms.GOLD_DARK
# Booth centres on the floor (game px); must match src/explore/rest_floor_2d.gd BOOTHS.
BOOTHS = [(84, 72), (236, 72), (84, 128), (236, 128)]

# The four nightmare steeds: body, dark body, mane flame, flame core.
STEEDS = [
    ("2a2530", "1a1620", "ff8a2a", "ffd36a"),  # 1 흑염
    ("5b6474", "3e4554", "3aa0ff", "bfe6ff"),  # 2 청염
    ("7a2430", "561822", "ffcf3a", "fff2b0"),  # 3 홍염
    ("3d5a3a", "2a4028", "a65cff", "e6c8ff"),  # 4 자염
]


def save_rest(img, name):
    REST.mkdir(parents=True, exist_ok=True)
    img.save(REST / f"{name}.png")


# ------------------------------------------------------------------ floor background

def floor_bg():
    ms.THEMES["floor5_bg"] = {
        "STONE": [H("3c3038"), H("42353e"), H("372c34"), H("3f333b")],
        "MORTAR": H("221a20"),
        "BRICK": [H("4f3a4e"), H("473447"), H("564058"), H("413042")],
        "BRICK_MORTAR": H("22182a"),
        "WALL_TOP": H("22182a"),
        "CARPET": H("5e2450"),
        "CARPET_DARK": H("421838"),
        "RUG": H("2b3a35"),
        "RUG_DARK": H("1e2a26"),
    }
    saved = ms.TABLES
    ms.TABLES = BOOTHS
    ms.background("floor5_bg")
    ms.TABLES = saved
    img = Image.open(ms.OUT / "floor5_bg.png").convert("RGBA")
    # Velvet drapes on the side walls instead of racks or cells.
    for y0 in (60, 112):
        for rx in (3, 305):
            for x in range(rx, rx + 12):
                for y in range(y0, y0 + 30):
                    fold = (x - rx) % 4
                    c = H("6a1f3c") if fold in (0, 1) else H("4e1630")
                    if y > y0 + 26 and (x + y) % 2 == 0:
                        c = GOLD_DARK
                    ms.put(img, x, y, c)
            ms.rect(img, rx, y0, rx + 12, y0 + 2, GOLD_DARK)
    ms.save(img, "floor5_bg")


# ------------------------------------------------------------------ booths (2D floor)

def booth_race():
    """A long table with a tiny oval track and four coloured steeds on it."""
    img = Image.new("RGBA", (60, 28), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([1, 4, 58, 22], fill=ms.WOOD_DARK)
    d.rectangle([2, 5, 57, 20], fill=ms.WOOD)
    d.rounded_rectangle([5, 7, 54, 19], radius=6, fill=H("7a5a3a"))
    d.rounded_rectangle([12, 10, 47, 16], radius=3, fill=ms.FELT)
    d.line([30, 7, 30, 10], fill=H("efe6cf"))
    for i, (body, _, flame, _) in enumerate(STEEDS):
        x = 14 + i * 8
        d.point((x, 8 + (i % 2)), fill=H(body))
        d.point((x + 1, 8 + (i % 2)), fill=H(flame))
    for lx in (4, 55):
        d.rectangle([lx - 1, 22, lx, 27], fill=ms.WOOD_DARK)
    return ms.outline_mini(img)


def booth_slots():
    """Two slot cabinets side by side with lit screens and levers."""
    img = Image.new("RGBA", (44, 34), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for i, x0 in enumerate((2, 23)):
        d.rectangle([x0, 4, x0 + 17, 32], fill=H("3a2346"))
        d.rectangle([x0 + 1, 5, x0 + 16, 31], fill=H("4f3060"))
        d.rectangle([x0, 4, x0 + 17, 6], fill=GOLD)
        d.rectangle([x0 + 3, 10, x0 + 14, 17], fill=H("120d14"))
        for k, col in enumerate(("e2553a", "f0c66e", "7fd8ff") if i == 0 else ("f0c66e", "f0c66e", "a65cff")):
            d.rectangle([x0 + 4 + k * 4, 12, x0 + 5 + k * 4, 15], fill=H(col))
        d.rectangle([x0 + 3, 21, x0 + 14, 23], fill=GOLD_DARK)
        d.rectangle([x0 + 2, 27, x0 + 15, 32], fill=H("2a1834"))
        d.line([x0 + 18, 12, x0 + 18, 18], fill=H("8a8a96"))
        d.point((x0 + 18, 11), fill=H("e2553a"))
    return ms.outline_mini(img)


def booth_dice():
    """A round felt table with a dice cup and three dice."""
    img = Image.new("RGBA", (48, 28), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse([1, 3, 46, 22], fill=ms.WOOD_DARK)
    d.ellipse([3, 4, 44, 20], fill=ms.FELT)
    d.ellipse([16, 8, 31, 16], outline=GOLD_DARK)
    d.line([23, 4, 23, 7], fill=GOLD_DARK)
    d.line([23, 17, 23, 20], fill=GOLD_DARK)
    d.rectangle([10, 3, 15, 9], fill=H("5a2a1a"))
    d.rectangle([10, 3, 15, 4], fill=GOLD)
    for x, y in ((28, 10), (33, 12), (30, 15)):
        d.rectangle([x, y, x + 2, y + 2], fill=H("efe6cf"))
        d.point((x + 1, y + 1), fill=H("c23b3b"))
    d.rectangle([21, 21, 26, 27], fill=ms.WOOD_DARK)
    return ms.outline_mini(img)


def booth_lottery():
    """A ticket counter: a wooden desk with ticket stacks and a little bell."""
    img = Image.new("RGBA", (50, 30), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([1, 8, 48, 28], fill=ms.WOOD_DARK)
    d.rectangle([2, 9, 47, 13], fill=ms.WOOD_LIGHT)
    d.rectangle([2, 14, 47, 27], fill=ms.WOOD)
    for x in range(6, 46, 8):
        d.line([x, 15, x, 26], fill=ms.WOOD_DARK)
    for i, x in enumerate((6, 14, 22)):
        col = ("c23b3b", "d6a447", "6a3a9a")[i]
        for k in range(3):
            d.rectangle([x, 6 - k, x + 5, 8 - k], fill=H(col))
            d.line([x, 6 - k, x + 5, 6 - k], fill=H("efe6cf"))
    d.ellipse([36, 3, 42, 8], fill=GOLD)
    d.point((39, 2), fill=GOLD_DARK)
    return ms.outline_mini(img)


# ------------------------------------------------------------------ mini-game art (shown 4x or more)

def steed(index, frame):
    """24x16 chibi nightmare steed running right: big head, flame mane and tail."""
    body, dark, flame, core = (H(c) for c in STEEDS[index])
    img = Image.new("RGBA", (24, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # legs (two poses)
    legs = [(6, 11, 4, 15), (9, 11, 10, 15), (14, 11, 13, 15), (17, 11, 19, 15)] if frame == 0 else \
        [(6, 11, 7, 15), (9, 11, 8, 15), (14, 11, 16, 15), (17, 11, 17, 15)]
    for x0, y0, x1, y1 in legs:
        d.line([x0, y0, x1, y1], fill=dark, width=2)
    # body
    d.ellipse([4, 6, 19, 13], fill=body)
    d.rectangle([7, 11, 16, 12], fill=dark)
    # neck + big head
    d.polygon([(15, 8), (17, 3), (20, 4), (19, 9)], fill=body)
    d.rounded_rectangle([16, 1, 23, 7], radius=2, fill=body)
    d.point((21, 3), fill=core)
    d.point((22, 6), fill=dark)
    d.polygon([(17, 0), (18, -2), (19, 1)], fill=dark)
    # flame mane and tail
    sway = 0 if frame == 0 else 1
    for k, (x, y) in enumerate(((15, 1), (14, 3), (14, 5), (13, 7))):
        d.point((x - sway, y), fill=flame)
        d.point((x - 1 - sway, y + 1), fill=flame)
        if k % 2 == 0:
            d.point((x, y + 1), fill=core)
    d.polygon([(4, 7), (0, 5 + sway), (1, 9 + sway), (4, 9)], fill=flame)
    d.point((2, 7 + sway), fill=core)
    # saddle cloth with a number stripe
    d.rectangle([9, 6, 12, 9], fill=H("efe6cf"))
    d.rectangle([10, 7, 11, 8], fill=body)
    return ms.outline_mini(img)


def symbol(name):
    """16x16 reel / ticket symbols."""
    img = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    if name == "chip":
        d.ellipse([1, 1, 14, 14], fill=H("c23b3b"))
        for x, y in ((7, 1), (7, 13), (1, 7), (13, 7), (3, 3), (11, 11), (3, 11), (11, 3)):
            d.rectangle([x, y, x + 1, y + 1], fill=H("efe6cf"))
        d.ellipse([4, 4, 11, 11], fill=H("8e1f24"))
        d.ellipse([6, 5, 9, 9], fill=H("7fd8ff"))
        d.point((7, 10), fill=H("7fd8ff"))
    elif name == "potion":
        d.rectangle([6, 1, 9, 4], fill=H("c4b49a"))
        d.rectangle([5, 1, 10, 1], fill=H("8a6a4a"))
        d.ellipse([2, 4, 13, 15], fill=H("c9c2d8"))
        d.ellipse([3, 7, 12, 14], fill=H("8a3ad0"))
        d.rectangle([4, 7, 11, 8], fill=H("b07ae0"))
        d.point((5, 9), fill=H("f0dcff"))
        d.point((9, 11), fill=H("f0dcff"))
    elif name == "key":
        d.ellipse([1, 4, 8, 11], fill=GOLD)
        d.ellipse([3, 6, 6, 9], fill=(0, 0, 0, 0))
        d.rectangle([7, 7, 15, 8], fill=GOLD)
        d.rectangle([11, 9, 12, 11], fill=GOLD)
        d.rectangle([14, 9, 15, 12], fill=GOLD)
        d.point((2, 5), fill=H("fff3c4"))
    elif name == "crown":
        d.polygon([(1, 5), (4, 9), (8, 2), (12, 9), (15, 5), (14, 13), (2, 13)], fill=GOLD)
        d.rectangle([2, 11, 14, 13], fill=GOLD_DARK)
        d.rectangle([7, 7, 8, 8], fill=H("c23b3b"))
        d.point((4, 11), fill=H("7fd8ff"))
        d.point((11, 11), fill=H("7fd8ff"))
        for x, y in ((1, 4), (8, 1), (15, 4)):
            d.point((x, y), fill=H("fff3c4"))
    elif name == "eye":
        d.polygon([(0, 8), (4, 3), (12, 3), (16, 8), (12, 13), (4, 13)], fill=H("efe6cf"))
        d.ellipse([4, 3, 11, 12], fill=H("e2553a"))
        d.ellipse([5, 4, 10, 11], fill=H("ff9a3a"))
        d.rectangle([7, 3, 8, 12], fill=H("1b1420"))
        d.point((5, 5), fill=H("fff3c4"))
        d.line([1, 2, 5, 0], fill=H("6a3a9a"))
        d.line([14, 2, 10, 0], fill=H("6a3a9a"))
    return ms.outline_mini(img)


def die(face):
    """13x13 bone-white die with red pips (one) or dark pips."""
    img = Image.new("RGBA", (13, 13), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([0, 0, 12, 12], radius=2, fill=H("efe6cf"))
    d.line([1, 11, 11, 11], fill=H("c4b49a"))
    d.line([11, 1, 11, 11], fill=H("c4b49a"))
    spots = {
        1: [(5, 5)],
        2: [(2, 2), (8, 8)],
        3: [(2, 2), (5, 5), (8, 8)],
        4: [(2, 2), (8, 2), (2, 8), (8, 8)],
        5: [(2, 2), (8, 2), (5, 5), (2, 8), (8, 8)],
        6: [(2, 2), (8, 2), (2, 5), (8, 5), (2, 8), (8, 8)],
    }[face]
    color = H("c23b3b") if face in (1, 4) else H("2a1f24")
    for x, y in spots:
        d.rectangle([x, y, x + 1, y + 1], fill=color)
    return ms.outline_mini(img)


def dice_cup():
    img = Image.new("RGBA", (26, 28), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.polygon([(4, 2), (21, 2), (24, 26), (1, 26)], fill=H("5a2a1a"))
    d.polygon([(6, 3), (10, 3), (8, 25), (4, 25)], fill=H("7a3a24"))
    d.rectangle([3, 2, 22, 4], fill=GOLD)
    d.rectangle([1, 23, 24, 26], fill=GOLD_DARK)
    d.ellipse([10, 11, 15, 16], fill=GOLD)
    d.point((12, 13), fill=H("c23b3b"))
    return ms.outline_mini(img)


def track():
    """195x100 race track: four dirt lanes, rails, the gate on the left and a chequered finish."""
    w, h = 195, 100
    img = Image.new("RGBA", (w, h), H("1b1420"))
    ms.rng.seed(55)
    for lane in range(4):
        y0 = 2 + lane * 24
        for y in range(y0, y0 + 22):
            for x in range(w):
                c = H("6a4a30") if (lane % 2 == 0) else H("634529")
                n = ms.rng.random()
                if n < 0.08:
                    c = ms.shade(c, -0.15)
                elif n < 0.12:
                    c = ms.shade(c, 0.12)
                ms.put(img, x, y, c)
        # hoof-churned middle line
        for x in range(0, w, 3):
            ms.put(img, x, y0 + 15, ms.shade(H("6a4a30"), -0.22))
        ms.rect(img, 0, y0 + 22, w, y0 + 24, H("d8cfbf"))
        for x in range(0, w, 6):
            ms.put(img, x, y0 + 23, H("8a8070"))
    ms.rect(img, 0, 0, w, 2, H("d8cfbf"))
    # starting gate
    ms.rect(img, 8, 0, 11, h, H("4a3220"))
    for y in range(0, h, 4):
        ms.put(img, 9, y, GOLD_DARK)
    # finish line
    for y in range(2, h - 2):
        for x in range(176, 182):
            c = H("efe6cf") if ((x - 176) // 2 + (y // 2)) % 2 == 0 else H("1b1420")
            ms.put(img, x, y, c)
    return img


def slot_cabinet():
    """160x100 slot machine face: three reel windows behind glass, gold trim, a lever."""
    w, h = 160, 100
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([4, 2, 147, 97], radius=8, fill=H("2e1b3a"))
    d.rounded_rectangle([6, 4, 145, 95], radius=7, fill=H("44285a"))
    d.rounded_rectangle([6, 4, 145, 12], radius=4, fill=H("5a3674"))
    d.rounded_rectangle([12, 18, 139, 78], radius=4, fill=GOLD_DARK)
    d.rounded_rectangle([14, 20, 137, 76], radius=3, fill=H("120d14"))
    for i in range(3):
        x0 = 18 + i * 40
        d.rectangle([x0, 22, x0 + 35, 74], fill=H("e8dfcc"))
        d.rectangle([x0, 22, x0 + 35, 26], fill=H("bdb3a0"))
        d.rectangle([x0, 70, x0 + 35, 74], fill=H("bdb3a0"))
    # payline marks
    d.polygon([(10, 45), (14, 48), (10, 51)], fill=H("e2553a"))
    d.polygon([(141, 45), (137, 48), (141, 51)], fill=H("e2553a"))
    # lights along the top
    for x in range(14, 140, 10):
        d.rectangle([x, 7, x + 2, 9], fill=H("f0c66e") if (x // 10) % 2 else H("e2553a"))
    # coin tray
    d.rounded_rectangle([40, 84, 111, 92], radius=3, fill=H("1b1420"))
    d.rectangle([44, 86, 107, 87], fill=GOLD_DARK)
    # lever
    d.rectangle([148, 40, 152, 60], fill=H("4a4a55"))
    d.line([150, 40, 155, 14], fill=H("8a8a96"), width=2)
    d.ellipse([151, 8, 159, 16], fill=H("e2553a"))
    d.point((154, 10), fill=H("ffb3a0"))
    return img


def scratch_cover():
    """30x26 silver scratch coating with a soft diagonal sheen."""
    img = Image.new("RGBA", (30, 26), H("9a9aa8"))
    for y in range(26):
        for x in range(30):
            c = H("a8a8b6") if (x + y) % 7 < 3 else H("9a9aa8")
            if (x * 3 + y * 5) % 17 == 0:
                c = H("c8c8d4")
            img.putpixel((x, y), c)
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, 29, 25], outline=H("6e6e7c"))
    # a small soul flame stamp in the middle
    d.polygon([(15, 7), (19, 14), (15, 18), (11, 14)], fill=H("7e7e8e"))
    d.point((15, 12), fill=H("c8c8d4"))
    return img


def scratch_ticket():
    """150x84 ticket: dark red card, gold frame, a lighter panel for the six cells."""
    w, h = 150, 84
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([0, 0, w - 1, h - 1], radius=6, fill=H("5a151b"))
    d.rounded_rectangle([2, 2, w - 3, h - 3], radius=5, outline=GOLD)
    d.rounded_rectangle([4, 4, w - 5, h - 5], radius=4, outline=GOLD_DARK)
    d.rectangle([10, 18, w - 11, h - 9], fill=H("e8dfcc"))
    d.rectangle([10, 18, w - 11, 19], fill=H("bdb3a0"))
    # perforated stub edge
    for y in range(6, h - 6, 4):
        d.point((w - 7, y), fill=H("2a0a0e"))
    return img


def backdrop():
    """320x180 game-room wall behind the boards: plum bricks, velvet drapes, a dark counter."""
    saved = (ms.BRICK, ms.BRICK_MORTAR)
    ms.BRICK = [H("3f2e40"), H("3a2a3b"), H("453246"), H("352737")]
    ms.BRICK_MORTAR = H("1c1420")
    ms.rng.seed(23)
    img = Image.new("RGBA", (320, 180), H("120d14"))
    ms.brick_wall(img, 0, 0, 320, 150, dark=-0.1)
    for x0 in (0, 296):
        for x in range(x0, x0 + 24):
            for y in range(0, 150):
                fold = (x - x0) % 6
                c = H("6a1f3c") if fold < 3 else H("4e1630")
                if fold == 0:
                    c = H("3e1026")
                ms.put(img, x, y, c)
        ms.rect(img, x0, 0, x0 + 24, 3, GOLD_DARK)
    ms.rect(img, 0, 0, 320, 4, H("1c1420"))
    ms.rect(img, 0, 150, 320, 180, ms.WOOD_DARK)
    ms.rect(img, 0, 150, 320, 152, ms.WOOD_LIGHT)
    for x in range(0, 320, 10):
        ms.rect(img, x, 153, x + 1, 180, ms.shade(ms.WOOD_DARK, -0.2))
    (ms.BRICK, ms.BRICK_MORTAR) = saved
    return img


def main():
    floor_bg()
    ms.save(booth_race(), "booth_race")
    ms.save(booth_slots(), "booth_slots")
    ms.save(booth_dice(), "booth_dice")
    ms.save(booth_lottery(), "booth_lottery")
    for i in range(4):
        save_rest(steed(i, 0), f"steed_{i}_0")
        save_rest(steed(i, 1), f"steed_{i}_1")
    for name in ("chip", "potion", "key", "crown", "eye"):
        save_rest(symbol(name), f"sym_{name}")
    for face in range(1, 7):
        save_rest(die(face), f"die_{face}")
    save_rest(dice_cup(), "dice_cup")
    save_rest(track(), "track")
    save_rest(slot_cabinet(), "slot_cabinet")
    save_rest(scratch_cover(), "scratch_cover")
    save_rest(scratch_ticket(), "scratch_ticket")
    save_rest(backdrop(), "backdrop")
    print("floor 5 art written")


if __name__ == "__main__":
    main()
