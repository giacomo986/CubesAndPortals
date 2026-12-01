# The track's power-up icons and the ink blot, drawn with PIL into
# games/track/textures (track_core registers them as items, so the server
# serves them and track_game's HUD draws them with core.hud.image), and the
# icons of the timing tools, the item box tool and the track editor; and the
# paddock's fast food: its food and the faces of its blocks.
#
#   python3 tools/make_track_icons.py
import math
import os
import random

from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "games", "track", "textures")
N = 64
OUTLINE = (20, 16, 24, 255)


def canvas():
    im = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def save(im, name):
    # Drawn at 64 and kept at 32, the size of the other item pictures: the
    # atlas takes one size, and a picture of another is a red square in the bag.
    im.resize((32, 32), Image.LANCZOS).save(os.path.join(OUT, f"track_core_{name}.png"))


def boost():
    im, d = canvas()
    for k, col in enumerate([(255, 210, 60, 255), (255, 120, 40, 255)]):
        y = 14 + k * 18
        pts = [(10, y + 20), (32, y), (54, y + 20), (54, y + 30), (32, y + 12), (10, y + 30)]
        d.polygon(pts, fill=col, outline=OUTLINE, width=2)
    save(im, "item_boost")


def banana():
    im, d = canvas()
    outer = [(32 + 26 * math.cos(a), 18 + 30 * math.sin(a)) for a in [math.radians(t) for t in range(20, 161, 10)]]
    inner = [(32 + 18 * math.cos(a), 14 + 22 * math.sin(a)) for a in [math.radians(t) for t in range(160, 19, -10)]]
    d.polygon(outer + inner, fill=(250, 215, 50, 255), outline=OUTLINE, width=2)
    d.ellipse((4, 22, 13, 31), fill=(90, 60, 25, 255))
    d.ellipse((51, 22, 60, 31), fill=(90, 60, 25, 255))
    save(im, "item_banana")


def shell(name, rgb):
    im, d = canvas()
    d.ellipse((6, 40, 58, 56), fill=(245, 240, 220, 255), outline=OUTLINE, width=2)
    d.pieslice((8, 10, 56, 74), 180, 360, fill=rgb + (255,), outline=OUTLINE, width=2)
    for x, y in [(32, 20), (20, 30), (44, 30), (32, 34)]:
        d.ellipse((x - 5, y - 4, x + 5, y + 4), fill=(245, 240, 220, 255))
    save(im, name)


def blue_shell():
    # The shell, blue, with a white wing out of each side.
    im, d = canvas()
    for side in (-1, 1):
        x0 = 32 + side * 14
        d.polygon([(x0, 30), (32 + side * 31, 14), (32 + side * 29, 24), (x0, 40)],
                  fill=(250, 250, 250, 255), outline=OUTLINE)
    d.ellipse((10, 42, 54, 56), fill=(245, 240, 220, 255), outline=OUTLINE, width=2)
    d.pieslice((12, 16, 52, 72), 180, 360, fill=(30, 90, 240, 255), outline=OUTLINE, width=2)
    for x, y in [(32, 24), (22, 33), (42, 33)]:
        d.ellipse((x - 4, y - 3, x + 4, y + 3), fill=(245, 240, 220, 255))
    save(im, "item_blue")


def bullet():
    # A black bullet nose first, white eyes, flames out of its back.
    im, d = canvas()
    d.polygon([(4, 24), (16, 32), (4, 40)], fill=(255, 150, 40, 255), outline=OUTLINE)
    d.rectangle((14, 20, 40, 44), fill=(40, 40, 46, 255), outline=OUTLINE, width=2)
    d.pieslice((26, 20, 58, 44), 270, 90, fill=(40, 40, 46, 255), outline=OUTLINE, width=2)
    d.rectangle((14, 20, 18, 44), fill=(200, 200, 205, 255))
    d.ellipse((38, 25, 46, 33), fill=(250, 250, 250, 255))
    d.ellipse((41, 27, 45, 31), fill=OUTLINE)
    save(im, "item_bullet")


