#!/usr/bin/env python3
"""
Genera los FONDOS y RETRATOS PLACEHOLDER del juego (pixel art 320x180 y 96x96).

Son dibujos procedurales simples para que el juego se vea completo mientras se
producen las ilustraciones definitivas. Para reemplazar uno, basta con poner un
PNG con el mismo nombre en assets/backgrounds/ o assets/portraits/ (idealmente
320x180 para fondos y 96x96 para retratos, igual que la portada y los sprites).

Uso:  python3 tools/generar_placeholders.py            # solo crea los que falten
      python3 tools/generar_placeholders.py --forzar   # pisa el arte actual
"""
import math
import os
import random

from PIL import Image, ImageDraw

W, H = 320, 180
RAIZ = os.path.join(os.path.dirname(__file__), "..", "assets")
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]


def mezcla(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def degradado(img, y0, y1, colores, pasos=6):
    """Degradado vertical cuantizado con dithering ordenado (look pixel art)."""
    px = img.load()
    for y in range(y0, y1):
        t = (y - y0) / max(1, (y1 - y0 - 1))
        for x in range(img.width):
            tt = t + (BAYER[y % 4][x % 4] / 16 - 0.5) / pasos
            tt = min(max(tt, 0), 1)
            tq = round(tt * pasos) / pasos
            seg = tq * (len(colores) - 1)
            i = min(int(seg), len(colores) - 2)
            px[x, y] = mezcla(colores[i], colores[i + 1], seg - i)


def montanas(d, rnd, base, alto, color, rugosidad=0.6, nieve=None):
    pts = [(0, H)]
    n = 24
    alturas = [rnd.random() for _ in range(n + 1)]
    for _ in range(2):
        alturas = [(alturas[max(i - 1, 0)] + alturas[i] * 2 + alturas[min(i + 1, n)]) / 4
                   for i in range(n + 1)]
    for i in range(n + 1):
        x = i * W / n
        y = base - alto * (alturas[i] * rugosidad + (1 - rugosidad) * 0.5) * 1.6
        pts.append((x, y))
    pts.append((W, H))
    d.polygon(pts, fill=color)
    if nieve:
        for i in range(1, n):
            x, y = pts[i + 1]
            if y < base - alto * 0.55:
                d.polygon([(x - 6, y + 6), (x, y), (x + 6, y + 6)], fill=nieve)


def mar(img, d, y0, c1, c2, brillo, rnd, olas=40):
    degradado(img, y0, H, [c1, c2], pasos=4)
    for _ in range(olas):
        x = rnd.randrange(W)
        y = rnd.randrange(y0 + 2, H)
        largo = rnd.randrange(3, 10 + (y - y0) // 4)
        d.line([(x, y), (x + largo, y)], fill=brillo)


def estrellas(d, rnd, n, y_max, colores=((240, 236, 220), (180, 190, 230))):
    for _ in range(n):
        x, y = rnd.randrange(W), rnd.randrange(y_max)
        c = rnd.choice(colores)
        d.point((x, y), fill=c)
        if rnd.random() < 0.08:
            d.point((x + 1, y), fill=c)
            d.point((x - 1, y), fill=c)
            d.point((x, y + 1), fill=c)
            d.point((x, y - 1), fill=c)


def luna(d, x, y, r, c, sombra=None):
    d.ellipse([x - r, y - r, x + r, y + r], fill=c)
    if sombra:
        d.ellipse([x - r + r // 2, y - r - 1, x + r + r // 2, y + r - 1], fill=sombra)


def casa_vikinga(d, x, base, ancho, alto, pared, techo, luz=None):
    d.rectangle([x, base - alto, x + ancho, base], fill=pared)
    d.polygon([(x - 4, base - alto), (x + ancho // 2, base - alto - ancho // 2 - 4),
               (x + ancho + 4, base - alto)], fill=techo)
    # cuernos del techo
    d.line([(x + ancho // 2, base - alto - ancho // 2 - 4), (x + ancho // 2 - 3, base - alto - ancho // 2 - 9)], fill=techo)
    d.line([(x + ancho // 2, base - alto - ancho // 2 - 4), (x + ancho // 2 + 3, base - alto - ancho // 2 - 9)], fill=techo)
    puerta = max(3, ancho // 6)
    d.rectangle([x + ancho // 2 - puerta // 2, base - alto // 2 - 2, x + ancho // 2 + puerta // 2, base],
                fill=luz or mezcla(pared, (0, 0, 0), 0.5))


def pino(d, x, base, alto, color, sombra=None):
    for i in range(4):
        y = base - alto + i * alto // 5
        w = (i + 2) * alto // 9
        d.polygon([(x - w, y + alto // 4), (x, y), (x + w, y + alto // 4)], fill=color)
    d.rectangle([x - 1, base - alto // 6, x + 1, base], fill=sombra or color)


def roble(d, x, base, alto, copa, tronco):
    d.rectangle([x - 3, base - alto // 2, x + 3, base], fill=tronco)
    r = alto // 3
    for dx, dy in ((-r // 2, 0), (r // 2, 0), (0, -r // 2), (0, r // 4)):
        d.ellipse([x + dx - r, base - alto + dy, x + dx + r, base - alto + dy + 2 * r], fill=copa)


def palmera(d, x, base, alto, color):
    for i in range(alto):
        d.point((x + int(math.sin(i / 9) * 3), base - i), fill=color)
        d.point((x + 1 + int(math.sin(i / 9) * 3), base - i), fill=color)
    cx, cy = x + int(math.sin(alto / 9) * 3), base - alto
    for ang in (-150, -120, -60, -30, -90, 200, -10):
        a = math.radians(ang)
        for j in range(16):
            caida = (j / 16) ** 2 * 6
            d.point((cx + math.cos(a) * j, cy + math.sin(a) * j + caida), fill=color)
            d.point((cx + math.cos(a) * j, cy + math.sin(a) * j + caida + 1), fill=color)


def columna(d, x, base, alto, color, sombra, rota=False):
    d.rectangle([x - 5, base - alto, x + 5, base], fill=color)
    for i in range(-3, 4, 3):
        d.line([(x + i, base - alto + 4), (x + i, base - 3)], fill=sombra)
    if not rota:
        d.rectangle([x - 8, base - alto - 4, x + 8, base - alto], fill=color)
    else:
        d.polygon([(x - 5, base - alto), (x + 5, base - alto - 6), (x + 5, base - alto)], fill=color)
    d.rectangle([x - 8, base - 3, x + 8, base], fill=sombra)


def cupula(d, x, base, ancho, alto, color, sombra):
    d.rectangle([x - ancho // 2, base - alto, x + ancho // 2, base], fill=color)
    r = ancho // 2 - 2
    d.ellipse([x - r, base - alto - r, x + r, base - alto + r], fill=color)
    d.line([(x, base - alto - r - 6), (x, base - alto - r)], fill=sombra)
    for i in range(-ancho // 2 + 4, ancho // 2 - 2, 7):
        d.rectangle([x + i, base - alto + 6, x + i + 2, base - alto + 12], fill=sombra)


def minarete(d, x, base, alto, color, sombra):
    d.rectangle([x - 3, base - alto, x + 3, base], fill=color)
    d.rectangle([x - 5, base - alto * 2 // 3, x + 5, base - alto * 2 // 3 + 2], fill=sombra)
    d.polygon([(x - 3, base - alto), (x, base - alto - 8), (x + 3, base - alto)], fill=color)


def barco(d, x, base, escala, casco, vela, rayas):
    s = escala
    d.polygon([(x - 26 * s, base - 6 * s), (x + 26 * s, base - 6 * s), (x + 20 * s, base),
               (x - 20 * s, base)], fill=casco)
    d.line([(x - 26 * s, base - 6 * s), (x - 30 * s, base - 13 * s)], fill=casco, width=max(1, int(2 * s)))
    d.line([(x + 26 * s, base - 6 * s), (x + 30 * s, base - 13 * s)], fill=casco, width=max(1, int(2 * s)))
    d.line([(x, base - 6 * s), (x, base - 40 * s)], fill=casco, width=max(1, int(s)))
    d.rectangle([x - 15 * s, base - 37 * s, x + 15 * s, base - 14 * s], fill=vela)
    if rayas:
        for i in range(-15, 15, 6):
            d.rectangle([x + i * s, base - 37 * s, x + (i + 3) * s, base - 14 * s], fill=rayas)


def fuego(d, rnd, x, base, ancho, alto):
    for i in range(ancho * 3):
        fx = x + rnd.randrange(-ancho // 2, ancho // 2 + 1)
        h = rnd.randrange(alto // 3, alto)
        t = rnd.random()
        c = mezcla((255, 220, 120), (200, 60, 20), t)
        d.line([(fx, base), (fx, base - h * (1 - abs(fx - x) / (ancho / 2 + 1)))], fill=c)


def brillo(img, x, y, r, color, fuerza=0.5):
    px = img.load()
    for yy in range(max(0, y - r), min(H, y + r)):
        for xx in range(max(0, x - r), min(W, x + r)):
            dd = math.hypot(xx - x, yy - y) / r
            if dd < 1:
                t = (1 - dd) ** 2 * fuerza
                t = round((t + (BAYER[yy % 4][xx % 4] / 16 - 0.5) * 0.15) * 5) / 5
                if t > 0:
                    px[xx, yy] = mezcla(px[xx, yy], color, min(t, 1))


def vineta(img, fuerza=0.55):
    px = img.load()
    for y in range(H):
        for x in range(W):
            dd = math.hypot((x - W / 2) / (W / 2), (y - H / 2) / (H / 2))
            t = max(0, dd - 0.75) * fuerza * 2
            t = round((t + (BAYER[y % 4][x % 4] / 16 - 0.5) * 0.12) * 5) / 5
            if t > 0:
                px[x, y] = mezcla(px[x, y], (10, 8, 8), min(t, 0.85))


def humo(d, rnd, x, base, alto, color):
    for i in range(alto // 3):
        r = 3 + i // 2
        d.ellipse([x + int(math.sin(i / 3) * 4 + i) - r, base - i * 3 - r,
                   x + int(math.sin(i / 3) * 4 + i) + r, base - i * 3 + r], fill=color)


# ---------------------------------------------------------------- escenas

def lienzo():
    img = Image.new("RGB", (W, H))
    return img, ImageDraw.Draw(img)


def esc_salon(rnd):
    img, d = lienzo()
    degradado(img, 0, H, [(40, 26, 20), (70, 42, 28), (30, 20, 16)])
    for x in range(10, W, 50):
        d.rectangle([x, 0, x + 10, H], fill=(52, 34, 24))
        d.rectangle([x + 2, 0, x + 4, H], fill=(64, 42, 30))
    d.polygon([(0, 30), (W // 2, 0), (W, 30), (W, 36), (W // 2, 6), (0, 36)], fill=(36, 24, 18))
    for x in (40, 280):
        d.ellipse([x - 18, 60, x + 18, 96], fill=(120, 40, 30))
        d.ellipse([x - 12, 66, x + 12, 90], fill=(160, 110, 50))
        d.line([(x, 66), (x, 90)], fill=(90, 30, 24))
        d.line([(x - 12, 78), (x + 12, 78)], fill=(90, 30, 24))
    d.rectangle([0, 140, W, H], fill=(34, 24, 18))
    fuego(d, rnd, W // 2, 150, 40, 30)
    brillo(img, W // 2, 140, 110, (255, 150, 60), 0.6)
    for x in range(30, W, 26):
        if abs(x - W // 2) > 40:
            h = rnd.randrange(18, 26)
            d.ellipse([x - 6, 150 - h - 8, x + 6, 150 - h + 4], fill=(22, 16, 14))
            d.rectangle([x - 8, 150 - h, x + 8, 160], fill=(22, 16, 14))
    vineta(img)
    return img


def esc_casa_noche(rnd):
    img, d = lienzo()
    degradado(img, 0, H, [(24, 18, 22), (40, 28, 26), (20, 16, 16)])
    d.rectangle([0, 130, W, H], fill=(36, 26, 20))
    d.rectangle([200, 40, 250, 90], fill=(20, 24, 50))
    estrellas_d = ImageDraw.Draw(img)
    for _ in range(14):
        estrellas_d.point((rnd.randrange(202, 248), rnd.randrange(42, 88)), fill=(200, 210, 240))
    d.rectangle([224, 40, 226, 90], fill=(50, 34, 26))
    d.rectangle([200, 64, 250, 66], fill=(50, 34, 26))
    d.rectangle([40, 100, 160, 132], fill=(60, 40, 28))
    d.rectangle([44, 96, 156, 104], fill=(80, 54, 36))
    d.rectangle([90, 120, 110, 160], fill=(46, 32, 24))
    fuego(d, rnd, 290, 150, 18, 14)
    brillo(img, 100, 100, 90, (255, 170, 80), 0.45)
    d.ellipse([92, 84, 108, 100], fill=(255, 220, 140))
    vineta(img, 0.8)
    return img


def esc_sueno(rnd):
    img, d = lienzo()
    degradado(img, 0, H, [(60, 8, 8), (150, 30, 20), (230, 110, 40)])
    for _ in range(18):
        x = rnd.randrange(-20, W)
        y = rnd.randrange(0, 80)
        d.ellipse([x, y, x + rnd.randrange(40, 90), y + rnd.randrange(6, 14)], fill=(110, 20, 16))
    base = 150
    x = 0
    while x < W:
        tipo = rnd.choice(["casa", "cupula", "columna", "minarete"])
        if tipo == "casa":
            casa_vikinga(d, x, base, 24, 14, (30, 12, 10), (24, 10, 8), (255, 120, 40))
            x += 34
        elif tipo == "cupula":
            cupula(d, x + 14, base, 26, 16, (30, 12, 10), (60, 20, 14))
            x += 34
        elif tipo == "columna":
            columna(d, x + 6, base, 30, (30, 12, 10), (50, 18, 12))
            x += 18
        else:
            minarete(d, x + 4, base, 40, (30, 12, 10), (50, 18, 12))
            x += 14
    d.rectangle([0, base, W, H], fill=(20, 8, 8))
    for _ in range(10):
        fuego(d, rnd, rnd.randrange(W), base, 14, rnd.randrange(14, 30))
    vineta(img, 0.8)
    return img


def esc_aldea_llamas(rnd):
    img, d = lienzo()
    degradado(img, 0, 120, [(30, 6, 6), (140, 30, 16), (220, 90, 30)])
    montanas(d, rnd, 120, 40, (40, 14, 12))
    d.rectangle([0, 120, W, H], fill=(26, 12, 10))
    for x in range(10, W - 20, 52):
        casa_vikinga(d, x, 150, 34, 18, (34, 16, 12), (24, 10, 8))
        fuego(d, rnd, x + 17, 132 - 17, 30, 34)
        humo(d, rnd, x + 17, 90, 40, (50, 24, 20))
    vineta(img)
    return img


def esc_casa_ralf(rnd):
    img, d = lienzo()
    degradado(img, 0, H, [(26, 20, 24), (48, 34, 30), (24, 18, 16)])
    d.rectangle([0, 132, W, H], fill=(38, 28, 22))
    for y in (40, 70):
        d.rectangle([20, y, 120, y + 3], fill=(70, 48, 32))
        for i in range(24, 116, 9):
            d.rectangle([i, y - rnd.randrange(8, 14), i + 5, y], fill=rnd.choice([(110, 40, 30), (60, 70, 90), (130, 100, 50)]))
    d.rectangle([150, 112, 200, 132], fill=(80, 50, 30))
    d.rectangle([152, 104, 198, 114], fill=(110, 70, 40))
    d.rectangle([168, 104, 182, 114], fill=(200, 160, 70))
    fuego(d, rnd, 260, 140, 30, 26)
    d.rectangle([236, 140, 284, 146], fill=(60, 50, 50))
    brillo(img, 260, 120, 120, (255, 150, 60), 0.55)
    for x, y in ((40, 100), (300, 60), (220, 30)):
        d.text((x, y), "ᚱ", fill=(200, 150, 80))
    vineta(img, 0.7)
    return img


def esc_mar_gris(rnd):
    img, d = lienzo()
    degradado(img, 0, 100, [(90, 96, 104), (140, 144, 146)])
    montanas(d, rnd, 100, 16, (100, 104, 110))
    mar(img, d, 100, (70, 80, 90), (40, 48, 56), (120, 130, 140), rnd)
    barco(d, 230, 106, 0.5, (40, 34, 30), (150, 140, 120), None)
    vineta(img)
    return img


def esc_muelle(rnd):
    img, d = lienzo()
    degradado(img, 0, 100, [(110, 140, 170), (200, 190, 170), (240, 200, 150)])
    montanas(d, rnd, 96, 34, (110, 120, 140), nieve=(230, 235, 240))
    mar(img, d, 96, (60, 90, 110), (30, 50, 70), (150, 180, 200), rnd)
    d.rectangle([0, 120, 140, 128], fill=(90, 60, 40))
    for x in range(6, 140, 22):
        d.rectangle([x, 120, x + 4, H], fill=(70, 46, 30))
    barco(d, 200, 128, 1.2, (60, 40, 28), (220, 210, 190), (170, 50, 40))
    for x in range(20, 120, 18):
        d.rectangle([x, 106, x + 6, 120], fill=(40, 30, 26))
        d.ellipse([x, 99, x + 6, 106], fill=(40, 30, 26))
    vineta(img, 0.4)
    return img


def esc_tormenta(rnd):
    img, d = lienzo()
    degradado(img, 0, 100, [(14, 16, 24), (40, 46, 60), (30, 34, 44)])
    for _ in range(16):
        x = rnd.randrange(-30, W)
        y = rnd.randrange(0, 70)
        d.ellipse([x, y, x + rnd.randrange(50, 110), y + rnd.randrange(10, 22)], fill=(24, 28, 38))
    x, y = 250, 0
    pts = [(x, y)]
    while y < 90:
        x += rnd.randrange(-10, 10)
        y += rnd.randrange(6, 14)
        pts.append((x, y))
    d.line(pts, fill=(230, 230, 255), width=2)
    for i in range(0, W):
        y = 100 + int(math.sin(i / 14) * 10 + math.sin(i / 5) * 3)
        d.line([(i, y), (i, H)], fill=(24, 34, 44))
        d.line([(i, y), (i, y + 2)], fill=(150, 170, 190))
    barco(d, 130, 120, 1.1, (40, 30, 24), (160, 150, 130), (110, 40, 34))
    d.polygon([(60, H), (100, 120), (150, 110), (210, 128), (260, H)], fill=(20, 30, 40))
    for _ in range(140):
        x, y = rnd.randrange(W), rnd.randrange(H)
        d.line([(x, y), (x - 3, y + 7)], fill=(120, 130, 150))
    vineta(img)
    return img


def esc_mar_amanecer(rnd):
    img, d = lienzo()
    degradado(img, 0, 100, [(80, 90, 150), (230, 150, 120), (255, 210, 150)])
    luna(d, 160, 100, 20, (255, 230, 170))
    mar(img, d, 100, (110, 110, 150), (40, 50, 90), (255, 220, 170), rnd, 70)
    barco(d, 90, 132, 1.0, (50, 36, 30), (220, 200, 180), (170, 60, 50))
    vineta(img, 0.4)
    return img


def esc_aldea_klas(rnd):
    img, d = lienzo()
    degradado(img, 0, 110, [(70, 110, 160), (160, 190, 210), (220, 220, 210)])
    montanas(d, rnd, 108, 40, (90, 110, 130), nieve=(240, 240, 245))
    d.rectangle([0, 108, W, H], fill=(80, 110, 70))
    degradado(img, 140, H, [(90, 120, 70), (60, 80, 50)], pasos=3)
    colores = [(170, 60, 50), (60, 100, 150), (200, 160, 60), (90, 140, 90), (150, 80, 140)]
    for i, x in enumerate(range(6, W - 20, 44)):
        casa_vikinga(d, x, 140 + (i % 2) * 8, 30, 16, colores[i % len(colores)], (70, 50, 36), (60, 40, 30))
    vineta(img, 0.4)
    return img


def esc_bosque(rnd):
    img, d = lienzo()
    degradado(img, 0, H, [(20, 34, 26), (40, 60, 40), (20, 30, 20)])
    for capa, (color, alto) in enumerate([((30, 50, 36), 120), ((24, 40, 28), 140), ((16, 28, 20), 170)]):
        for _ in range(14 - capa * 3):
            x = rnd.randrange(-10, W + 10)
            pino(d, x, H - 10 + capa * 6, alto + rnd.randrange(-20, 20), color)
    px = img.load()
    for x0 in (70, 240):
        for y in range(0, H):
            for i in range(14):
                x = x0 + i + y // 3
                if 0 <= x < W and (x + y) % 3 == 0 and BAYER[y % 4][x % 4] < 7:
                    px[x, y] = mezcla(px[x, y], (150, 190, 130), 0.35)
    d.rectangle([0, 160, W, H], fill=(24, 34, 22))
    roble(d, 160, 168, 80, (40, 70, 40), (50, 36, 24))
    vineta(img, 0.8)
    return img


def esc_italia(rnd):
    img, d = lienzo()
    degradado(img, 0, 90, [(90, 160, 220), (190, 220, 235)])
    mar(img, d, 90, (60, 180, 190), (30, 120, 150), (200, 240, 240), rnd, 30)
    d.rectangle([0, 120, W, H], fill=(200, 170, 120))
    for x in range(140, W, 30):
        h = rnd.randrange(30, 60)
        c = rnd.choice([(230, 200, 150), (220, 160, 110), (240, 220, 180)])
        d.rectangle([x, 120 - h, x + 26, 124], fill=c)
        d.polygon([(x - 2, 120 - h), (x + 13, 120 - h - 8), (x + 28, 120 - h)], fill=(180, 80, 50))
        for wy in range(120 - h + 6, 116, 12):
            d.rectangle([x + 6, wy, x + 10, wy + 6], fill=(80, 60, 50))
            d.rectangle([x + 16, wy, x + 20, wy + 6], fill=(80, 60, 50))
    d.rectangle([20, 140, 130, 146], fill=(140, 90, 50))
    d.rectangle([24, 146, 28, 170], fill=(110, 70, 40))
    d.rectangle([122, 146, 126, 170], fill=(110, 70, 40))
    for x in range(30, 124, 16):
        d.ellipse([x, 132, x + 10, 140], fill=rnd.choice([(240, 230, 210), (200, 60, 40), (120, 140, 60)]))
    for x in (40, 70):
        d.polygon([(x, 120), (x + 6, 100), (x + 12, 120)], fill=(170, 110, 60))
    vineta(img, 0.35)
    return img


def esc_grecia(rnd):
    img, d = lienzo()
    degradado(img, 0, 110, [(110, 170, 220), (230, 220, 200)])
    montanas(d, rnd, 110, 24, (160, 150, 130))
    d.rectangle([0, 130, W, H], fill=(190, 170, 120))
    degradado(img, 130, H, [(200, 180, 130), (150, 130, 90)], pasos=3)
    d.rectangle([60, 46, 260, 54], fill=(220, 210, 190))
    for i, x in enumerate(range(70, 260, 30)):
        columna(d, x, 134, 80 if i != 4 else 50, (230, 220, 200), (180, 170, 150), rota=(i == 4))
    for _ in range(30):
        x = rnd.randrange(W)
        d.line([(x, 160), (x + rnd.randrange(-3, 4), 150)], fill=(90, 120, 60))
        d.point((x, 149), fill=(220, 200, 90))
    vineta(img, 0.35)
    return img


def esc_frontera(rnd):
    img, d = lienzo()
    degradado(img, 0, 120, [(140, 110, 140), (230, 170, 120)])
    d.rectangle([0, 50, W, 150], fill=(170, 140, 100))
    for x in range(0, W, 16):
        d.rectangle([x, 42, x + 9, 50], fill=(170, 140, 100))
    for y in range(58, 150, 10):
        off = 0 if (y // 10) % 2 else 8
        for x in range(-off, W, 16):
            d.rectangle([x, y, x + 15, y + 9], outline=(140, 112, 80))
    d.rectangle([130, 80, 190, 150], fill=(60, 40, 30))
    d.ellipse([130, 60, 190, 100], fill=(60, 40, 30))
    for x in (110, 210):
        d.rectangle([x - 2, 96, x + 2, 150], fill=(40, 30, 24))
        d.line([(x, 96), (x, 70)], fill=(160, 160, 170))
    d.rectangle([0, 150, W, H], fill=(150, 120, 80))
    for x in (40, 280):
        d.rectangle([x - 12, 20, x + 12, 150], fill=(160, 128, 90))
        d.polygon([(x - 14, 20), (x, 4), (x + 14, 20)], fill=(120, 60, 40))
    vineta(img, 0.4)
    return img


def esc_bagdad(rnd):
    img, d = lienzo()
    degradado(img, 0, 120, [(230, 140, 80), (250, 210, 150)])
    luna(d, 260, 40, 14, (255, 240, 200))
    x = 0
    for _ in range(9):
        if rnd.random() < 0.5:
            cupula(d, x + 20, 120, 36, 26, (200, 150, 90), (170, 110, 60))
            x += 40
        else:
            minarete(d, x + 6, 120, 60, (210, 160, 100), (170, 110, 60))
            x += 18
    d.rectangle([0, 120, W, H], fill=(170, 110, 70))
    for i, x in enumerate(range(0, W, 46)):
        c = [(170, 40, 40), (40, 90, 140), (200, 150, 50), (120, 40, 100)][i % 4]
        d.polygon([(x, 120), (x + 23, 108), (x + 46, 120)], fill=c)
        d.rectangle([x + 2, 120, x + 4, 150], fill=(90, 60, 40))
        d.rectangle([x + 4, 136, x + 42, 144], fill=(120, 80, 50))
        for j in range(x + 8, x + 40, 8):
            d.ellipse([j, 131, j + 6, 137], fill=rnd.choice([(230, 160, 40), (200, 60, 30), (110, 140, 60)]))
    palmera(d, 30, 150, 50, (40, 60, 30))
    palmera(d, 296, 150, 56, (40, 60, 30))
    vineta(img, 0.35)
    return img


def esc_desierto_noche(rnd):
    img, d = lienzo()
    degradado(img, 0, 120, [(10, 12, 34), (30, 30, 70), (70, 50, 80)])
    estrellas(d, rnd, 160, 110)
    luna(d, 60, 30, 10, (240, 235, 210), (10, 12, 34))
    for i, c in enumerate([(70, 50, 50), (54, 40, 40), (40, 30, 30)]):
        pts = [(0, H)]
        for x in range(0, W + 10, 10):
            pts.append((x, 120 + i * 14 + math.sin(x / (40 + i * 10) + i) * 8))
        pts.append((W, H))
        d.polygon(pts, fill=c)
    fuego(d, rnd, 160, 160, 20, 22)
    brillo(img, 160, 150, 70, (255, 150, 60), 0.6)
    vineta(img, 0.6)
    return img


def esc_desierto(rnd):
    img, d = lienzo()
    degradado(img, 0, H, [(150, 190, 230), (240, 220, 180), (240, 220, 180)])
    luna(d, 250, 30, 12, (255, 250, 220))
    for i, c in enumerate([(220, 180, 120), (200, 160, 100), (180, 140, 90)]):
        pts = [(0, H)]
        for x in range(0, W + 10, 10):
            pts.append((x, 104 + i * 18 + math.sin(x / (30 + i * 12) + i * 2) * 10))
        pts.append((W, H))
        d.polygon(pts, fill=c)
    d.polygon([(200, 120), (240, 60), (300, 70), (320, 120)], fill=(150, 100, 70))
    for x in range(208, 300, 18):
        d.rectangle([x, 104, x + 12, 118], fill=(190, 150, 110))
        d.rectangle([x + 4, 110, x + 8, 118], fill=(90, 60, 40))
    palmera(d, 180, 128, 40, (60, 80, 40))
    vineta(img, 0.35)
    return img


def esc_forja_hefesto(rnd):
    img, d = lienzo()
    degradado(img, 0, H, [(16, 10, 10), (40, 20, 14), (20, 12, 10)])
    d.polygon([(0, 0), (W, 0), (W, 30), (240, 20), (160, 34), (80, 18), (0, 30)], fill=(30, 18, 14))
    d.rectangle([110, 70, 210, 150], fill=(50, 30, 22))
    d.ellipse([120, 80, 200, 140], fill=(30, 16, 12))
    fuego(d, rnd, 160, 132, 50, 40)
    brillo(img, 160, 110, 130, (255, 130, 40), 0.6)
    d.rectangle([60, 136, 90, 146], fill=(40, 40, 46))
    d.rectangle([68, 146, 82, 160], fill=(40, 40, 46))
    for x in (30, 290):
        d.rectangle([x - 1, 60, x + 1, 80], fill=(70, 50, 30))
        fuego(d, rnd, x, 60, 6, 10)
        brillo(img, x, 56, 30, (255, 170, 80), 0.5)
    d.rectangle([0, 150, W, H], fill=(28, 18, 14))
    vineta(img, 0.8)
    return img


def esc_ruinas(rnd):
    img, d = lienzo()
    degradado(img, 0, H, [(30, 20, 26), (80, 50, 44), (40, 26, 22)])
    for x in range(20, W, 46):
        h = rnd.randrange(20, 90)
        columna(d, x, 150, h, (90, 70, 60), (60, 46, 40), rota=True)
    for _ in range(30):
        x, y = rnd.randrange(W), rnd.randrange(140, H)
        r = rnd.randrange(3, 9)
        d.rectangle([x - r, y - r // 2, x + r, y + r // 2], fill=rnd.choice([(80, 62, 54), (60, 46, 40), (100, 80, 66)]))
    d.rectangle([140, 132, 180, 150], fill=(70, 60, 60))
    fuego(d, rnd, 160, 132, 26, 22)
    brillo(img, 160, 125, 90, (255, 150, 60), 0.55)
    vineta(img, 0.7)
    return img


def esc_mar_rojo(rnd):
    img, d = lienzo()
    degradado(img, 0, 100, [(40, 4, 4), (130, 24, 16), (200, 70, 30)])
    for _ in range(14):
        x = rnd.randrange(-30, W)
        y = rnd.randrange(0, 80)
        d.ellipse([x, y, x + rnd.randrange(50, 100), y + rnd.randrange(8, 18)], fill=(90, 14, 10))
    d.ellipse([196, 14, 212, 30], fill=(60, 10, 8))
    d.point((204, 22), fill=(255, 250, 230))
    for i in range(0, W):
        y = 100 + int(math.sin(i / 16) * 8 + math.sin(i / 6) * 2)
        d.line([(i, y), (i, H)], fill=(60, 14, 12))
        d.line([(i, y), (i, y + 1)], fill=(220, 100, 60))
    barco(d, 120, 130, 1.0, (30, 16, 12), (140, 90, 70), (90, 30, 24))
    vineta(img)
    return img


def esc_batalla(rnd):
    img, d = lienzo()
    degradado(img, 0, 110, [(50, 6, 6), (150, 30, 20), (210, 110, 60)])
    montanas(d, rnd, 104, 46, (70, 40, 46), nieve=(220, 200, 200))
    d.rectangle([0, 104, W, H], fill=(220, 210, 210))
    degradado(img, 104, H, [(230, 220, 220), (180, 170, 175)], pasos=3)
    for x in range(180, W, 34):
        casa_vikinga(d, x, 128, 26, 14, (60, 40, 34), (40, 28, 24), (255, 150, 60))
        humo(d, rnd, x + 13, 98, 30, (90, 60, 60))
    for _ in range(70):
        x = rnd.randrange(0, 170)
        y = rnd.randrange(124, 170)
        d.rectangle([x, y - 8, x + 3, y], fill=(30, 22, 22))
        d.point((x + 1, y - 10), fill=(30, 22, 22))
        if rnd.random() < 0.5:
            d.line([(x + 3, y - 12), (x + 3, y - 2)], fill=(120, 120, 130))
    vineta(img)
    return img


def esc_aldea_paz(rnd):
    img, d = lienzo()
    degradado(img, 0, 110, [(110, 150, 200), (220, 200, 180), (250, 210, 160)])
    montanas(d, rnd, 104, 44, (110, 120, 150), nieve=(245, 245, 250))
    mar(img, d, 112, (90, 120, 150), (60, 90, 120), (210, 220, 230), rnd, 20)
    d.rectangle([0, 132, W, H], fill=(110, 140, 80))
    degradado(img, 132, H, [(120, 150, 90), (80, 110, 60)], pasos=3)
    for x in range(10, W - 30, 50):
        casa_vikinga(d, x, 150, 34, 18, (110, 76, 50), (70, 50, 36), (255, 200, 120))
        humo(d, rnd, x + 17, 116, 18, (200, 200, 200))
    barco(d, 260, 120, 0.6, (60, 40, 30), (230, 220, 200), (170, 60, 50))
    vineta(img, 0.3)
    return img


ESCENAS = {
    "salon": esc_salon, "casa_noche": esc_casa_noche, "sueno": esc_sueno,
    "aldea_llamas": esc_aldea_llamas, "casa_ralf": esc_casa_ralf, "mar_gris": esc_mar_gris,
    "muelle": esc_muelle, "tormenta": esc_tormenta, "mar_amanecer": esc_mar_amanecer,
    "aldea_klas": esc_aldea_klas, "bosque": esc_bosque, "italia": esc_italia, "grecia": esc_grecia,
    "frontera": esc_frontera, "bagdad": esc_bagdad, "desierto_noche": esc_desierto_noche,
    "desierto": esc_desierto, "forja_hefesto": esc_forja_hefesto, "ruinas": esc_ruinas,
    "mar_rojo": esc_mar_rojo, "batalla": esc_batalla, "aldea_paz": esc_aldea_paz,
}


# ---------------------------------------------------------------- retratos

RETRATOS = {
    # id: (fondo arriba, fondo abajo, ropa, pelo/tocado, barba)
    "padre": ((60, 80, 110), (30, 36, 50), (90, 60, 40), (160, 120, 80), (150, 110, 70)),
    "madre": ((70, 70, 100), (36, 30, 46), (110, 50, 46), (200, 160, 100), None),
    "sigrid": ((80, 110, 140), (40, 50, 70), (60, 90, 120), (230, 200, 120), None),
    "anciano": ((90, 110, 90), (40, 50, 40), (80, 70, 90), (220, 220, 220), (230, 230, 230)),
    "abuelo": ((200, 150, 90), (110, 70, 40), (230, 220, 200), (240, 240, 240), (240, 240, 240)),
    "guardia": ((200, 160, 110), (110, 80, 50), (120, 120, 130), (90, 90, 100), (40, 30, 26)),
}


def retrato(id_, colores):
    s = 96
    img = Image.new("RGB", (s, s))
    d = ImageDraw.Draw(img)
    arriba, abajo, ropa, pelo, barba = colores
    px = img.load()
    for y in range(s):
        for x in range(s):
            t = y / s + (BAYER[y % 4][x % 4] / 16 - 0.5) / 5
            px[x, y] = mezcla(arriba, abajo, min(max(round(t * 5) / 5, 0), 1))
    piel = (220, 170, 130) if id_ not in ("abuelo",) else (190, 140, 100)
    d.ellipse([12, 66, 84, 120], fill=ropa)
    d.rectangle([40, 52, 56, 70], fill=mezcla(piel, (0, 0, 0), 0.15))
    d.ellipse([30, 20, 66, 62], fill=piel)
    if id_ in ("madre", "sigrid"):
        d.ellipse([26, 14, 70, 46], fill=pelo)
        d.rectangle([26, 30, 34, 76], fill=pelo)
        d.rectangle([62, 30, 70, 76], fill=pelo)
        if id_ == "sigrid":
            d.rectangle([24, 60, 30, 84], fill=pelo)
            d.rectangle([66, 60, 72, 84], fill=pelo)
    elif id_ == "abuelo":
        d.ellipse([26, 10, 70, 36], fill=pelo)
        d.rectangle([28, 24, 68, 30], fill=(200, 60, 40))
    elif id_ == "guardia":
        d.polygon([(28, 34), (48, 6), (68, 34)], fill=pelo)
        d.rectangle([28, 30, 68, 36], fill=pelo)
        d.line([(84, 0), (84, 96)], fill=(110, 80, 50), width=3)
        d.polygon([(80, 8), (84, 0), (88, 8)], fill=(200, 200, 210))
    else:
        d.ellipse([28, 14, 68, 38], fill=pelo)
    if barba:
        d.polygon([(32, 44), (64, 44), (58, 70 if id_ != "anciano" else 82), (38, 70 if id_ != "anciano" else 82)], fill=barba)
    d.rectangle([39, 38, 42, 41], fill=(30, 24, 20))
    d.rectangle([54, 38, 57, 41], fill=(30, 24, 20))
    d.rectangle([0, 0, s - 1, s - 1], outline=(40, 30, 24))
    return img


def main():
    # Los placeholders ya fueron reemplazados por arte definitivo: por defecto este
    # script solo crea los que falten y nunca pisa una imagen existente.
    import sys
    forzar = "--forzar" in sys.argv
    os.makedirs(os.path.join(RAIZ, "backgrounds"), exist_ok=True)
    creados = saltados = 0
    trabajos = [("backgrounds", n, lambda fn=fn, n=n: fn(random.Random(n))) for n, fn in ESCENAS.items()]
    trabajos += [("portraits", n, lambda c=c, n=n: retrato(n, c)) for n, c in RETRATOS.items()]
    for carpeta, nombre, generar in trabajos:
        ruta = os.path.join(RAIZ, carpeta, nombre + ".png")
        if os.path.exists(ruta) and not forzar:
            saltados += 1
            continue
        generar().save(ruta)
        creados += 1
    print("Creados: %d  Ya existían (no se tocaron): %d" % (creados, saltados))
    if saltados and not forzar:
        print("Para sobrescribir el arte actual con placeholders: --forzar")


if __name__ == "__main__":
    main()
