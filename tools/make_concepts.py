"""Full-body front-view character sheets for turning into 3D models.

Each character is drawn in an A-pose on a plain white background with flat
cel shading and a dark outline, which is what image-to-3D tools read best.
Writes SVG and 1024x1024 PNG files to docs/concept/.
"""
import math
import os
import subprocess

OUT_DIR = os.path.join(os.path.dirname(__file__), "..", "docs", "concept")
INK = "#2a1f2e"
SIZE = 1024
_ids = [0]


def _attrs(d):
    return " ".join(f'{k.replace("_", "-")}="{v}"' for k, v in d.items())


def el(shape, fill="none", stroke=None, width=0, transform=""):
    tag, attrs = shape
    a = dict(attrs)
    t = (transform + " " + a.pop("transform", "")).strip()
    extra = f' transform="{t}"' if t else ""
    s = f' stroke="{stroke}" stroke-width="{width}" stroke-linejoin="round" stroke-linecap="round"' if stroke else ""
    return f'<{tag} {_attrs(a)} fill="{fill}"{s}{extra}/>'


def part(shape, base, shadow=None, shift=(-20, -16), line=8, glint=None):
    """A filled shape with a toon shadow on the lower right and an outline."""
    _ids[0] += 1
    cid = f"c{_ids[0]}"
    out = f'<clipPath id="{cid}">{el(shape, "#000")}</clipPath>'
    out += f'<g clip-path="url(#{cid})">'
    out += el(shape, shadow or base)
    out += el(shape, base, transform=f"translate({shift[0]},{shift[1]})")
    if glint:
        out += glint
    out += "</g>"
    if line:
        out += el(shape, "none", INK, line)
    return out


def E(cx, cy, rx, ry, **kw):
    return ("ellipse", dict(cx=cx, cy=cy, rx=rx, ry=ry, **kw))


def C(cx, cy, r):
    return ("circle", dict(cx=cx, cy=cy, r=r))


def R(x, y, w, h, rx=0, **kw):
    return ("rect", dict(x=x, y=y, width=w, height=h, rx=rx, **kw))


def P(d):
    return ("path", dict(d=d))


def mx(x):
    return SIZE - x


def limb(x, y, length, angle, width):
    """A capsule hanging from (x, y), rotated `angle` degrees (positive swings left)."""
    return R(-width / 2, 0, width, length, width / 2, transform=f"translate({x},{y}) rotate({angle})")


def limb_end(x, y, length, angle):
    a = math.radians(angle)
    return x - math.sin(a) * length, y + math.cos(a) * length


def line(x1, y1, x2, y2, color=INK, width=6):
    return f'<line x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}" stroke="{color}" stroke-width="{width}" stroke-linecap="round"/>'


def svg(body):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{SIZE}" height="{SIZE}" viewBox="0 0 {SIZE} {SIZE}">'
            f'<rect width="{SIZE}" height="{SIZE}" fill="#ffffff"/>{body}</svg>')


# ---------------------------------------------------------------- shared body


def legs_and_shoes(pants, pants_dark, shoe, shoe_dark, top=700, length=175):
    out = ""
    for x in (452, mx(452)):
        out += part(R(x - 38, top, 76, length, 30), pants, pants_dark)
    for x in (446, mx(446)):
        out += part(E(x, top + length + 18, 62, 30), shoe, shoe_dark,
                    glint=el(E(x - 22, top + length + 8, 16, 6), "#ffffff55"))
    return out


def arms(sleeve, sleeve_dark, hand, hand_dark, cuff=None, shoulder_y=490, length=205, angle=26, width=72, fingers=True):
    out = ""
    for side in (-1, 1):
        sx = 512 + side * 112
        out += part(limb(sx, shoulder_y, length, angle * -side, width), sleeve, sleeve_dark)
        hx, hy = limb_end(sx, shoulder_y, length + 18, angle * -side)
        if cuff:
            cx, cy = limb_end(sx, shoulder_y, length - 6, angle * -side)
            out += part(E(cx, cy, 40, 20, transform=f"rotate({angle * -side} {cx} {cy})"), cuff, "#d8d2c4")
        out += part(C(hx, hy, 42), hand, hand_dark)
        if fingers:
            for k in (-1, 0, 1):
                fx = hx + k * 16 - side * 4
                out += line(fx, hy + 18, fx, hy + 34, INK, 5)
    return out