def star():
    im, d = canvas()
    pts = []
    for i in range(10):
        r = 28 if i % 2 == 0 else 12
        a = -math.pi / 2 + i * math.pi / 5
        pts.append((32 + r * math.cos(a), 34 + r * math.sin(a)))
    d.polygon(pts, fill=(255, 220, 60, 255), outline=OUTLINE, width=2)
    d.rectangle((26, 28, 29, 36), fill=OUTLINE)
    d.rectangle((35, 28, 38, 36), fill=OUTLINE)
    save(im, "item_star")


def bolt():
    im, d = canvas()
    pts = [(36, 4), (14, 36), (30, 36), (24, 60), (50, 24), (34, 24), (42, 4)]
    d.polygon(pts, fill=(255, 235, 80, 255), outline=OUTLINE, width=2)
    save(im, "item_bolt")


def box_tool():
    # The item box tool: the box's coloured faces and its question mark.
    im, d = canvas()
    for (x0, y0), col in zip([(6, 6), (32, 6), (6, 32), (32, 32)],
                             [(255, 70, 60), (255, 215, 40), (70, 220, 90), (70, 160, 255)]):
        d.rectangle((x0, y0, x0 + 26, y0 + 26), fill=col + (255,))
    d.rectangle((6, 6, 58, 58), outline=(245, 245, 255, 255), width=3)
    q = [".###.", "#...#", "....#", "...#.", "..#..", ".....", "..#.."]
    for r, line in enumerate(q):
        for c, ch in enumerate(line):
            if ch == "#":
                d.rectangle((17 + c * 6, 11 + r * 6, 22 + c * 6, 16 + r * 6), fill=(255, 255, 255, 255),
                            outline=OUTLINE)
    save(im, "box_tool")


def flag(name, cells):
    # A flag on a pole, its cloth `cells`: rows of colours across it.
    im, d = canvas()
    d.rectangle((10, 4, 15, 60), fill=(200, 200, 210, 255), outline=OUTLINE)
    rows, cols = len(cells), len(cells[0])
    w, h = 42 // cols, 30 // rows
    for r, line in enumerate(cells):
        for c, col in enumerate(line):
            d.rectangle((16 + c * w, 6 + r * h, 16 + (c + 1) * w, 6 + (r + 1) * h), fill=col + (255,))
    d.rectangle((16, 6, 16 + cols * w, 6 + rows * h), outline=OUTLINE, width=2)
    save(im, name)


def offroad():
    # The off-road area: grass between two opposite corners.
    im, d = canvas()
    d.rectangle((10, 10, 54, 54), fill=(90, 170, 70, 255))
    for x in range(14, 54, 8):
        for y in range(16, 54, 10):
            d.line((x, y, x + 2, y - 5), fill=(50, 120, 40, 255), width=2)
    for x0, y0, sx, sy in [(6, 6, 1, 1), (58, 58, -1, -1)]:
        d.line((x0, y0, x0 + 16 * sx, y0), fill=(255, 255, 255, 255), width=5)
        d.line((x0, y0, x0, y0 + 16 * sy), fill=(255, 255, 255, 255), width=5)
    save(im, "offroad")


def editor():
    # The track editor: a bend of road and a pencil drawing it on.
    im, d = canvas()
    d.pieslice((-40, 14, 48, 102), 270, 360, fill=(70, 72, 84, 255), outline=OUTLINE, width=2)
    d.pieslice((-14, 40, 22, 76), 270, 360, fill=(0, 0, 0, 0))
    for a in range(272, 360, 12):
        x = 4 + 38 * math.cos(math.radians(a))
        y = 58 + 38 * math.sin(math.radians(a))
        d.rectangle((x - 2, y - 2, x + 2, y + 2), fill=(230, 60, 50, 255))
    d.polygon([(40, 4), (60, 24), (34, 50), (14, 30)], fill=(250, 200, 60, 255), outline=OUTLINE)
    d.polygon([(14, 30), (34, 50), (8, 56)], fill=(240, 220, 180, 255), outline=OUTLINE)
    save(im, "editor")


