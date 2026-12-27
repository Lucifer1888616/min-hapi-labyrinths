#!/usr/bin/env python3
"""Composes the box art at 300 dpi from the layers made by box_renders.gd and
box_shots.gd:  box_art.py RENDERDIR OUTDIR"""
import math, pathlib, random, sys
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

R, OUT = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
OUT.mkdir(parents=True, exist_ok=True)
FONT = str(pathlib.Path(__file__).resolve().parent.parent / "assets/fonts/Cinzel.ttf")
DPI = 300
def mm(v): return round(v / 25.4 * DPI)
GOLD, IVORY, INK = (255, 205, 80), (248, 242, 220), (18, 8, 36)

def font(size, weight=800):
    f = ImageFont.truetype(FONT, size)
    f.set_variation_by_axes([weight])
    return f

def layer(name, height=None, width=None):
    im = Image.open(R / f"{name}.png").convert("RGBA")
    im = im.crop(im.getchannel("A").point(lambda a: 255 if a > 24 else 0).getbbox())
    if height: return im.resize((round(im.width * height / im.height), height), Image.LANCZOS)
    return im.resize((width, round(im.height * width / im.width)), Image.LANCZOS)

def gradient(w, h, stops):
    col = Image.new("RGBA", (1, h))
    for y in range(h):
        t = y / max(1, h - 1)
        for (a, ca), (b, cb) in zip(stops, stops[1:]):
            if a <= t <= b:
                k = (t - a) / (b - a)
                col.putpixel((0, y), tuple(round(ca[i] + (cb[i] - ca[i]) * k) for i in range(3)) + (255,))
    return col.resize((w, h))