def suit_torso(jacket, jacket_dark, shirt="#fbf7ee", lapel=None):
    torso = P("M398,468 Q512,440 626,468 L664,712 Q512,760 360,712 Z")
    out = part(torso, jacket, jacket_dark)
    out += el(P("M452,466 L572,466 L512,612 Z"), shirt, INK, 6)
    lapel = lapel or jacket_dark
    out += el(P("M440,470 L512,616 L470,560 L430,520 Z"), lapel, INK, 6)
    out += el(P("M584,470 L512,616 L554,560 L594,520 Z"), lapel, INK, 6)
    for y in (640, 682):
        out += el(C(512, y, 9), "#d9b24a", INK, 4)
    return out


def bow_tie(color, dark):
    out = el(P("M512,488 L462,462 L462,516 Z"), color, INK, 6)
    out += el(P("M512,488 L562,462 L562,516 Z"), color, INK, 6)
    out += el(C(512, 488, 14), dark, INK, 5)
    return out


def skull(cx=512, cy=300, eye_fill="#1c1420", pupil=None, glow=None, gold_tooth=False):
    bone, bone_dark = "#efe6cf", "#c4b591"
    out = part(R(cx - 98, cy + 62, 196, 112, 42), bone, bone_dark)  # jaw
    out += part(E(cx, cy, 178, 160), bone, bone_dark,
                glint=el(E(cx - 80, cy - 90, 46, 22, transform=f"rotate(-25 {cx - 80} {cy - 90})"), "#ffffff88"))
    for side in (-1, 1):
        ex = cx + side * 68
        out += el(E(ex, cy + 6, 52, 58), eye_fill, INK, 6)
        if glow:
            out += el(C(ex, cy + 10, 30), glow + "55")
            out += el(C(ex, cy + 10, 18), glow)
            out += el(C(ex - 6, cy + 3, 6), "#ffffff")
        elif pupil:
            out += el(C(ex + 4, cy + 2, 11), pupil)
    out += el(P(f"M{cx},{cy + 52} L{cx - 20},{cy + 88} L{cx + 20},{cy + 88} Z"), "#1c1420", INK, 4)
    # teeth
    top, bottom = cy + 104, cy + 146
    out += el(R(cx - 74, top, 148, bottom - top, 8), "#fffaf0", INK, 6)
    for k in range(1, 6):
        x = cx - 74 + k * 148 / 6
        out += line(x, top + 2, x, bottom - 2, INK, 4)
    if gold_tooth:
        out += el(R(cx + 25, top + 3, 22, bottom - top - 6), "#e2b640")
    out += line(cx + 120, cy - 70, cx + 100, cy - 30, "#a8997a", 5)
    out += line(cx + 100, cy - 30, cx + 114, cy - 12, "#a8997a", 5)
    return out


# ---------------------------------------------------------------- characters


def dealer():
    out = legs_and_shoes("#2b2633", "#18141e", "#1d1a22", "#0f0d12")
    out += arms("#2b2633", "#18141e", "#efe6cf", "#c4b591", cuff="#fbf7ee")
    out += suit_torso("#2b2633", "#18141e", lapel="#3f3850")
    out += bow_tie("#c23b3b", "#8a2228")
    out += skull(pupil="#f3efe2")
    # green bowler hat, tilted a touch
    out += '<g transform="rotate(-6 512 170)">'
    out += part(E(512, 176, 196, 36), "#2f8a4e", "#1d5c33")
    out += part(P("M378,178 Q376,62 512,56 Q648,62 646,178 Z"), "#34995a", "#1f6438",
                glint=el(E(450, 100, 34, 18, transform="rotate(-20 450 100)"), "#ffffff55"))
    out += el(R(378, 142, 268, 32), "#163a24", INK, 6)
    out += "</g>"
    return out


