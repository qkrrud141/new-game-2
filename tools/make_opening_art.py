"""Draw the six opening-story scenes (placeholder pixel art) without touching other files.

Writes only assets/opening/scene_1.png .. scene_6.png, 320x180 each (the game shows them 4x with
nearest-neighbour filtering, like the floor backgrounds). Everything is drawn from code with
the same palette and the hero / monster sprites the game already uses.
  1 burning village   2 gambling den   3 the goddess's light   4 the demon castle gate
  5 a monster pushes chips instead of a sword   6 the hero's grin
Re-run after changing a drawing:  python3 tools/make_opening_art.py
"""
import math
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import make_sprites as ms  # noqa: E402

OUT = Path(__file__).resolve().parent.parent / "assets" / "opening"
W, H = 320, 180
hexc = ms.hexc
INK = ms.OUTLINE

BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0


# ------------------------------------------------------------------ helpers

def canvas():
    return Image.new("RGBA", (W, H), (0, 0, 0, 255))


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3)) + (255,)


def gradient(img, y0, y1, top, bottom, steps=7):
    """Vertical gradient in a few dithered bands, so it reads as pixel art."""
    px = img.load()
    for y in range(max(0, y0), min(H, y1)):
        t = (y - y0) / max(1, y1 - y0 - 1)
        band = t * steps
        base = int(band)
        frac = band - base
        for x in range(W):
            level = base + (1 if frac > BAYER[y % 4][x % 4] else 0)
            px[x, y] = lerp(top, bottom, min(1.0, level / steps))


def glow(img, cx, cy, radius, color, strength=0.8, squash=1.0, bands=5):
    """Additive soft light, quantised to a few steps (pixel-art friendly, dithered)."""
    arr = np.array(img).astype(np.float32)
    ys, xs = np.mgrid[0:H, 0:W]
    dist = np.sqrt((xs - cx) ** 2 + ((ys - cy) / squash) ** 2) / radius
    k = np.clip(1.0 - dist, 0, 1) ** 1.6 * strength
    dith = BAYER[ys % 4, xs % 4]
    k = np.floor(k * bands + dith) / bands
    k = np.clip(k, 0, 1)
    for c in range(3):
        arr[..., c] = arr[..., c] + (color[c] - arr[..., c]) * k * 0.0 + color[c] * k * 0.55
    img.paste(Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8)))


def blit(img, sprite, x, y, scale=1, flip=False, tint=None):
    if flip:
        sprite = sprite.transpose(Image.FLIP_LEFT_RIGHT)
    if scale != 1:
        sprite = sprite.resize((sprite.width * scale, sprite.height * scale), Image.NEAREST)
    if tint is not None:
        arr = np.array(sprite).astype(np.float32)
        arr[..., :3] *= np.array(tint)
        sprite = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8))
    img.alpha_composite(sprite, (int(x), int(y)))


def dim(img, factor, color=None):
    arr = np.array(img).astype(np.float32)
    arr[..., :3] *= factor
    if color:
        arr[..., :3] += np.array(color[:3]) * (1 - factor) * 0.3
    img.paste(Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8)))


def vignette(img, strength=0.55):
    arr = np.array(img).astype(np.float32)
    ys, xs = np.mgrid[0:H, 0:W]
    d = np.sqrt(((xs - W / 2) / (W / 2)) ** 2 + ((ys - H / 2) / (H / 2)) ** 2) / 1.42
    k = 1.0 - np.clip(d, 0, 1) ** 2.2 * strength
    k = np.floor(k * 10 + BAYER[ys % 4, xs % 4]) / 10
    arr[..., :3] *= k[..., None]
    img.paste(Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8)))


def sprite(rows, pal):
    return ms.ascii_sprite(rows, pal)


def hero(kind="down"):
    rows = {"down": ms.PLAYER_DOWN, "up": ms.PLAYER_UP, "side": ms.PLAYER_SIDE}[kind]
    return sprite(rows, ms.PLAYER_PAL)


