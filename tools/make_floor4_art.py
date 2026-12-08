"""Draw floor 4's new pixel art (liar's dice, the forbidden archive) without touching other files.

Writes only:
  assets/sprites/floor4_bg.png, arachne_0/1.png, gargoyle_0/1.png   (2D floor, 1 px = 1 game px)
  assets/table/arachne_<expr>.png, gargoyle_<expr>.png              (table portraits, 64x64)
  assets/table/dice/die_1..6.png, die_hidden.png                    (dice faces, 32x32)
The table portraits are stand-ins (the 2D sprite blown up) until the Tripo models arrive;
the 3D table shows the stand-in bodies from src/table/placeholder_monsters.gd instead.
Re-run after changing a drawing:  python3 tools/make_floor4_art.py
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import make_sprites as ms  # noqa: E402
from make_floor3_art import portrait, EXPRESSIONS  # noqa: E402

TABLE = Path(__file__).resolve().parent.parent / "assets" / "table"
DICE = TABLE / "dice"


def mini_arachne(push=False):
    """Floor-4 arachne librarian: a big head with hair buns and gold glasses, spider legs behind."""
    img = Image.new("RGBA", (20, 20), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    shell, stripe, skin = ms.hexc("4c3358"), ms.hexc("9a6ac0"), ms.hexc("e2d4ea")
    hair, robe, gold, ink = ms.hexc("6a4c8e"), ms.hexc("2e3654"), ms.hexc("e8b84e"), ms.hexc("1b1420")
    # spider legs arching up behind, two per side
    for x0, x1, x2 in ((5, 1, 0), (6, 2, 1)):
        d.line([x0, 12, x1, 6, x2, 13], fill=shell)
        d.line([19 - x0, 12, 19 - x1, 6, 19 - x2, 13], fill=shell)
    d.point((1, 6), fill=stripe)
    d.point((18, 6), fill=stripe)
    # robe body and striped abdomen peeking out
    d.ellipse([5, 13, 14, 19], fill=shell)
    d.rectangle([6, 15, 13, 15], fill=stripe)
    d.rectangle([7, 11, 12, 17], fill=robe)
    d.point((9, 12), fill=gold)
    # head, buns, fringe
    d.ellipse([4, 2, 15, 12], fill=skin)
    d.ellipse([3, 0, 7, 4], fill=hair)
    d.ellipse([12, 0, 16, 4], fill=hair)
    d.rectangle([5, 2, 14, 4], fill=hair)
    lift = -1 if push else 0
    # glasses and eyes
    d.rectangle([6, 6 + lift, 8, 8 + lift], outline=gold)
    d.rectangle([11, 6 + lift, 13, 8 + lift], outline=gold)
    d.point((9, 7 + lift), fill=gold)
    d.point((10, 7 + lift), fill=gold)
    d.point((7, 7), fill=ink)
    d.point((12, 7), fill=ink)
    d.point((9, 10), fill=ink)
    if push:
        d.line([14, 12, 13, 8], fill=skin)
    return ms.outline_mini(img)


def mini_gargoyle(flap=False):
    """Floor-4 gargoyle: a chubby grey stone imp-of-the-roof with stubby wings and amber eyes."""
    img = Image.new("RGBA", (20, 19), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    stone, dark, amber, fang = ms.hexc("8a8e96"), ms.hexc("5a5e68"), ms.hexc("ffb030"), ms.hexc("eeeae0")
    up = -3 if flap else 0
    # wings
    d.polygon([(6, 9), (0, 3 + up), (1, 11), (5, 12)], fill=dark)
    d.polygon([(13, 9), (19, 3 + up), (18, 11), (14, 12)], fill=dark)
    # crouching body and feet
    d.ellipse([5, 9, 14, 18], fill=stone)
    d.rectangle([8, 12, 11, 16], fill=dark)
    d.rectangle([5, 17, 7, 18], fill=dark)
    d.rectangle([12, 17, 14, 18], fill=dark)
    # head with horns and ears
    d.polygon([(6, 3), (5, 0), (8, 2)], fill=dark)
    d.polygon([(13, 3), (14, 0), (11, 2)], fill=dark)
    d.ellipse([4, 1, 15, 11], fill=stone)
    d.point((3, 5), fill=stone)
    d.point((16, 5), fill=stone)
    d.point((7, 5), fill=amber)
    d.point((12, 5), fill=amber)
    d.rectangle([7, 8, 12, 8], fill=ms.hexc("2a2026"))
    d.point((7, 9), fill=fang)
    d.point((12, 9), fill=fang)
    return ms.outline_mini(img)


PIPS = {
    1: [(1, 1)],
    2: [(0, 0), (2, 2)],
    3: [(0, 0), (1, 1), (2, 2)],
    4: [(0, 0), (2, 0), (0, 2), (2, 2)],
    5: [(0, 0), (2, 0), (1, 1), (0, 2), (2, 2)],
    6: [(0, 0), (2, 0), (0, 1), (2, 1), (0, 2), (2, 2)],
}


def die(face):
    """32x32 bone-white die with a dark outline; the wild one has one big red pip."""
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    ivory, shadow, edge = ms.hexc("efe6d2"), ms.hexc("c9bc9f"), ms.OUTLINE
    d.rounded_rectangle([1, 1, 30, 30], radius=5, fill=edge)
    d.rounded_rectangle([2, 2, 29, 29], radius=4, fill=shadow)
    d.rounded_rectangle([2, 2, 29, 26], radius=4, fill=ivory)
    if face == 1:
        d.ellipse([11, 10, 20, 19], fill=ms.hexc("c42a32"))
        d.point((13, 12), fill=ms.hexc("f07a7a"))
        return img
    for gx, gy in PIPS[face]:
        cx, cy = 9 + gx * 7, 8 + gy * 7
        d.rectangle([cx - 2, cy - 2, cx + 2, cy + 2], fill=ms.hexc("2a2030"))
    return img


def die_hidden():
    """A die nobody can see: the dark leather of the cup with a faint question mark."""
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([1, 1, 30, 30], radius=5, fill=ms.OUTLINE)
    d.rounded_rectangle([2, 2, 29, 29], radius=4, fill=ms.hexc("4a2a2a"))
    d.rounded_rectangle([2, 2, 29, 26], radius=4, fill=ms.hexc("6a3a34"))
    q = ms.hexc("a8786a")
    d.rectangle([12, 8, 19, 9], fill=q)
    d.rectangle([18, 9, 19, 14], fill=q)
    d.rectangle([15, 14, 18, 15], fill=q)
    d.rectangle([15, 16, 16, 18], fill=q)
    d.rectangle([15, 21, 16, 22], fill=q)
    return img


def main():
    ms.background("floor4_bg")
    ms.save(mini_arachne(), "arachne_0")
    ms.save(mini_arachne(True), "arachne_1")
    ms.save(mini_gargoyle(), "gargoyle_0")
    ms.save(mini_gargoyle(True), "gargoyle_1")
    for art, mini in (("arachne", mini_arachne()), ("gargoyle", mini_gargoyle())):
        for expr in EXPRESSIONS:
            portrait(mini).save(TABLE / f"{art}_{expr}.png")
    DICE.mkdir(parents=True, exist_ok=True)
    for face in range(1, 7):
        die(face).save(DICE / f"die_{face}.png")
    die_hidden().save(DICE / "die_hidden.png")
    print("floor 4 art written")


if __name__ == "__main__":
    main()