def goblin():
    skin, skin_dark = "#7cc24a", "#4c8a2c"
    out = legs_and_shoes("#5b3a8a", "#3d2563", "#6a4426", "#432914", top=690, length=170)
    out += arms("#5b3a8a", "#3d2563", skin, skin_dark, cuff="#fbf7ee")
    out += suit_torso("#5b3a8a", "#3d2563", lapel="#4a2e72")
    out += el(P("M512,488 L496,540 L512,600 L528,540 Z"), "#2f6b3a", INK, 5)  # tie
    out += el(C(512, 486, 14), "#2f6b3a", INK, 5)
    # gold watch chain on the jacket
    out += f'<path d="M560,600 Q600,640 630,610" fill="none" stroke="#e2b640" stroke-width="6"/>'
    # ears behind the head
    for side in (-1, 1):
        out += part(P(f"M{512 + side * 120},250 L{512 + side * 360},150 L{512 + side * 140},350 Z"), skin, skin_dark)
        out += el(P(f"M{512 + side * 150},268 L{512 + side * 320},172 L{512 + side * 158},322 Z"), "#5e9e3a")
    out += part(E(512, 300, 168, 152), skin, skin_dark,
                glint=el(E(430, 210, 46, 20, transform="rotate(-25 430 210)"), "#ffffff55"))
    for side in (-1, 1):
        ex = 512 + side * 64
        out += el(C(ex, 290, 34), "#f4d23a", INK, 6)
        out += el(C(ex + 4, 292, 13), INK)
        out += el(C(ex - 6, 282, 5), "#ffffff")
        out += line(ex - 36, 240 - side * 4, ex + 34, 244 + side * 8, INK, 9)  # brows, a sceptical tilt
    # monocle over the right eye, chain down to the jacket
    out += el(C(576, 290, 50), "#d8ecff44", "#d9a73a", 10)
    out += f'<path d="M620,318 Q660,420 610,470" fill="none" stroke="#d9a73a" stroke-width="5"/>'
    out += el(E(512, 338, 24, 18), "#5e9e3a", INK, 5)
    out += line(462, 386, 556, 380, INK, 7)
    out += el(P("M534,382 L546,382 L540,402 Z"), "#ffffff", INK, 4)
    return out


def rat():
    fur, fur_dark, belly, pink = "#a9a6b3", "#77748a", "#dcd8e2", "#e8a0b4"
    out = '<path d="M590,700 Q760,760 790,640 Q810,560 740,560" fill="none" stroke="#2a1f2e" stroke-width="26" stroke-linecap="round"/>'
    out += '<path d="M590,700 Q760,760 790,640 Q810,560 740,560" fill="none" stroke="#e8a0b4" stroke-width="16" stroke-linecap="round"/>'
    out += legs_and_shoes(fur, fur_dark, pink, "#c07890", top=690, length=170)
    out += arms(fur, fur_dark, pink, "#c07890")
    torso = P("M396,468 Q512,440 628,468 L662,712 Q512,762 362,712 Z")
    out += part(torso, fur, fur_dark)
    out += el(E(512, 620, 92, 110), belly, INK, 5)
    # red cravat
    out += el(P("M404,470 Q512,520 620,470 L606,500 Q512,548 418,500 Z"), "#b8302e", INK, 6)
    out += el(P("M512,512 L470,610 L512,590 L554,610 Z"), "#a02624", INK, 6)
    out += el(C(512, 516, 12), "#e2b640", INK, 4)
    for side in (-1, 1):
        ex = 512 + side * 132
        out += part(C(ex, 172, 88), fur, fur_dark)
        out += el(C(ex + side * 4, 176, 56), pink)
    out += part(E(512, 296, 162, 148), fur, fur_dark,
                glint=el(E(430, 205, 44, 18, transform="rotate(-25 430 205)"), "#ffffff55"))
    out += part(E(512, 372, 86, 62), belly, "#b9b4c2")
    for side in (-1, 1):
        ex = 512 + side * 62
        out += el(C(ex, 286, 24), "#d23a3a", INK, 6)
        out += el(C(ex - 7, 279, 7), "#ffffff")
        out += line(ex - 30, 248, ex + 26, 252 - side * 10, INK, 7)  # sly brows
        for k in (-1, 0, 1):
            out += line(512 + side * 60, 372 + k * 12, 512 + side * 150, 356 + k * 24, INK, 4)
    out += el(E(512, 346, 24, 17), pink, INK, 5)
    out += el(R(496, 392, 32, 34, 5), "#fffaf0", INK, 5)
    out += line(512, 394, 512, 424, INK, 4)
    out += f'<path d="M470,382 Q492,396 512,384 Q532,396 560,376" fill="none" stroke="{INK}" stroke-width="6" stroke-linecap="round"/>'
    return out