def paste(base, im, cx, cy, glow=None, outline=0, shadow=True):
    """Centre `im` at (cx, cy) with an optional halo, dark keyline and drop shadow."""
    pad = 90
    big = Image.new("RGBA", (im.width + pad * 2, im.height + pad * 2))
    big.paste(im, (pad, pad))
    a = big.getchannel("A")
    pos = (round(cx - big.width / 2), round(cy - big.height / 2))
    def put(color, mask, at=pos):
        tmp = Image.new("RGBA", base.size)
        tmp.paste(Image.new("RGBA", big.size, color), at, mask)
        base.alpha_composite(tmp)
    if shadow:
        put((8, 0, 20, 255), a.filter(ImageFilter.GaussianBlur(20)).point(lambda v: v * 6 // 10), (pos[0] + 16, pos[1] + 24))
    if glow:
        put(glow + (255,), a.filter(ImageFilter.GaussianBlur(34)).point(lambda v: min(255, v * 2)))
    if outline:
        put(INK + (255,), a.filter(ImageFilter.GaussianBlur(outline / 2)).point(lambda v: min(255, v * 5)))
    tmp = Image.new("RGBA", base.size)
    tmp.paste(big, pos)
    base.alpha_composite(tmp)

def radial(base, cx, cy, r, color, strength):
    m = Image.radial_gradient("L").resize((r * 2, r * 2))
    m = m.point(lambda v: max(0, round((180 - v) * 255 / 180 * strength)))
    tmp = Image.new("RGBA", base.size)
    tmp.paste(Image.new("RGBA", m.size, color + (255,)), (cx - r, cy - r), m)
    base.alpha_composite(tmp)

def rays(base, cx, cy, n, color, alpha):
    tmp = Image.new("RGBA", base.size)
    d = ImageDraw.Draw(tmp)
    far = base.width * 2
    for i in range(n):
        a, b = 2 * math.pi * i / n, 2 * math.pi * (i + 0.45) / n
        d.polygon([(cx, cy), (cx + math.cos(a) * far, cy + math.sin(a) * far), (cx + math.cos(b) * far, cy + math.sin(b) * far)], fill=color + (alpha,))
    base.alpha_composite(tmp.filter(ImageFilter.GaussianBlur(3)))

def stars(base, n, height, seed):
    d = ImageDraw.Draw(base)
    r = random.Random(seed)
    for _ in range(n):
        x, y, s = r.randrange(base.width), r.randrange(height), r.choice([1, 1, 2, 2, 3])
        d.ellipse([x - s, y - s, x + s, y + s], fill=(255, 244, 214, r.randrange(90, 230)))

def spark(base, x, y, s):
    radial(base, x, y, s * 3, (255, 200, 60), 0.8)
    d = ImageDraw.Draw(base)
    d.polygon([(x, y - s * 2), (x + s * .5, y - s * .5), (x + s * 1.4, y), (x + s * .5, y + s * .5),
               (x, y + s * 2), (x - s * .5, y + s * .5), (x - s * 1.4, y), (x - s * .5, y - s * .5)], fill=(255, 246, 190))

def text(base, xy, s, size, fill=IVORY, anchor="mm", stroke=5, weight=800, spacing=0):
    ImageDraw.Draw(base).text(xy, s, font=font(size, weight), fill=fill, anchor=anchor,
                              stroke_width=stroke, stroke_fill=INK)

def gold_title(base, cx, cy, s, size, width):
    """Bevelled metallic lettering: extrusion, dark rim, banded gold face."""
    f = font(size, 900)
    while f.getlength(s) > width:
        size -= 4; f = font(size, 900)
    box = f.getbbox(s, anchor="mm", stroke_width=20)
    w, h = box[2] - box[0] + 60, box[3] - box[1] + 60
    at = (w / 2, h / 2)
    def mask(stroke, dy=0):
        m = Image.new("L", (w, h))
        ImageDraw.Draw(m).text((at[0], at[1] + dy), s, font=f, fill=255, anchor="mm", stroke_width=stroke, stroke_fill=255)
        return m
    art = Image.new("RGBA", (w, h))
    for dy in range(20, 0, -2):
        art.paste(Image.new("RGBA", (w, h), (60, 16, 50, 255)), (0, 0), mask(13, dy))
    art.paste(Image.new("RGBA", (w, h), INK + (255,)), (0, 0), mask(13))
    art.paste(Image.new("RGBA", (w, h), (255, 246, 196, 255)), (0, 0), mask(5))
    top, bot = f.getbbox(s, anchor="mm")[1] + h / 2, f.getbbox(s, anchor="mm")[3] + h / 2
    face = Image.new("RGBA", (w, h))
    face.paste(gradient(w, round(bot - top), [(0, (255, 248, 180)), (.46, (255, 196, 54)), (.52, (176, 92, 18)), (.75, (240, 160, 30)), (1, (255, 226, 110))]), (0, round(top)))
    art.paste(face, (0, 0), ImageChops.multiply(mask(0), face.getchannel("A")))
    base.alpha_composite(art, (round(cx - w / 2), round(cy - h / 2)))

def emblem(base, cx, cy, r):
    """Seven-pointed star in a ring: our mark, one point for each arm."""
    d = ImageDraw.Draw(base)
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(16, 74, 58), outline=GOLD, width=max(3, r // 12))
    pts = [(cx + math.sin(math.pi * i / 7) * r * (.82 if i % 2 == 0 else .36),
            cy - math.cos(math.pi * i / 7) * r * (.82 if i % 2 == 0 else .36)) for i in range(14)]
    d.polygon(pts, fill=GOLD)
    d.ellipse([cx - r * .17, cy - r * .17, cx + r * .17, cy + r * .17], fill=(20, 150, 100))

def vertical(base, box, s, size, fill):
    x0, y0, x1, y1 = box
    t = Image.new("RGBA", (y1 - y0, x1 - x0))
    ImageDraw.Draw(t).text((t.width / 2, t.height / 2), s, font=font(size, 800), fill=fill, anchor="mm")
    base.alpha_composite(t.rotate(90, expand=True), (x0, y0))

def background(w, h, horizon):
    bg = gradient(w, h, [(0, (20, 10, 62)), (horizon * .55, (92, 34, 112)), (horizon * .86, (232, 92, 88)), (horizon, (255, 196, 104)), (1, (30, 80, 100))])
    stars(bg, 320, round(h * horizon * .6), 7)
    return bg

# ---------------------------------------------------------------- front
def front():
    w, h = mm(121), mm(120)
    band = mm(17)
    im = background(w, h, 0.66)
    cx, cy = band + (w - band) // 2, round(h * .45)
    rays(im, cx, cy, 28, (255, 214, 120), 34)
    radial(im, cx, cy, 620, (255, 214, 120), .75)
    d = ImageDraw.Draw(im)
    horizon = round(h * .66)
    for x, s in [(330, 190), (w - 150, 250), (w - 420, 130)]:
        d.polygon([(x - s, horizon), (x, horizon - s), (x, horizon)], fill=(118, 50, 92))
        d.polygon([(x, horizon - s), (x + s, horizon), (x, horizon)], fill=(160, 70, 96))
    # The labyrinth itself, rising out of the haze.
    maze = Image.open(R / "maze.png").convert("RGBA").crop((0, 930, 2400, 2400))
    maze = maze.resize((w, round(maze.height * w / maze.width)), Image.LANCZOS)
    fade = Image.new("L", maze.size, 255)
    fade.paste(Image.linear_gradient("L").resize((maze.width, 150)), (0, 0))
    maze.putalpha(fade)
    im.alpha_composite(maze, (0, horizon - 40))

    paste(im, layer("goddess", height=940), cx, 820, glow=(255, 190, 70), outline=6)
    paste(im, layer("scarab_king", width=380), w - 200, 690, glow=(190, 60, 220), outline=5)
    paste(im, layer("violet", height=250), band + 130, 830, outline=6)
    paste(im, layer("azure", height=250), band + 175, 1085, outline=6)
    paste(im, layer("crimson", height=300), band + 385, 1215, outline=7)
    paste(im, layer("khepru", height=570), w - 370, 1100, glow=(90, 255, 170), outline=9)
    for x, y, s in [(band + 90, 610, 13), (w - 90, 540, 16), (w - 640, 1240, 15), (w - 90, 1060, 11),
                    (band + 250, 700, 9), (w - 330, 650, 8), (band + 600, 1290, 11)]:
        spark(im, x, y, s)

    gold_title(im, cx, 165, "MIN-HAPI", 250, w - band - 60)
    text(im, (cx, 318), "LABYRINTHS OF THE MULTIVERSE", 54, stroke=8, weight=900)
    text(im, (w - 24, h - 30), "ADVENTURES OF THE WANDERING SPARK", 30, GOLD, "rs", 6)

    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, band, h], fill=(236, 232, 218))
    d.rectangle([band - 18, 0, band, h], fill=(16, 110, 80))
    d.rectangle([band, 0, band + 7, h], fill=GOLD)
    emblem(im, (band - 18) // 2, 105, 70)
    vertical(im, (0, 215, band - 18, h - 215), "THE  PLEIADIAN  WARS", 76, (30, 18, 70))
    d.rectangle([22, h - 190, band - 40, h - 30], outline=(30, 18, 70), width=5)
    for i, (s, size) in enumerate([("1-4", 54), ("PLAYERS", 23), ("PC", 34)]):
        d.text(((band - 18) / 2, h - 155 + i * 46), s, font=font(size, 900), fill=(30, 18, 70), anchor="mm")
    return im

# ---------------------------------------------------------------- back
def back():
    w, h, sp = mm(151), mm(118), mm(6.5)
    im = background(w, h, 0.34)
    rays(im, w // 2, 420, 36, (255, 210, 120), 16)
    shade = gradient(w, h, [(0, (10, 6, 34)), (.3, (18, 10, 50)), (1, (8, 14, 38))])
    shade.putalpha(Image.linear_gradient("L").resize((w, h)).point(lambda v: min(232, 60 + v)))
    im.alpha_composite(shade)
    l, r = sp + 40, w - sp - 40
    mid = w // 2

    gold_title(im, mid, 98, "GATHER THE SCATTERED LIGHT", 84, r - l - 20)
    for i, line in enumerate([
            "The Mantid Architects and the Empire of Mars have folded living worlds into",
            "labyrinths, pinned by the Black Cube. Min-Hapi, the seven-armed Goddess, sends",
            "one small emanation to walk their roads. You are Khepru. Gather the Logos Sparks,",
            "absorb your hunters, and leave the doors open behind you."]):
        text(im, (mid, 185 + i * 40), line, 29, stroke=4, weight=600)

    def shot(name, x, y, sw, caption):
        s = Image.open(R / f"shot_{name}.png").convert("RGB")
        s = s.resize((sw, round(sw * s.height / s.width)), Image.LANCZOS)
        d = ImageDraw.Draw(im)
        d.rectangle([x - 9, y - 9, x + sw + 8, y + s.height + 8], fill=INK)
        d.rectangle([x - 6, y - 6, x + sw + 5, y + s.height + 5], fill=GOLD)
        im.paste(s, (x, y))
        text(im, (x + sw // 2, y + s.height + 33), caption, 25, GOLD, stroke=4)

    sw = 500
    x0 = l + 14
    shot("a", x0, 355, sw, "Radiance turns the hunt")
    shot("b", x0 + sw + 34, 355, sw, "Open cages, clear paths")
    shot("c", x0, 790, sw, "Outwit the Scarab King")
    shot("d", x0 + sw + 34, 790, sw, "Explore the hidden sanctum")

    bx = x0 + 2 * sw + 82
    d = ImageDraw.Draw(im)
    y = 385
    for head, body in [("WORLD ONE", "Emerald Nile: 4 labyrinths,\na boss and a secret court"),
                       ("SEVEN HANDS", "Seven divine powers\nto discover"),
                       ("MORE WAYS TO PLAY", "Classic, Endless, Time Trial,\nScarab Challenge"),
                       ("TOGETHER", "Co-op, versus and chase\nfor 2 to 4"),
                       ("BUILD YOUR OWN", "Labyrinth Maker included")]:
        d.polygon([(bx, y - 2), (bx + 11, y - 15), (bx + 22, y - 2), (bx + 11, y + 11)], fill=GOLD)
        text(im, (bx + 36, y), head, 30, GOLD, "lm", 4, 900)
        for i, line in enumerate(body.split("\n")):
            text(im, (bx + 36, y + 38 + i * 31), line, 23, anchor="lm", stroke=3, weight=600)
        y += 66 + 31 * len(body.split("\n"))
    paste(im, layer("khepru_run", height=235), r - 150, 1090, glow=(90, 255, 170), outline=7)
    paste(im, layer("amber", height=130), bx + 55, 1135, outline=5)

    d = ImageDraw.Draw(im)
    foot = h - 140
    d.rectangle([sp, foot, w - sp, h], fill=(236, 232, 218))
    d.rectangle([sp, foot, w - sp, foot + 7], fill=GOLD)
    emblem(im, l + 50, foot + 74, 46)
    for x, top, bottom in [(l + 195, "1-4", "PLAYERS"), (l + 365, "3", "SAVE SLOTS"), (l + 545, "PAD", "OR KEYS"), (l + 730, "PC", "LINUX / WIN")]:
        d.rounded_rectangle([x - 76, foot + 26, x + 76, foot + 122], 10, outline=(30, 18, 70), width=4)
        d.text((x, foot + 60), top, font=font(36, 900), fill=(30, 18, 70), anchor="mm")
        d.text((x, foot + 101), bottom, font=font(17, 800), fill=(30, 18, 70), anchor="mm")
    for i, line in enumerate(["Min-Hapi: Labyrinths of the Multiverse  © 2026",
                              "Story world from The Pleiadian Wars by The Logos / Moshe Reed,",
                              "adapted; story text CC BY-SA 4.0.  Made with Godot Engine."]):
        d.text((r, foot + 40 + i * 32), line, font=font(20, 700), fill=(30, 18, 70), anchor="rm")

    for x0_, x1_ in [(0, sp), (w - sp, w)]:
        d.rectangle([x0_, 0, x1_, h], fill=(14, 56, 48))
        edge = x1_ - 3 if x0_ == 0 else x0_
        d.rectangle([edge, 0, edge + 2, h], fill=GOLD)
        emblem(im, (x0_ + x1_) // 2, 48, 30)
        vertical(im, (x0_, 100, x1_, h - 40), "MIN-HAPI  ·  LABYRINTHS OF THE MULTIVERSE", 36, GOLD)
    return im

pages = {"front": front().convert("RGB"), "back": back().convert("RGB")}
for name, page in pages.items():
    page.save(OUT / f"min-hapi-{name}-cover.png", dpi=(DPI, DPI))
    print(name, page.size)
pages["front"].save(OUT / "min-hapi-box-art.pdf", resolution=DPI, save_all=True, append_images=[pages["back"]])