def blot(size, seed):
    random.seed(seed)
    s = size / 128
    im = Image.new("L", (size, size), 0)
    d = ImageDraw.Draw(im)

    def disc(x, y, r):
        d.ellipse(((x - r) * s, (y - r) * s, (x + r) * s, (y + r) * s), fill=255)
    disc(64, 64, 34)
    for _ in range(9):
        a, r = random.uniform(0, 2 * math.pi), random.uniform(30, 44)
        disc(64 + math.cos(a) * r, 64 + math.sin(a) * r, random.uniform(7, 14))
    for _ in range(7):
        a, r = random.uniform(0, 2 * math.pi), random.uniform(50, 58)
        disc(64 + math.cos(a) * r, 64 + math.sin(a) * r, random.uniform(3, 6))
    out = Image.new("RGBA", (size, size), (18, 12, 30, 0))
    out.putalpha(im.filter(ImageFilter.GaussianBlur(1.2 * s)))
    return out


def sandwich():
    im, d = canvas()
    d.polygon([(8, 40), (32, 20), (56, 40), (32, 54)], fill=(232, 190, 120, 255), outline=OUTLINE, width=2)
    d.polygon([(8, 34), (32, 14), (56, 34), (32, 48)], fill=(90, 180, 70, 255), outline=OUTLINE, width=2)
    d.polygon([(8, 30), (32, 12), (56, 30), (32, 44)], fill=(210, 70, 60, 255))
    d.polygon([(8, 26), (32, 6), (56, 26), (32, 40)], fill=(240, 205, 140, 255), outline=OUTLINE, width=2)
    save(im, "sandwich")


def snack_stand():
    # A block's face: a striped awning over a counter.
    im, d = canvas()
    d.rectangle([0, 0, N, N], fill=(150, 100, 60, 255))
    for k in range(8):
        d.rectangle([k * 8, 0, k * 8 + 7, 22], fill=(230, 60, 50, 255) if k % 2 == 0 else (245, 240, 230, 255))
    d.rectangle([4, 30, N - 5, 40], fill=(240, 205, 140, 255), outline=OUTLINE, width=2)
    save(im, "snack_stand")


def burger(d, cx, cy, w):
    # Bun, lettuce, cheese, patty, bun: w wide around (cx, cy).
    h = w * 0.62
    x0, x1 = cx - w / 2, cx + w / 2
    y0 = cy - h / 2
    d.chord([x0, y0, x1, y0 + h * 0.9], 180, 360, fill=(226, 150, 60, 255), outline=OUTLINE, width=2)
    d.rectangle([x0, y0 + h * 0.45, x1, y0 + h * 0.58], fill=(90, 180, 70, 255))
    d.polygon([(x0 + 2, y0 + h * 0.55), (x1 - 2, y0 + h * 0.55), (cx, y0 + h * 0.78)], fill=(250, 200, 40, 255))
    d.rectangle([x0 + 1, y0 + h * 0.6, x1 - 1, y0 + h * 0.8], fill=(110, 60, 36, 255), outline=OUTLINE, width=2)
    d.rounded_rectangle([x0, y0 + h * 0.8, x1, y0 + h], radius=4, fill=(226, 150, 60, 255), outline=OUTLINE, width=2)
    for k in range(4):
        sx = x0 + w * (0.25 + 0.17 * k)
        d.ellipse([sx, y0 + h * 0.15, sx + 3, y0 + h * 0.15 + 2], fill=(250, 240, 210, 255))


def burger_icon():
    im, d = canvas()
    burger(d, 32, 34, 54)
    save(im, "burger")


