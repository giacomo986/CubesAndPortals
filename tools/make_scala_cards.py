# The French deck of mods/scala: 52 faces, the joker and the back.
#
#   python3 tools/make_scala_cards.py
#
# f<n>.png, n = suit * 13 + rank (suits hearts, diamonds, clubs, spades; rank
# 1 the ace .. 13 the king), f53.png the joker (the game's logo in a jester's hat), back.png. Drawn four times over
# and taken down, so the thin lines stay smooth. The models that wear them are
# tools/make_scala_models.py's.
import os

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
MOD = os.path.join(ROOT, "mods", "scala")
SERIF = "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf"
SANS = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
LOGO = os.path.join(ROOT, "tools", "dist", "icon.png")

W, H = 200, 320
K = 4
SUITS = ["♥", "♦", "♣", "♠"]
RED, BLACK = (190, 25, 30), (25, 25, 30)
INK = [RED, RED, BLACK, BLACK]
PAPER = (252, 250, 244)
RANKS = ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"]

# Where the pips of 2..10 go, as fractions of the space inside the indices;
# a pip in the lower half is drawn upside down, as on a real card.
PIPS = {
    2: [(0.5, 0.0), (0.5, 1.0)],
    3: [(0.5, 0.0), (0.5, 0.5), (0.5, 1.0)],
    4: [(0, 0), (1, 0), (0, 1), (1, 1)],
    5: [(0, 0), (1, 0), (0.5, 0.5), (0, 1), (1, 1)],
    6: [(0, 0), (1, 0), (0, 0.5), (1, 0.5), (0, 1), (1, 1)],
    7: [(0, 0), (1, 0), (0.5, 0.25), (0, 0.5), (1, 0.5), (0, 1), (1, 1)],
    8: [(0, 0), (1, 0), (0.5, 0.25), (0, 0.5), (1, 0.5), (0.5, 0.75), (0, 1), (1, 1)],
    9: [(0, 0), (1, 0), (0, 1 / 3), (1, 1 / 3), (0.5, 0.5), (0, 2 / 3), (1, 2 / 3), (0, 1), (1, 1)],
    10: [(0, 0), (1, 0), (0.5, 1 / 6), (0, 1 / 3), (1, 1 / 3), (0, 2 / 3), (1, 2 / 3), (0.5, 5 / 6), (0, 1), (1, 1)],
}


def font(path, px):
    return ImageFont.truetype(path, int(px * K))


def glyph(im, text, f, cx, cy, ink, flip=False):
    """text centred on (cx, cy) in card pixels, upside down if flip."""
    l, t, r, b = f.getbbox(text)
    g = Image.new("RGBA", (r - l + 4, b - t + 4), (0, 0, 0, 0))
    ImageDraw.Draw(g).text((2 - l, 2 - t), text, font=f, fill=ink)
    if flip:
        g = g.rotate(180)
    im.alpha_composite(g, (int(cx * K - g.width / 2), int(cy * K - g.height / 2)))