def flame(d, cx, base, h, w, rng, outer=("e0602a", "f7b13c", "fff3c4")):
    """Jagged three-layer flame standing on (cx, base)."""
    for layer, color in enumerate(outer):
        hh = h * (1 - layer * 0.28)
        ww = w * (1 - layer * 0.33)
        pts = [(cx - ww, base)]
        n = 4
        for i in range(n + 1):
            fx = cx - ww + 2 * ww * i / n
            tip = hh * (1.0 if i in (n // 2,) else rng.uniform(0.45, 0.8))
            pts.append((fx, base - tip))
            if i < n:
                pts.append((fx + ww / n, base - tip * 0.5))
        pts.append((cx + ww, base))
        d.polygon(pts, fill=hexc(color))


def plank_wall(d, x0, y0, x1, y1, base, rng):
    d.rectangle([x0, y0, x1, y1], fill=base)
    x = x0
    while x < x1:
        w = rng.randint(14, 22)
        shade = ms.shade(base, rng.uniform(-0.12, 0.1))
        d.rectangle([x, y0, min(x + w - 2, x1), y1], fill=shade)
        d.line([x + w - 1, y0, x + w - 1, y1], fill=ms.shade(base, -0.4))
        for _ in range(3):
            gy = rng.randint(y0, y1)
            d.line([x + 2, gy, x + 2 + rng.randint(2, 5), gy], fill=ms.shade(shade, -0.18))
        x += w


def embers(img, rng, count, color_a="f7b13c", color_b="e0602a", box=(0, 0, W, H)):
    px = img.load()
    for _ in range(count):
        x, y = rng.randint(box[0], box[2] - 1), rng.randint(box[1], box[3] - 1)
        px[x, y] = hexc(color_a if rng.random() < 0.5 else color_b)


def star4(d, cx, cy, r, color):
    d.line([cx - r, cy, cx + r, cy], fill=color)
    d.line([cx, cy - r, cx, cy + r], fill=color)
    d.point((cx, cy), fill=hexc("ffffff"))
    d.point((cx - r // 2, cy - r // 2), fill=color)
    d.point((cx + r // 2, cy + r // 2), fill=color)


# ------------------------------------------------------------------ 1. burning village

def house(d, x, base, w, h, roof_h, wall, roof, ruined=False):
    d.rectangle([x, base - h, x + w, base], fill=wall)
    if ruined:
        d.polygon([(x - 1, base - h), (x + w * 0.35, base - h - roof_h * 0.7), (x + w * 0.55, base - h - roof_h * 0.25),
                   (x + w + 1, base - h)], fill=roof)
    else:
        d.polygon([(x - 2, base - h), (x + w / 2, base - h - roof_h), (x + w + 2, base - h)], fill=roof)


def scene1():
    rng = random.Random(11)
    img = canvas()
    gradient(img, 0, 118, hexc("120d1e"), hexc("8a2f26"), 9)
    d = ImageDraw.Draw(img)
    for _ in range(26):
        d.point((rng.randint(0, W - 1), rng.randint(0, 50)), fill=hexc("a89f8e"))
    # far hills
    far = hexc("2a1620")
    d.polygon([(0, 112), (40, 98), (90, 108), (150, 96), (210, 106), (270, 94), (320, 104), (320, 124), (0, 124)], fill=far)
    # smoke columns, drawn as stacked blobs in dark violet
    for sx, sh in ((70, 85), (186, 100), (262, 78)):
        for i in range(8):
            r = 7 + i * 2
            cy = 104 - i * (sh / 8)
            c = ms.shade(hexc("2c2030"), 0.1 * (i % 3) - 0.1)
            d.ellipse([sx + math.sin(i) * 6 - r, cy - r * 0.7, sx + math.sin(i) * 6 + r, cy + r * 0.7], fill=c)
    # village: dark houses, some burning
    wall, roof = hexc("1e1520"), hexc("150f19")
    specs = [(12, 38, 22, 16, True), (48, 30, 20, 14, False), (84, 40, 26, 18, True),
             (212, 36, 24, 15, True), (252, 28, 22, 14, False), (284, 40, 24, 17, True)]
    base = 128
    for x, w, h, rh, ruined in specs:
        house(d, x, base, w, h, rh, wall, roof, ruined)
    glows = []
    for x, w, h, rh, ruined in specs:
        if ruined:
            fx = x + w / 2
            flame(d, fx, base - h + 2, rh + 14, w * 0.38, rng)
            flame(d, x + 5, base - h + 4, rh + 4, 5, rng)
            glows.append((fx, base - h - 4))
            d.rectangle([x + w * 0.35, base - h * 0.7, x + w * 0.35 + 3, base - h * 0.7 + 4], fill=hexc("f7b13c"))
        else:
            d.rectangle([x + 4, base - h * 0.7, x + 7, base - h * 0.7 + 4], fill=hexc("3a2430"))
    # a burnt tower in the middle distance
    d.rectangle([130, 70, 150, 128], fill=wall)
    d.polygon([(128, 70), (140, 56), (152, 70)], fill=roof)
    flame(d, 140, 62, 24, 8, rng)
    glows.append((140, 58))
    for gx, gy in glows:
        glow(img, gx, gy, 44, (255, 150, 60), 0.9, 0.9)
    d = ImageDraw.Draw(img)
    # ground, road and rubble
    d.rectangle([0, 128, W, H], fill=hexc("1b1318"))
    d.polygon([(110, 128), (210, 128), (300, H), (30, H)], fill=hexc("2c1f22"))
    for _ in range(70):
        x, y = rng.randint(0, W - 1), rng.randint(130, H - 1)
        d.point((x, y), fill=hexc("3a2a2c") if rng.random() < 0.6 else hexc("120d12"))
    for x, y in ((50, 150), (258, 156), (22, 168), (290, 142)):
        d.rectangle([x, y, x + 8, y + 3], fill=hexc("120d12"))
        d.line([x + 1, y - 4, x + 5, y - 7], fill=hexc("120d12"))
    glow(img, 160, 138, 130, (255, 120, 50), 0.35, 0.35)
    d = ImageDraw.Draw(img)
    # fence posts, broken
    for x in (96, 106, 222, 234):
        d.rectangle([x, 133, x + 2, 145], fill=hexc("120d12"))
    # hero from behind, looking at the fire
    blit(img, hero("up"), 148, 120, 2, tint=(1.0, 0.82, 0.74))
    embers(img, rng, 90, box=(0, 20, W, 140))
    vignette(img, 0.5)
    return img


# ------------------------------------------------------------------ 2. gambling den

def den_background(img, rng, dark=1.0):
    d = ImageDraw.Draw(img)
    plank_wall(d, 0, 0, W, 112, hexc("3a2a22"), rng)
    d.rectangle([0, 100, W, 112], fill=hexc("2a1d18"))
    # floor boards
    d.rectangle([0, 113, W, H], fill=hexc("4a3220"))
    for y in range(113, H, 9):
        d.line([0, y, W, y], fill=hexc("2e1f14"))
    for x in range(0, W, 26):
        d.line([x + (y_off := (x // 26 % 2) * 12), 113, x + y_off, H], fill=hexc("3a2818"))
    return d


def table_top(d, cx, cy, rx, ry, top, rim, leg):
    d.rectangle([cx - rx + 8, cy + ry - 2, cx - rx + 14, cy + ry + 36], fill=leg)
    d.rectangle([cx + rx - 14, cy + ry - 2, cx + rx - 8, cy + ry + 36], fill=leg)
    d.ellipse([cx - rx, cy - ry + 5, cx + rx, cy + ry + 5], fill=rim)
    d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=top)
    d.ellipse([cx - rx + 6, cy - ry + 3, cx + rx - 6, cy + ry - 3], outline=ms.shade(top, 0.12))


def card(d, x, y, face=True, tilt=0):
    pts = [(x, y), (x + 9, y + tilt), (x + 9, y + 12 + tilt), (x, y + 12)]
    d.polygon(pts, fill=hexc("efe6d2") if face else hexc("8e1f24"), outline=INK)
    if face:
        d.point((x + 2, y + 2), fill=hexc("c42a32"))
        d.point((x + 3, y + 3 + tilt // 2), fill=hexc("c42a32"))


def lamp(img, d, x, y, rng):
    d.line([x, 0, x, y - 8], fill=INK)
    d.polygon([(x - 9, y), (x - 4, y - 8), (x + 4, y - 8), (x + 9, y)], fill=hexc("5a3a24"), outline=INK)
    d.rectangle([x - 4, y, x + 4, y + 2], fill=hexc("f7b13c"))
    glow(img, x, y + 4, 120, (255, 190, 90), 0.8, 0.95)


def scene2():
    rng = random.Random(21)
    img = canvas()
    d = den_background(img, rng)
    dim(img, 0.7)
    d = ImageDraw.Draw(img)
    # a few other gamblers, only silhouettes
    for x, h in ((26, 26), (60, 22), (258, 24), (294, 27)):
        d.ellipse([x - 5, 74 - h * 0.5, x + 5, 84 - h * 0.5], fill=hexc("160f14"))
        d.rectangle([x - 8, 84 - h * 0.5, x + 8, 112], fill=hexc("160f14"))
    d.rectangle([4, 96, 86, 100], fill=hexc("2a1d18"))
    d.rectangle([232, 96, 316, 100], fill=hexc("2a1d18"))
    # barrels in the back
    for x in (118, 134):
        d.rectangle([x, 84, x + 12, 108], fill=hexc("4a3220"), outline=INK)
        d.line([x, 92, x + 12, 92], fill=hexc("2a1d18"))
        d.line([x, 100, x + 12, 100], fill=hexc("2a1d18"))
    lamp(img, d, 168, 28, rng)
    d = ImageDraw.Draw(img)
    # the hero slumps behind the table, the table hides his lap
    blit(img, hero("down"), 104, 84, 3, tint=(0.82, 0.78, 0.8))
    d.rectangle([100, 122, 112, 128], fill=INK)
    # the table, cards, dice, bottle, a lonely chip
    table_top(d, 176, 128, 76, 18, hexc("6b4a2f"), hexc("3a2818"), hexc("3a2818"))
    card(d, 150, 118, True, -1)
    card(d, 164, 122, False, 1)
    card(d, 190, 119, True, 2)
    d.rectangle([208, 122, 214, 128], fill=hexc("efe6d2"), outline=INK)
    d.point((210, 124), fill=hexc("2a2030"))
    d.rectangle([217, 125, 222, 130], fill=hexc("efe6d2"), outline=INK)
    d.point((219, 127), fill=hexc("2a2030"))
    d.rectangle([232, 108, 239, 132], fill=hexc("2e5a3a"), outline=INK)  # bottle
    d.rectangle([234, 100, 237, 108], fill=hexc("2e5a3a"), outline=INK)
    d.ellipse([128, 130, 142, 135], fill=hexc("d6a447"), outline=INK)  # lonely chip
    d.ellipse([128, 128, 142, 133], fill=hexc("f0c66e"), outline=INK)
    # empty bottle on the floor
    d.rectangle([34, 148, 48, 152], fill=hexc("2e5a3a"), outline=INK)
    d.rectangle([48, 149, 54, 151], fill=hexc("2e5a3a"), outline=INK)
    glow(img, 168, 124, 70, (255, 190, 90), 0.5, 0.6)
    vignette(img, 0.7)
    return img


# ------------------------------------------------------------------ 3. the goddess's light

def scene3():
    rng = random.Random(31)
    img = canvas()
    den_background(img, rng)
    dim(img, 0.38, hexc("2a3a6a"))
    d = ImageDraw.Draw(img)
    d.ellipse([88, 140, 232, 172], fill=hexc("130f1c"))
    # light column: layered translucent trapezoids, widening towards the floor
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer)
    for i, (half_top, half_bot, alpha) in enumerate(((10, 42, 40), (7, 30, 50), (4, 18, 70), (2, 9, 90))):
        ld.polygon([(160 - half_top, 0), (160 + half_top, 0), (160 + half_bot, 150), (160 - half_bot, 150)],
                   fill=(255, 244, 196, alpha))
    # ray wedges
    for dx in (-52, -30, 30, 54):
        ld.polygon([(160, 0), (160 + dx - 4, 150), (160 + dx + 4, 150)], fill=(255, 244, 196, 24))
    # dither the layer so the light stays pixel-crisp
    arr = np.array(layer)
    ys, xs = np.mgrid[0:H, 0:W]
    a = arr[..., 3] / 255.0
    arr[..., 3] = (np.floor(a * 4 + BAYER[ys % 4, xs % 4]) / 4 * 255).astype(np.uint8)
    img.alpha_composite(Image.fromarray(arr))
    glow(img, 160, 150, 80, (255, 240, 180), 0.9, 0.22)
    glow(img, 160, 4, 40, (255, 250, 220), 0.9, 1.0)
    d = ImageDraw.Draw(img)
    # pool of light on the floor
    d.ellipse([120, 144, 200, 160], outline=hexc("fff3c4"))
    d.ellipse([132, 148, 188, 157], outline=hexc("f0c66e"))
    # the hero looks up, a thin halo above
    blit(img, hero("down"), 148, 118, 2)
    d.ellipse([150, 112, 170, 118], outline=hexc("f0c66e"))
    d.ellipse([151, 113, 169, 117], outline=hexc("fff3c4"))
    # falling feathers and motes
    for _ in range(46):
        x = int(160 + rng.gauss(0, 34))
        y = rng.randint(6, 150)
        d.point((x, y), fill=hexc("fff3c4") if rng.random() < 0.6 else hexc("f0c66e"))
    for x, y in ((130, 60), (190, 82), (146, 104), (176, 40)):
        d.line([x, y, x + 3, y + 2], fill=hexc("efe6d2"))
        d.line([x + 1, y, x + 3, y + 1], fill=hexc("c9bc9f"))
    star4(d, 160, 6, 6, hexc("fff3c4"))
    vignette(img, 0.55)
    return img


# ------------------------------------------------------------------ 4. the castle gate

def scene4():
    rng = random.Random(41)
    img = canvas()
    gradient(img, 0, 128, hexc("0e0a1a"), hexc("4a2a5a"), 9)
    d = ImageDraw.Draw(img)
    for _ in range(40):
        d.point((rng.randint(0, W - 1), rng.randint(0, 70)), fill=hexc("a89f8e"))
    # a big pale moon behind the towers
    glow(img, 230, 40, 62, (170, 150, 220), 0.55, 1.0)
    d = ImageDraw.Draw(img)
    d.ellipse([214, 24, 246, 56], fill=hexc("e6dcc2"))
    d.ellipse([224, 30, 232, 38], fill=hexc("c9bc9f"))
    d.ellipse([234, 42, 240, 48], fill=hexc("c9bc9f"))
    # the castle: black walls, tall towers with pointed roofs
    wall = hexc("181020")
    d.rectangle([60, 84, 260, 140], fill=wall)
    for x0, x1, top, roof in ((48, 82, 50, 22), (112, 140, 62, 26), (180, 208, 56, 26), (236, 272, 46, 24), (140, 180, 36, 40)):
        d.rectangle([x0, top, x1, 140], fill=wall)
        d.polygon([(x0 - 3, top), ((x0 + x1) / 2, top - roof), (x1 + 3, top)], fill=hexc("120b19"))
        d.line([(x0 + x1) // 2, top - roof, (x0 + x1) // 2, top - roof - 7], fill=hexc("120b19"))
        d.polygon([((x0 + x1) // 2, top - roof - 7), ((x0 + x1) // 2 + 6, top - roof - 5), ((x0 + x1) // 2, top - roof - 3)],
                  fill=hexc("8e1f24"))
    # battlements
    for x in range(60, 260, 10):
        d.rectangle([x, 80, x + 5, 84], fill=wall)
    # glowing windows
    for x, y in ((58, 62), (62, 76), (120, 74), (128, 90), (188, 70), (196, 86), (244, 62), (258, 80),
                 (150, 52), (166, 52), (156, 70), (160, 90), (90, 100), (220, 102)):
        d.rectangle([x, y, x + 2, y + 4], fill=hexc("f7b13c") if rng.random() < 0.7 else hexc("e0602a"))
    # the gate, with a horned crest above
    d.rectangle([140, 104, 180, 140], fill=hexc("0c0710"))
    d.pieslice([140, 92, 180, 116], 180, 360, fill=hexc("0c0710"))
    d.rectangle([150, 108, 170, 140], fill=hexc("2a1620"))
    d.line([160, 108, 160, 140], fill=hexc("120b19"))
    for y in (116, 126):
        d.line([150, y, 170, y], fill=hexc("120b19"))
    d.point((156, 124), fill=hexc("f7b13c"))
    d.point((164, 124), fill=hexc("f7b13c"))
    d.polygon([(154, 98), (150, 90), (157, 95)], fill=hexc("d6a447"))
    d.polygon([(166, 98), (170, 90), (163, 95)], fill=hexc("d6a447"))
    d.ellipse([155, 94, 165, 104], fill=hexc("d6a447"))
    d.point((158, 98), fill=INK)
    d.point((162, 98), fill=INK)
    # ground and the road
    d.rectangle([0, 140, W, H], fill=hexc("150f1c"))
    d.polygon([(142, 140), (178, 140), (250, H), (70, H)], fill=hexc("2a2030"))
    for _ in range(60):
        x, y = rng.randint(0, W - 1), rng.randint(142, H - 1)
        d.point((x, y), fill=hexc("2c2434") if rng.random() < 0.5 else hexc("0f0a14"))
    for y, hw in ((150, 14), (162, 24), (176, 38)):
        d.line([160 - hw, y, 160 + hw, y], fill=hexc("1e1626"))
    # two torches at the gate
    for tx in (128, 192):
        d.rectangle([tx - 1, 118, tx + 1, 138], fill=hexc("4a3220"))
        flame(d, tx, 118, 9, 3, rng)
        glow(img, tx, 114, 38, (255, 150, 60), 0.8, 1.0)
        d = ImageDraw.Draw(img)
    # a boulder to hide behind; the hero crouches beside it, creeping in
    d.polygon([(60, 148), (66, 134), (82, 128), (98, 136), (102, 150)], fill=hexc("2c2434"), outline=INK)
    d.line([70, 138, 84, 134], fill=hexc("3e3646"))
    blit(img, hero("up"), 106, 120, 2, tint=(0.8, 0.8, 0.95))
    # fog across the ground
    for _ in range(30):
        x, y = rng.randint(0, W - 12), rng.randint(138, 175)
        d.line([x, y, x + rng.randint(6, 20), y], fill=hexc("2a2238"))
    vignette(img, 0.5)
    return img


# ------------------------------------------------------------------ 5. a monster pushes chips

def chip_stack(d, x, y, n, colors):
    for i in range(n):
        yy = y - i * 3
        c = colors[i % len(colors)]
        d.ellipse([x - 7, yy - 3, x + 7, yy + 3], fill=ms.shade(c, -0.35), outline=INK)
        d.rectangle([x - 7, yy - 3, x + 7, yy], fill=ms.shade(c, -0.35))
        d.ellipse([x - 7, yy - 6, x + 7, yy], fill=c, outline=INK)
        d.line([x - 3, yy - 3, x + 3, yy - 3], fill=hexc("efe6d2"))


def scene5():
    rng = random.Random(51)
    img = canvas()
    # a stone hall with a crimson banner and candle chandeliers
    gradient(img, 0, 110, hexc("2a2230"), hexc("3a3040"), 4)
    d = ImageDraw.Draw(img)
    for y in range(0, 110, 12):
        d.line([0, y, W, y], fill=hexc("231c28"))
        for x in range((y // 12 % 2) * 12, W, 24):
            d.line([x, y, x, y + 12], fill=hexc("231c28"))
    d.polygon([(110, 0), (160, 0), (160, 58), (135, 70), (110, 58)], fill=hexc("7a1f26"), outline=INK)
    d.rectangle([110, 0, 160, 4], fill=hexc("d6a447"))
    d.polygon([(124, 20), (129, 27), (141, 27), (146, 20), (141, 24), (129, 24)], fill=hexc("d6a447"))
    d.ellipse([129, 24, 141, 38], fill=hexc("d6a447"))
    d.point((132, 30), fill=INK)
    d.point((138, 30), fill=INK)
    for cx in (60, 270):
        d.line([cx, 0, cx, 14], fill=INK)
        d.rectangle([cx - 12, 14, cx + 12, 16], fill=hexc("5a5262"), outline=INK)
        for k in (-10, -4, 4, 10):
            d.rectangle([cx + k - 1, 9, cx + k + 1, 14], fill=hexc("efe6d2"))
            d.point((cx + k, 7), fill=hexc("f7b13c"))
            d.point((cx + k, 8), fill=hexc("f7b13c"))
        glow(img, cx, 10, 70, (255, 190, 90), 0.7, 0.9)
        d = ImageDraw.Draw(img)
    # the monster (a goblin cashier, 3x), standing behind the table
    gob = sprite(ms.GOBLIN, ms.GOBLIN_PAL)
    blit(img, gob, 208, 54, 3)
    # the table: green felt with a brass rim across the whole bottom
    d.rectangle([0, 106, W, H], fill=hexc("2a1d18"))
    d.rectangle([0, 112, W, H], fill=hexc("1f5a3c"))
    d.rectangle([0, 112, W, 118], fill=hexc("14402a"))
    d.rectangle([0, 108, W, 112], fill=hexc("d6a447"))
    d.rectangle([0, 112, W, 113], fill=hexc("9c7130"))
    for _ in range(120):
        d.point((rng.randint(0, W - 1), rng.randint(119, H - 1)), fill=hexc("246846") if rng.random() < 0.5 else hexc("1a4a32"))
    d.arc([60, 120, 280, 230], 200, 340, fill=hexc("d6a447"))
    # his arm stretches across the felt, shoving a stack of chips towards the hero
    green, green_dark = hexc("4f8a3a"), hexc("3a6a2c")
    d.polygon([(214, 100), (226, 112), (170, 128), (160, 120)], fill=green, outline=INK)
    d.polygon([(214, 104), (224, 112), (176, 128), (170, 124)], fill=green_dark)
    d.polygon([(214, 100), (226, 112), (206, 119), (198, 108)], fill=hexc("5b3a7a"), outline=INK)
    d.ellipse([150, 116, 168, 132], fill=hexc("6fae4c"), outline=INK)
    for fy in (118, 123, 128):
        d.line([150, fy, 146, fy + 1], fill=INK)
    chip_stack(d, 146, 140, 6, (hexc("c42a32"), hexc("efe6d2"), hexc("2a5a9a")))
    chip_stack(d, 178, 148, 3, (hexc("efe6d2"), hexc("c42a32")))
    chip_stack(d, 128, 152, 2, (hexc("2a5a9a"),))
    for x in (166, 160, 154):
        d.line([x, 143, x + 3, 143], fill=hexc("2a7a52"))  # push marks on the felt
    glow(img, 150, 136, 56, (255, 200, 100), 0.4, 0.6)
    d = ImageDraw.Draw(img)
    # the hero's back at the left edge, his sword lying unused on the felt
    d.polygon([(8, 168), (96, 160), (98, 163), (8, 172)], fill=hexc("b8c0d0"), outline=INK)
    d.line([12, 168, 90, 162], fill=hexc("eef2fa"))
    d.rectangle([2, 164, 12, 176], fill=hexc("d6a447"), outline=INK)
    blit(img, hero("up"), 44, 100, 4, tint=(0.9, 0.88, 0.95))
    vignette(img, 0.6)
    return img


# ------------------------------------------------------------------ 6. the hero's grin

def scene6():
    rng = random.Random(61)
    img = canvas()
    gradient(img, 0, H, hexc("1a1020"), hexc("4a1f2a"), 9)
    d = ImageDraw.Draw(img)
    glow(img, 220, 90, 110, (255, 170, 80), 0.6, 0.9)
    # faint castle windows far behind, a hint of where he is heading
    for x in range(10, W, 36):
        d.pieslice([x, 8, x + 16, 40], 180, 360, fill=hexc("2a1830"))
        d.rectangle([x, 24, x + 16, 70], fill=hexc("2a1830"))
        d.rectangle([x + 6, 26, x + 10, 36], fill=hexc("3a2038"))
    d = ImageDraw.Draw(img)
    skin, skin_dark, hair, hair_dark = hexc("e6b98f"), hexc("c4946e"), hexc("6b4430"), hexc("4d2f21")
    cx, cy = 130, 96
    # coat and scarf
    d.polygon([(40, H), (52, 140), (100, 128), (160, 128), (210, 140), (222, H)], fill=hexc("3f4f75"), outline=INK)
    d.polygon([(70, 142), (100, 128), (160, 128), (192, 142), (170, 158), (100, 160)], fill=hexc("c23b3b"), outline=INK)
    d.line([88, 146, 150, 150], fill=hexc("8e2a2a"))
    d.line([100, 156, 160, 154], fill=hexc("8e2a2a"))
    # neck and head
    d.polygon([(cx - 20, 116), (cx + 20, 116), (cx + 24, 140), (cx - 24, 140)], fill=skin_dark, outline=INK)
    jaw = [(cx - 36, cy - 30), (cx - 38, cy + 2), (cx - 30, cy + 26), (cx - 12, cy + 40), (cx + 14, cy + 40),
           (cx + 32, cy + 26), (cx + 40, cy + 2), (cx + 38, cy - 30)]
    d.polygon(jaw, fill=skin, outline=INK)
    d.polygon([(cx + 18, cy - 28), (cx + 38, cy - 28), (cx + 40, cy + 2), (cx + 32, cy + 26), (cx + 14, cy + 40),
               (cx + 22, cy + 20)], fill=skin_dark)
    d.line(jaw + [jaw[0]], fill=INK)
    d.line([cx - 14, cy + 40, cx + 12, cy + 40], fill=skin_dark)
    # unruly hair
    d.polygon([(cx - 42, cy - 4), (cx - 44, cy - 34), (cx - 26, cy - 56), (cx - 4, cy - 62), (cx + 24, cy - 58),
               (cx + 44, cy - 40), (cx + 44, cy - 6), (cx + 36, cy - 26), (cx + 26, cy - 22), (cx + 12, cy - 34),
               (cx + 2, cy - 22), (cx - 8, cy - 34), (cx - 20, cy - 24), (cx - 30, cy - 30), (cx - 34, cy - 14)],
              fill=hair, outline=INK)
    d.polygon([(cx - 14, cy - 58), (cx - 2, cy - 72), (cx + 8, cy - 58)], fill=hair, outline=INK)
    d.polygon([(cx + 14, cy - 58), (cx + 26, cy - 68), (cx + 28, cy - 54)], fill=hair, outline=INK)
    d.line([cx - 32, cy - 40, cx - 10, cy - 54], fill=hair_dark)
    d.line([cx + 4, cy - 40, cx + 30, cy - 34], fill=hair_dark)
    d.polygon([(cx - 38, cy - 6), (cx - 46, cy + 4), (cx - 38, cy + 14)], fill=skin, outline=INK)  # ear
    # eyebrows: one cocked, eyes narrowed with a confident stare
    d.line([cx - 26, cy - 14, cx - 8, cy - 18], fill=hair_dark, width=3)
    d.line([cx + 6, cy - 22, cx + 28, cy - 16], fill=hair_dark, width=3)
    for ex in (cx - 24, cx + 8):
        d.polygon([(ex, cy - 6), (ex + 18, cy - 8), (ex + 18, cy), (ex + 2, cy + 1)], fill=hexc("efe6d2"), outline=INK)
        d.rectangle([ex + 8, cy - 7, ex + 13, cy], fill=hexc("2a1f1a"))
        d.line([ex, cy - 8, ex + 18, cy - 9], fill=INK, width=2)  # heavy lid
        d.point((ex + 10, cy - 5), fill=hexc("ffffff"))
    # nose
    d.line([cx - 2, cy + 2, cx - 4, cy + 12], fill=skin_dark, width=2)
    d.line([cx - 6, cy + 13, cx + 2, cy + 13], fill=skin_dark)
    # the grin: lopsided, one corner pulled high, a flash of teeth
    d.polygon([(cx - 22, cy + 20), (cx + 22, cy + 16), (cx + 30, cy + 8), (cx + 22, cy + 24), (cx - 4, cy + 28)],
              fill=hexc("3a1f1f"), outline=INK)
    d.polygon([(cx - 18, cy + 21), (cx + 20, cy + 17), (cx + 16, cy + 22), (cx - 2, cy + 25)], fill=hexc("efe6d2"))
    d.line([cx - 10, cy + 20, cx - 8, cy + 24], fill=hexc("c9bc9f"))
    d.line([cx + 4, cy + 18, cx + 6, cy + 23], fill=hexc("c9bc9f"))
    d.line([cx + 31, cy + 4, cx + 33, cy + 12], fill=skin_dark)  # dimple
    d.line([cx - 26, cy + 18, cx - 24, cy + 22], fill=skin_dark)
    d.line([cx - 26, cy + 2, cx - 18, cy + 10], fill=hexc("a8705a"))  # small scar
    # the soul chip, flipped in the fingers at the right
    chip_cx, chip_cy = 232, 92
    d.ellipse([chip_cx - 22, chip_cy - 22, chip_cx + 22, chip_cy + 22], fill=hexc("9c7130"), outline=INK)
    d.ellipse([chip_cx - 20, chip_cy - 22, chip_cx + 20, chip_cy + 18], fill=hexc("d6a447"), outline=INK)
    d.ellipse([chip_cx - 14, chip_cy - 16, chip_cx + 14, chip_cy + 12], outline=hexc("f0c66e"))
    for k in range(8):
        a = k * math.pi / 4
        d.line([chip_cx + math.cos(a) * 17, chip_cy - 2 + math.sin(a) * 17, chip_cx + math.cos(a) * 21, chip_cy - 2 + math.sin(a) * 21],
               fill=hexc("efe6d2"), width=2)
    d.polygon([(chip_cx, chip_cy - 12), (chip_cx + 8, chip_cy - 2), (chip_cx, chip_cy + 8), (chip_cx - 8, chip_cy - 2)],
              fill=hexc("f0c66e"), outline=hexc("9c7130"))
    for dy, ln in ((30, 8), (38, 5), (45, 3)):
        d.line([chip_cx - ln, chip_cy + dy, chip_cx + ln, chip_cy + dy], fill=hexc("9c7130"))
    star4(d, chip_cx + 12, chip_cy - 14, 7, hexc("fff3c4"))
    vignette(img, 0.55)
    return img


SCENES = [scene1, scene2, scene3, scene4, scene5, scene6]
# The story text sits over the bottom ~28% of the screen, so each picture is drawn with room at
# the bottom and then slid up by this many pixels (the missing rows are the ground, mirrored).
LIFT = [18, 18, 18, 18, 22, 0]


def lift(img, rows, repeat_last_row=False):
    if rows <= 0:
        return img
    out = Image.new("RGBA", img.size)
    out.paste(img.crop((0, rows, W, H)), (0, 0))
    if repeat_last_row:
        strip = img.crop((0, H - 1, W, H)).resize((W, rows), Image.NEAREST)
    else:
        strip = img.crop((0, H - rows, W, H)).transpose(Image.FLIP_TOP_BOTTOM)
    out.paste(strip, (0, H - rows))
    return out


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for i, make in enumerate(SCENES, 1):
        img = lift(make(), LIFT[i - 1], repeat_last_row=(i == 5)).convert("RGB")
        img.save(OUT / f"scene_{i}.png")
    print("opening art written to", OUT)


if __name__ == "__main__":
    main()