def skeleton():
    out = legs_and_shoes("#26222d", "#141118", "#3a2318", "#22140c")
    out += arms("#26222d", "#141118", "#efe6cf", "#c4b591", cuff="#fbf7ee")
    out += suit_torso("#26222d", "#141118", lapel="#36313f")
    out += el(P("M512,484 L492,540 L512,640 L532,540 Z"), "#b8302e", INK, 5)  # long red tie
    out += el(R(498, 474, 28, 22, 4), "#8f2422", INK, 4)
    out += skull(glow="#5dffa8", gold_tooth=True)
    # tall top hat with a red band and an ace tucked in it
    out += part(E(512, 168, 186, 32), "#1e1a24", "#0e0c12")
    out += part(R(400, 10, 224, 160, 14), "#24202b", "#121016",
                glint=el(R(416, 24, 20, 130, 8), "#ffffff22"))
    out += el(R(400, 118, 224, 40), "#b8302e", INK, 6)
    out += el(R(574, 70, 44, 62, 5, transform="rotate(12 596 101)"), "#fbf7ee", INK, 5)
    out += el(P("M596,88 L608,104 L596,118 L584,104 Z"), "#c23b3b", transform="rotate(12 596 101)")
    return out


def bat():
    fur, fur_dark, belly, wing, wing_dark = "#7a5aa8", "#523a7c", "#a58bcf", "#4a3270", "#33204f"
    out = ""
    for side in (-1, 1):
        def x(v):
            return 512 + side * v
        membrane = P(f"M{x(110)},470 L{x(300)},300 L{x(470)},360 Q{x(430)},430 {x(420)},520 "
                     f"Q{x(380)},500 {x(330)},560 Q{x(290)},540 {x(240)},610 Q{x(200)},590 {x(140)},640 Z")
        out += part(membrane, wing, wing_dark)
        for tx, ty in ((420, 520), (330, 560), (240, 610)):
            out += line(x(300), 300, x(tx), ty, "#2a1a40", 7)
        out += line(x(110), 470, x(300), 300, INK, 12)
        out += el(P(f"M{x(300)},300 L{x(310)},270 L{x(290)},292 Z"), "#efe6cf", INK, 4)
    out += legs_and_shoes(fur, fur_dark, fur_dark, "#3a2858", top=700, length=150)
    out += arms(fur, fur_dark, fur, fur_dark, length=170, width=64)
    out += part(E(512, 590, 168, 170), fur, fur_dark)
    out += el(E(512, 620, 104, 118), belly, INK, 5)
    # ears
    for side in (-1, 1):
        out += part(P(f"M{512 + side * 70},200 L{512 + side * 170},40 L{512 + side * 168},250 Z"), fur, fur_dark)
        out += el(P(f"M{512 + side * 100},190 L{512 + side * 160},86 L{512 + side * 156},220 Z"), "#e8a0b4")
    out += part(E(512, 300, 170, 150), fur, fur_dark,
                glint=el(E(430, 210, 46, 20, transform="rotate(-25 430 210)"), "#ffffff44"))
    out += el(E(512, 360, 96, 62), "#8d6fbe")
    for side in (-1, 1):
        ex = 512 + side * 68
        out += el(C(ex, 286, 40), "#f4d23a", INK, 6)
        out += el(C(ex + 3, 290, 16), INK)
        out += el(C(ex - 9, 278, 7), "#ffffff")
    out += el(P("M498,338 L526,338 L512,356 Z"), INK)
    out += f'<path d="M462,376 Q512,402 562,376" fill="none" stroke="{INK}" stroke-width="7" stroke-linecap="round"/>'
    for fx in (486, 538):
        out += el(P(f"M{fx - 10},386 L{fx + 10},388 L{fx},414 Z"), "#ffffff", INK, 4)
    return out


CAST = {"dealer": dealer, "goblin": goblin, "rat": rat, "skeleton": skeleton, "bat": bat}


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    for name, draw in CAST.items():
        _ids[0] = 0
        path = os.path.join(OUT_DIR, f"{name}.svg")
        with open(path, "w", encoding="utf-8") as f:
            f.write(svg(draw()))
        subprocess.run(["rsvg-convert", "-w", str(SIZE), "-h", str(SIZE), path, "-o", path[:-4] + ".png"], check=True)
    print("concept sheets written to", os.path.abspath(OUT_DIR))


if __name__ == "__main__":
    main()