def blank():
    im = Image.new("RGBA", (W * K, H * K), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((0, 0, W * K - 1, H * K - 1), radius=14 * K, fill=PAPER + (255,), outline=(150, 150, 150, 255),
                        width=2 * K)
    return im


def indices(im, rank, s):
    """The rank and suit in the top left corner and, turned, in the bottom right."""
    ink = INK[s]
    rf = font(SERIF, 34 if rank != "10" else 29)
    sf = font(SANS, 30)
    for flip in (False, True):
        x, y = (22, 30) if not flip else (W - 22, H - 30)
        dy = 30 if not flip else -30
        glyph(im, rank, rf, x, y, ink, flip)
        glyph(im, SUITS[s], sf, x, y + dy, ink, flip)


def pips(im, n, s):
    f = font(SANS, 46)
    x0, x1, y0, y1 = 64, W - 64, 62, H - 62
    for u, v in PIPS[n]:
        glyph(im, SUITS[s], f, x0 + (x1 - x0) * u, y0 + (y1 - y0) * v, INK[s], v > 0.55)


def figure(im, rank, s):
    """A court card: a frame, and a figure drawn twice head to head -- its
    headgear, a face and the letter on its chest, the suit in its hand."""
    ink = INK[s]
    half = Image.new("RGBA", (W * K, H * K // 2), (0, 0, 0, 0))
    d = ImageDraw.Draw(half)
    k = K
    gold, blue = (225, 175, 40, 255), (40, 70, 150, 255)
    robe = (ink[0], ink[1], ink[2], 255) if s < 2 else blue
    cx = W / 2
    # the robe, shoulders down to the middle line
    d.polygon([((cx - 52) * k, 160 * k), ((cx - 46) * k, 108 * k), ((cx - 18) * k, 96 * k), ((cx + 18) * k, 96 * k),
               ((cx + 46) * k, 108 * k), ((cx + 52) * k, 160 * k)], fill=robe)
    d.polygon([((cx - 18) * k, 96 * k), (cx * k, 132 * k), ((cx + 18) * k, 96 * k)], fill=(250, 245, 230, 255))
    # the face
    d.ellipse(((cx - 17) * k, 62 * k, (cx + 17) * k, 98 * k), fill=(245, 215, 180, 255), outline=(60, 40, 30, 255),
              width=k * 2)
    d.ellipse(((cx - 9) * k, 76 * k, (cx - 5) * k, 80 * k), fill=(30, 30, 30, 255))
    d.ellipse(((cx + 5) * k, 76 * k, (cx + 9) * k, 80 * k), fill=(30, 30, 30, 255))
    d.arc(((cx - 7) * k, 82 * k, (cx + 7) * k, 92 * k), 20, 160, fill=(150, 50, 40, 255), width=k * 2)
    if rank == "K":
        d.polygon([((cx - 20) * k, 66 * k), ((cx - 22) * k, 40 * k), ((cx - 11) * k, 52 * k), (cx * k, 34 * k),
                   ((cx + 11) * k, 52 * k), ((cx + 22) * k, 40 * k), ((cx + 20) * k, 66 * k)], fill=gold,
                  outline=(120, 80, 10, 255))
        d.polygon([((cx - 12) * k, 96 * k), ((cx + 12) * k, 96 * k), (cx * k, 116 * k)], fill=(120, 80, 50, 255))  # beard
    elif rank == "Q":
        d.chord(((cx - 22) * k, 50 * k, (cx + 22) * k, 82 * k), 180, 360, fill=gold, outline=(120, 80, 10, 255))
        for dx in (-14, 0, 14):
            d.ellipse(((cx + dx - 3) * k, 46 * k, (cx + dx + 3) * k, 52 * k), fill=(200, 30, 60, 255))
        d.arc(((cx - 24) * k, 58 * k, (cx + 24) * k, 112 * k), 100, 260, fill=(110, 70, 30, 255), width=k * 5)
        d.arc(((cx - 24) * k, 58 * k, (cx + 24) * k, 112 * k), -80, 80, fill=(110, 70, 30, 255), width=k * 5)
    else:
        d.pieslice(((cx - 22) * k, 46 * k, (cx + 26) * k, 86 * k), 180, 360, fill=robe)
        d.line(((cx + 10) * k, 56 * k, (cx + 34) * k, 34 * k), fill=gold, width=k * 3)   # a feather
    # the letter on the chest, the suit held up beside it
    glyph(half, rank, font(SERIF, 30), cx, 140, (250, 245, 230))
    glyph(half, SUITS[s], font(SANS, 28), cx - 34, 128, (250, 245, 230))
    im.alpha_composite(half, (0, 0))
    im.alpha_composite(half.rotate(180), (0, H * K // 2))
    ImageDraw.Draw(im).rectangle((44 * k, 30 * k, (W - 44) * k, (H - 30) * k), outline=ink + (255,), width=k * 2)
    ImageDraw.Draw(im).line((44 * k, H * k // 2, (W - 44) * k, H * k // 2), fill=ink + (255,), width=k)


def face(s, r):
    im = blank()
    rank = RANKS[r - 1]
    if r == 1:
        glyph(im, SUITS[s], font(SANS, 120), W / 2, H / 2, INK[s])
    elif r <= 10:
        pips(im, r, s)
    else:
        figure(im, rank, s)
    indices(im, rank, s)
    return im


def joker():
    im = blank()
    d = ImageDraw.Draw(im)
    k = K
    cx, cy = W / 2, H / 2
    # the game's cube (tools/dist/icon.png) wearing a jester's hat with three bells
    logo = Image.open(LOGO).convert("RGBA")
    side = 84 * k
    logo = logo.resize((side, side), Image.LANCZOS)
    im.alpha_composite(logo, (int(cx * k - side / 2), int((cy + 14) * k - side / 2)))
    for i, (dx, col) in enumerate(((-40, RED), (0, (40, 90, 170)), (40, (30, 130, 60)))):
        d.polygon([((cx - 30) * k, (cy - 14) * k), ((cx + dx) * k, (cy - 74) * k), ((cx + 30) * k, (cy - 14) * k)],
                  fill=col + (255,))
        d.ellipse(((cx + dx - 8) * k, (cy - 84) * k, (cx + dx + 8) * k, (cy - 68) * k), fill=(230, 180, 40, 255))
    glyph(im, "JOKER", font(SERIF, 26), cx, cy + 70, BLACK)
    jf = font(SERIF, 20)
    for flip in (False, True):
        x, y0 = (20, 30) if not flip else (W - 20, H - 30)
        for i, ch in enumerate("JOKER"):
            glyph(im, ch, jf, x, y0 + (i * 20 if not flip else -i * 20), RED, flip)
    return im


def back():
    im = Image.new("RGBA", (W * K, H * K), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((0, 0, W * K - 1, H * K - 1), radius=14 * K, fill=(250, 250, 250, 255))
    d.rounded_rectangle((10 * K, 10 * K, (W - 10) * K, (H - 10) * K), radius=8 * K, fill=(30, 55, 125, 255))
    step = 18
    for i in range(-H // step, W // step + H // step + 2):
        x = i * step
        d.line(((x) * K, 10 * K, (x + H) * K, (H + 10) * K), fill=(70, 100, 175, 255), width=2 * K)
        d.line(((x) * K, 10 * K, (x - H) * K, (H + 10) * K), fill=(70, 100, 175, 255), width=2 * K)
    frame = Image.new("RGBA", im.size, (0, 0, 0, 0))
    ImageDraw.Draw(frame).rounded_rectangle((0, 0, W * K - 1, H * K - 1), radius=14 * K, fill=(250, 250, 250, 255))
    ImageDraw.Draw(frame).rounded_rectangle((10 * K, 10 * K, (W - 10) * K, (H - 10) * K), radius=8 * K, fill=(0, 0, 0, 0))
    im.alpha_composite(frame)
    d = ImageDraw.Draw(im)
    d.ellipse(((W / 2 - 34) * K, (H / 2 - 34) * K, (W / 2 + 34) * K, (H / 2 + 34) * K), fill=(250, 250, 250, 255))
    glyph(im, "40", font(SERIF, 34), W / 2, H / 2, (30, 55, 125))
    return im


def save(im, name):
    out = Image.new("RGB", im.size, (250, 250, 250))
    out.paste(im, mask=im.split()[3])
    out.resize((W, H), Image.LANCZOS).save(os.path.join(MOD, name))


def main():
    os.makedirs(MOD, exist_ok=True)
    for s in range(4):
        for r in range(1, 14):
            save(face(s, r), f"f{s * 13 + r}.png")
    save(joker(), "f53.png")
    save(back(), "back.png")


if __name__ == "__main__":
    main()