def fries(d, cx, cy, w):
    # A red box of fries.
    h = w * 1.1
    for k in range(7):
        x = cx - w * 0.36 + k * w * 0.12
        top = cy - h / 2 + (k % 3) * 3
        d.rectangle([x, top, x + w * 0.09, cy], fill=(250, 210, 70, 255), outline=(190, 140, 30, 255))
    d.polygon([(cx - w / 2, cy - h * 0.05), (cx + w / 2, cy - h * 0.05), (cx + w * 0.38, cy + h / 2),
               (cx - w * 0.38, cy + h / 2)], fill=(215, 40, 36, 255), outline=OUTLINE, width=2)
    d.ellipse([cx - 5, cy + h * 0.08, cx + 5, cy + h * 0.25], fill=(250, 196, 30, 255))


def fries_icon():
    im, d = canvas()
    fries(d, 32, 30, 40)
    save(im, "fries")


def soda(d, cx, cy, w):
    # A paper cup with a lid and a straw.
    h = w * 1.4
    d.line([(cx + 2, cy - h / 2 - 8), (cx + 8, cy - h / 2 - 16)], fill=(240, 240, 240, 255), width=4)
    d.polygon([(cx - w / 2, cy - h / 2 + 6), (cx + w / 2, cy - h / 2 + 6), (cx + w * 0.38, cy + h / 2),
               (cx - w * 0.38, cy + h / 2)], fill=(245, 240, 232, 255), outline=OUTLINE, width=2)
    d.rectangle([cx - w * 0.44, cy - h * 0.05, cx + w * 0.44, cy + h * 0.15], fill=(215, 40, 36, 255))
    d.rounded_rectangle([cx - w / 2 - 2, cy - h / 2, cx + w / 2 + 2, cy - h / 2 + 7], radius=3,
                        fill=(200, 200, 205, 255), outline=OUTLINE, width=2)


def soda_icon():
    im, d = canvas()
    soda(d, 32, 36, 30)
    save(im, "soda")


def face(rgb):
    im = Image.new("RGBA", (N, N), rgb + (255,))
    return im, ImageDraw.Draw(im)


