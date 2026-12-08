"""Draw floor 3's new pixel art (blackjack, the guards' barracks) without touching other files.

Writes only:
  assets/sprites/floor3_bg.png, armor_0/1.png, cerberus_0/1.png   (2D floor, 1 px = 1 game px)
  assets/table/armor_<expr>.png, cerberus_<expr>.png               (table portraits, 64x64)
The table portraits are stand-ins (the 2D sprite blown up) until the Tripo models arrive;
the 3D table shows the stand-in bodies from src/table/placeholder_monsters.gd instead.
Re-run after changing a drawing:  python3 tools/make_floor3_art.py
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import make_sprites as ms  # noqa: E402

TABLE = Path(__file__).resolve().parent.parent / "assets" / "table"
EXPRESSIONS = ["idle", "blink", "look", "smug", "angry", "worried", "tap"]


def mini_armor(hop=False):
    """Floor-3 living armor: a big round helmet with a glowing visor on a small steel body."""
    img = Image.new("RGBA", (16, 20), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    steel, steel_dark, red, soul = ms.hexc("9aa2b4"), ms.hexc("5c6272"), ms.hexc("8e1f24"), ms.hexc("7fd8ff")
    lift = -2 if hop else 0
    # body, tabard, arms, boots
    d.rectangle([4, 11, 11, 16], fill=steel)
    d.rectangle([6, 12, 9, 16], fill=red)
    d.rectangle([2, 11, 3, 14], fill=steel_dark)
    d.rectangle([12, 11, 13, 14], fill=steel_dark)
    d.rectangle([4, 17, 6, 19], fill=steel_dark)
    d.rectangle([9, 17, 11, 19], fill=steel_dark)
    if hop:
        d.rectangle([6, 9, 9, 10], fill=soul)
    # helmet with visor slit, eyes and a red crest
    d.rectangle([3, 3 + lift, 12, 10 + lift], fill=steel)
    d.rectangle([4, 2 + lift, 11, 2 + lift], fill=steel)
    d.rectangle([7, 0 + lift, 8, 1 + lift], fill=red)
    d.rectangle([4, 6 + lift, 11, 7 + lift], fill=steel_dark)
    d.point((6, 6 + lift), fill=soul)
    d.point((9, 6 + lift), fill=soul)
    d.rectangle([3, 10 + lift, 12, 10 + lift], fill=steel_dark)
    return ms.outline_mini(img)


def mini_cerberus(wag=False):
    """Floor-3 cerberus pup: three round puppy heads on one small dark body, ember eyes."""
    img = Image.new("RGBA", (20, 18), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    fur, fur_light, ember, collar = ms.hexc("3d3540"), ms.hexc("6a5c66"), ms.hexc("ff9a3a"), ms.hexc("a8242a")
    # tail with an ember tip
    tip = (18, 7) if wag else (18, 10)
    d.line([14, 14, tip[0], tip[1]], fill=fur)
    d.point(tip, fill=ember)
    # body and paws
    d.ellipse([5, 9, 14, 17], fill=fur)
    d.rectangle([8, 12, 11, 16], fill=fur_light)
    d.rectangle([6, 16, 8, 17], fill=fur_light)
    d.rectangle([11, 16, 13, 17], fill=fur_light)
    d.rectangle([6, 9, 13, 9], fill=collar)
    # three heads: side ones lower and smaller
    for cx, cy, r in ((4, 7, 3), (15, 7, 3), (9, 4, 4)):
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=fur)
        d.point((cx - r + 1, cy - r), fill=fur)
        d.point((cx + r - 1, cy - r), fill=fur)
        d.point((cx - 1, cy), fill=ember)
        d.point((cx + 1, cy), fill=ember)
        d.point((cx, cy + 2), fill=fur_light)
    return ms.outline_mini(img)


def portrait(mini):
    """64x64 stand-in portrait: the mini sprite scaled up, standing at the bottom."""
    img = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    big = mini.resize((mini.width * 3, mini.height * 3), Image.NEAREST)
    img.paste(big, ((64 - big.width) // 2, 64 - big.height), big)
    return img


def main():
    ms.background("floor3_bg")
    ms.save(mini_armor(), "armor_0")
    ms.save(mini_armor(True), "armor_1")
    ms.save(mini_cerberus(), "cerberus_0")
    ms.save(mini_cerberus(True), "cerberus_1")
    for art, mini in (("armor", mini_armor()), ("cerberus", mini_cerberus())):
        for expr in EXPRESSIONS:
            portrait(mini).save(TABLE / f"{art}_{expr}.png")
    print("floor 3 art written")


if __name__ == "__main__":
    main()
