"""Draw floor 6's new pixel art (hold'em with a face-down flop card, the torture chamber)
without touching other files.

Writes only:
  assets/sprites/floor6_bg.png, orc_0/1.png, gnoll_0/1.png   (2D floor, 1 px = 1 game px)
  assets/table/orc_<expr>.png, gnoll_<expr>.png              (table portraits, 64x64)
The portraits are stand-ins (the 2D sprite blown up); the 3D table shows the stand-in bodies
from src/table/placeholder_monsters_f6.gd until the Tripo models arrive.
Style: NOT cute. Dark fantasy, sly or sinister faces, rough shapes (like the goblin, rat, mimic, imp).
Re-run after changing a drawing:  python3 tools/make_floor6_art.py
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import make_sprites as ms  # noqa: E402
from make_floor3_art import portrait, EXPRESSIONS  # noqa: E402

TABLE = Path(__file__).resolve().parent.parent / "assets" / "table"


def mini_orc(touch=False):
    """Floor-6 orc torturer: hunched grey-green brute, heavy brow, two tusks, stained leather apron.
    touch=True: the right hand fiddles with the apron knot (his honest habit)."""
    img = Image.new("RGBA", (22, 24), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    skin, skin_dark = ms.hexc("6f8450"), ms.hexc("4a5a36")
    apron, apron_dark = ms.hexc("4a3022"), ms.hexc("2e1c14")
    tusk, eye, iron = ms.hexc("e6dcc0"), ms.hexc("e0b02a"), ms.hexc("6a6a76")
    scar, hair = ms.hexc("9a4a40"), ms.hexc("1e1618")
    # hunched shoulders and thick arms
    d.ellipse([1, 9, 20, 22], fill=skin_dark)
    d.rectangle([2, 12, 4, 20], fill=skin)
    d.rectangle([17, 12, 19, 20], fill=skin)
    # apron over the belly, belt and a hook
    d.rectangle([6, 12, 15, 23], fill=apron)
    d.rectangle([6, 12, 6, 23], fill=apron_dark)
    d.rectangle([6, 15, 15, 15], fill=iron)
    d.point((13, 17), fill=iron)
    d.point((13, 18), fill=iron)
    d.rectangle([9, 18, 11, 19], fill=apron_dark)   # the knot
    # head sunk between the shoulders: bald, topknot, heavy brow
    d.ellipse([5, 1, 16, 12], fill=skin)
    d.rectangle([9, 0, 12, 1], fill=hair)
    d.rectangle([6, 5, 15, 6], fill=skin_dark)      # brow
    d.point((8, 7), fill=eye)
    d.point((13, 7), fill=eye)
    d.rectangle([7, 10, 14, 11], fill=skin_dark)    # jaw
    d.point((7, 9), fill=tusk)
    d.point((7, 8), fill=tusk)
    d.point((14, 9), fill=tusk)
    d.point((14, 8), fill=tusk)
    d.line([9, 3, 10, 5], fill=scar)                # old scar
    if touch:
        d.rectangle([9, 17, 12, 20], fill=skin)     # fist at the knot
        d.rectangle([12, 14, 13, 17], fill=skin)
    return ms.outline_mini(img)


def mini_gnoll(lick=False):
    """Floor-6 gnoll debt collector: hunched hyena-man, mottled grey-tan fur, black muzzle,
    spiked iron collar, a long sneering snout. lick=True: tongue out over the fangs (his honest habit)."""
    img = Image.new("RGBA", (22, 24), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    fur, fur_dark = ms.hexc("94835e"), ms.hexc("5e5038")
    mane, spot = ms.hexc("231c1a"), ms.hexc("3a2e26")
    vest, iron = ms.hexc("5a2024"), ms.hexc("7a7a86")
    fang, eye, mouth = ms.hexc("eee6d2"), ms.hexc("f0c020"), ms.hexc("1e0e12")
    # hunched torso, torn red vest, long arms
    d.ellipse([2, 12, 19, 23], fill=fur_dark)
    d.rectangle([7, 14, 14, 23], fill=vest)
    d.rectangle([2, 14, 4, 23], fill=fur)
    d.rectangle([17, 14, 19, 23], fill=fur)
    d.point((9, 17), fill=spot)
    d.point((12, 20), fill=spot)
    d.point((3, 17), fill=spot)
    # jagged mane down the skull and pointed, notched ears
    d.polygon([(8, 4), (9, 0), (11, 3), (12, 0), (13, 4)], fill=mane)
    d.polygon([(4, 7), (3, 0), (8, 4)], fill=fur_dark)
    d.polygon([(17, 7), (18, 0), (13, 4)], fill=fur_dark)
    d.point((4, 2), fill=mane)
    # narrow skull, long snout with a black muzzle
    d.ellipse([6, 3, 15, 10], fill=fur)
    d.polygon([(7, 8), (14, 8), (13, 14), (8, 14)], fill=fur)
    d.polygon([(8, 10), (13, 10), (12, 14), (9, 14)], fill=mane)
    d.rectangle([7, 4, 8, 4], fill=spot)
    d.rectangle([12, 4, 13, 5], fill=spot)
    # narrow slanted eyes under a heavy brow
    d.line([7, 6, 9, 7], fill=mane)
    d.line([14, 6, 12, 7], fill=mane)
    d.point((8, 7), fill=eye)
    d.point((13, 7), fill=eye)
    d.rectangle([10, 8, 11, 9], fill=mane)          # nose
    # sneer: a crooked mouth with a few long fangs
    d.rectangle([8, 12, 13, 12], fill=mouth)
    for x in (8, 10, 13):
        d.point((x, 11), fill=fang)
    d.point((9, 13), fill=fang)
    d.point((12, 13), fill=fang)
    if lick:
        d.rectangle([10, 13, 11, 15], fill=ms.hexc("c8505a"))
    # spiked iron collar
    d.rectangle([6, 15, 15, 16], fill=iron)
    for x in (6, 9, 12, 15):
        d.point((x, 14), fill=ms.hexc("c8c8d4"))
    return ms.outline_mini(img)


def main():
    ms.background("floor6_bg")
    ms.save(mini_orc(), "orc_0")
    ms.save(mini_orc(True), "orc_1")
    ms.save(mini_gnoll(), "gnoll_0")
    ms.save(mini_gnoll(True), "gnoll_1")
    for art, mini in (("orc", mini_orc()), ("gnoll", mini_gnoll())):
        for expr in EXPRESSIONS:
            portrait(mini).save(TABLE / f"{art}_{expr}.png")
    print("floor 6 art written")


if __name__ == "__main__":
    main()