def fast_food_blocks():
    # The sign on the roof: a burger on yellow, a red rim.
    im, d = face((250, 196, 30))
    d.rectangle([0, 0, N - 1, N - 1], outline=(200, 40, 36, 255), width=4)
    burger(d, 32, 32, 46)
    save(im, "burger_sign")
    # The menu board: four pictures on black, a price line under each.
    im, d = face((28, 28, 32))
    d.rectangle([0, 0, N - 1, N - 1], outline=(200, 40, 36, 255), width=3)
    burger(d, 17, 15, 20)
    fries(d, 47, 15, 14)
    soda(d, 17, 43, 11)
    d.polygon([(38, 46), (47, 39), (56, 46), (47, 51)], fill=(240, 205, 140, 255))
    for y in (27, 55):
        for x in (8, 38):
            d.rectangle([x, y, x + 18, y + 2], fill=(250, 196, 30, 255))
    save(im, "menu_board")
    # DRIVE THRU across three blocks of the arch, white on red.
    wide = Image.new("RGBA", (3 * N, N), (200, 40, 36, 255))
    wd = ImageDraw.Draw(wide)
    wd.rectangle([0, 0, 3 * N - 1, N - 1], outline=(250, 196, 30, 255), width=4)
    letters = "DRIVE THRU"
    glyph = {
        "D": ["110", "101", "101", "101", "110"], "R": ["110", "101", "110", "101", "101"],
        "I": ["111", "010", "010", "010", "111"], "V": ["101", "101", "101", "101", "010"],
        "E": ["111", "100", "110", "100", "111"], "T": ["111", "010", "010", "010", "010"],
        "H": ["101", "101", "111", "101", "101"], "U": ["101", "101", "101", "101", "111"],
        " ": ["000"] * 5,
    }
    px = 4
    x = (3 * N - len(letters) * 4 * px) // 2
    for ch in letters:
        for r, row in enumerate(glyph[ch]):
            for c, on in enumerate(row):
                if on == "1":
                    wd.rectangle([x + c * px, 22 + r * px, x + c * px + px - 1, 22 + r * px + px - 1],
                                 fill=(250, 248, 240, 255))
        x += 4 * px
    for k in range(3):
        save(wide.crop((k * N, 0, (k + 1) * N, N)), ("drive_thru_left", "drive_thru_middle", "drive_thru_right")[k])
    # The floor: black and white checks.
    im, d = face((235, 232, 226))
    for i in range(4):
        for j in range(4):
            if (i + j) % 2 == 0:
                d.rectangle([i * 16, j * 16, i * 16 + 15, j * 16 + 15], fill=(40, 40, 44, 255))
    save(im, "checkered_floor")
    # The lane: asphalt with a yellow dash, and its red and white kerb.
    im, d = face((60, 62, 68))
    rnd = random.Random(7)
    for _ in range(140):
        x, y = rnd.randrange(N), rnd.randrange(N)
        g = rnd.randrange(50, 90)
        d.point((x, y), fill=(g, g, g + 4, 255))
    d.rectangle([28, 8, 35, 28], fill=(250, 196, 30, 255))
    d.rectangle([28, 40, 35, 60], fill=(250, 196, 30, 255))
    save(im, "drive_thru_lane")
    im, d = face((240, 236, 228))
    for k in range(4):
        if k % 2 == 0:
            d.rectangle([k * 16, 0, k * 16 + 15, N - 1], fill=(215, 45, 40, 255))
    save(im, "kerb")
    # The kitchen: a grill, a fryer, a drinks fountain.
    im, d = face((60, 60, 64))
    for y in range(6, N, 10):
        d.rectangle([4, y, N - 5, y + 3], fill=(30, 30, 32, 255))
    d.rectangle([12, 14, 30, 20], fill=(110, 60, 36, 255))
    d.rectangle([36, 34, 54, 40], fill=(110, 60, 36, 255))
    save(im, "grill")
    im, d = face((190, 195, 200))
    d.rectangle([6, 8, N - 7, 30], fill=(200, 160, 50, 255), outline=(90, 90, 96, 255), width=3)
    d.rectangle([14, 36, 50, 56], outline=(90, 90, 96, 255), width=3)
    save(im, "fryer")
    im, d = face((60, 120, 200))
    d.rectangle([4, 4, N - 5, 24], fill=(215, 40, 36, 255))
    for x in (14, 30, 46):
        d.rectangle([x - 3, 28, x + 3, 38], fill=(200, 200, 205, 255))
    d.rectangle([4, 50, N - 5, 58], fill=(40, 40, 44, 255))
    save(im, "drinks_fountain")
    # Glass: a pale pane in a white frame.
    im = Image.new("RGBA", (N, N), (170, 210, 230, 90))
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, N - 1, N - 1], outline=(240, 240, 240, 255), width=4)
    d.line([(14, 50), (30, 14)], fill=(255, 255, 255, 150), width=3)
    save(im, "shop_window")


if __name__ == "__main__":
    boost()
    banana()
    shell("item_shell", (60, 190, 80))
    shell("item_homing", (225, 50, 40))
    star()
    bolt()
    blue_shell()
    bullet()
    k, w = (20, 20, 24), (245, 245, 245)
    flag("start_line", [[k, w, k, w], [w, k, w, k], [k, w, k, w]])
    flag("checkpoint", [[(250, 210, 40)], [(60, 130, 240)]])
    offroad()
    box_tool()
    editor()
    sandwich()
    snack_stand()
    burger_icon()
    fries_icon()
    soda_icon()
    fast_food_blocks()
    save(blot(N, 3), "item_ink")
    save(blot(N, 7), "ink_blot")
    print("track icons written to", os.path.normpath(OUT))
