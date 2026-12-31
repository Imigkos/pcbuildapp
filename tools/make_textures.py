"""Draws the two picture files the game uses, plus the app icon. Run: python3 tools/make_textures.py"""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

OUT = os.path.join(os.path.dirname(__file__), '..', 'game', 'assets')
rng = np.random.default_rng(7)


def tiled_noise(n, blur):
    a = np.tile(rng.random((n, n)), (3, 3))
    im = Image.fromarray((a * 255).astype('uint8')).filter(ImageFilter.GaussianBlur(blur))
    a = np.asarray(im, float)[n:2 * n, n:2 * n]
    return np.clip((a - a.mean()) / a.std() * 0.2 + 0.5, 0, 1)


def grain(n=256):
    r, g = tiled_noise(n, 1.1), tiled_noise(n, 1.1)
    line = np.tile(rng.random((n, 1)), (3, 3 * n))
    line = np.asarray(Image.fromarray((line * 255).astype('uint8')).filter(ImageFilter.GaussianBlur(0.6)), float)[n:2 * n, n:2 * n] / 255
    b = np.clip(0.8 * line + 0.2 * tiled_noise(n, 0.8), 0, 1)
    Image.fromarray((np.stack([r, g, b], -1) * 255).astype('uint8')).save(f'{OUT}/grain.png')


def board(w=1536, h=1920):
    """Copper lines, vias and print of a motherboard, 24.4 x 30.5 cm."""
    im = Image.new('RGB', (w, h), '#141c20')
    d = ImageDraw.Draw(im)
    s = w / 24.4
    font = ImageFont.truetype(f'{OUT}/Familjen.ttf', 15)
    for _ in range(12):  # copper areas
        x, y = rng.random() * w, rng.random() * h
        d.rounded_rectangle([x, y, x + 80 + rng.random() * 260, y + 80 + rng.random() * 200], 14, fill='#182226')
    for _ in range(190):  # buses of parallel lines with 45 degree bends
        a, b = rng.random() * w, rng.random() * h
        m, flip, sg = int(4 + rng.random() * 12), rng.random() < .5, rng.choice([-1, 1])
        l1, l2, l3 = 60 + rng.random() * 330, 20 + rng.random() * 110, 40 + rng.random() * 260
        col = '#22343a' if rng.random() < .6 else '#2b4148'
        for j in range(m):
            o = j * 7
            p = [(0, o), (l1 - sg * o * .41, o), (l1 + l2 - sg * o * .41, o + sg * l2), (l1 + l2 + l3, o + sg * l2)]
            q = [((a + u, b + v) if flip else (a + v, b + u)) for u, v in p]
            d.line(q, fill=col, width=3, joint='curve')
            x, y = q[-1]
            d.ellipse([x - 4, y - 4, x + 4, y + 4], fill='#6f7f80')
            d.ellipse([x - 1.6, y - 1.6, x + 1.6, y + 1.6], fill='#0b0f11')
    for _ in range(1500):
        x, y = rng.random() * w, rng.random() * h
        d.ellipse([x - 3, y - 3, x + 3, y + 3], fill='#44575b')
    for i in range(170):  # part outlines and their numbers
        x, y, a, b = rng.random() * w, rng.random() * h, 16 + rng.random() * 34, 12 + rng.random() * 20
        d.rectangle([x, y, x + a, y + b], outline='#87989a', width=2)
        d.text((x, y - 17), 'RCLQU'[i % 5] + str(100 + int(rng.random() * 800)), font=font, fill='#93a3a4')
    for hx, hy in [(x, y) for x in (0.8, 15.5, 24.0) for y in (1.0, 16.4, 29.7)]:
        d.ellipse([(hx - .5) * s, (hy - .5) * s, (hx + .5) * s, (hy + .5) * s], fill='#b99a57')
    im.save(f'{OUT}/board.png')


def icon(n=432):
    im = Image.new('RGB', (n, n), '#15262a')
    d = ImageDraw.Draw(im)
    c, r = n / 2, n * .29
    d.rounded_rectangle([c - r * 1.18, c - r * 1.18, c + r * 1.18, c + r * 1.18], r * .32, fill='#efece4')
    d.ellipse([c - r, c - r, c + r, c + r], fill='#15262a')
    lay = Image.new('L', (n, n), 0)
    ld = ImageDraw.Draw(lay)
    for i in range(7):
        a0 = i / 7 * 2 * np.pi
        p = [(c + np.cos(a0 + .75 * t) * r * (.3 + .6 * t), c + np.sin(a0 + .75 * t) * r * (.3 + .6 * t)) for t in np.linspace(0, 1, 12)]
        q = [(c + np.cos(a0 + .55 + .85 * t) * r * (.3 + .6 * t), c + np.sin(a0 + .55 + .85 * t) * r * (.3 + .6 * t)) for t in np.linspace(1, 0, 12)]
        ld.polygon(p + q, fill=255)
    im.paste('#f0552f', mask=lay)
    d.ellipse([c - r * .33, c - r * .33, c + r * .33, c + r * .33], fill='#efece4')
    im.save(f'{OUT}/icon.png')


if __name__ == '__main__':
    grain(); board(); icon()
