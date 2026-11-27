#!/usr/bin/env python3
"""
Convierte imágenes generadas con IA (o cualquier ilustración) al pixel art del juego.

Replica la receta del arte original: recortar al formato, reducir al tamaño final
y dejar pocos colores (los retratos originales tienen 24 colores; la portada y los
íconos, 32), elegidos para cada imagen. Con --paleta maestra, los colores se fuerzan a
una paleta común sacada del arte original; unifica el tono, pero esa paleta es cálida
(marrones, rojos, ocres) y apaga los verdes y azules: úsala con escenas del norte, la
forja o el desierto, no con el bosque o el mar.

Los sprites (objetos de los minijuegos) conservan la transparencia: se recortan al
objeto, se reducen al tamaño indicado en TAM_SPRITE y el borde queda nítido.

Uso:
  python3 tools/pixelar.py arte_ia/aldea_klas.png              # tipo deducido por el nombre
  python3 tools/pixelar.py arte_ia/*.png                        # varias de una vez
  python3 tools/pixelar.py foto.png --tipo retrato --nombre padre --foco 0.5,0.3
  python3 tools/pixelar.py retratos/*.png --realce -1.5 --brillo 0.85   # más apagados
  python3 tools/pixelar.py arte_ia/grecia.png --vista /tmp/grecia_vista.png
  python3 tools/pixelar.py --crear-paleta                       # regenera la paleta maestra

El nombre del archivo decide dónde se guarda: «aldea_klas.png» reemplaza
assets/backgrounds/aldea_klas.png, «padre.png» reemplaza assets/portraits/padre.png,
«item_tabla.png» reemplaza assets/items/item_tabla.png, y «mj_*», «sprite_*» e
«hierba_*» van a assets/minijuegos/. Godot reimporta el cambio solo.
El arte original está protegido: para reemplazarlo hay que agregar --forzar.
"""
import argparse
import glob
import os
import sys
from collections import Counter

from PIL import Image, ImageEnhance, ImageFilter

RAIZ = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
ASSETS = os.path.join(RAIZ, "assets")
RUTA_PALETA = os.path.join(RAIZ, "tools", "paleta_maestra.png")

TIPOS = {
    #           tamaño final, colores, carpeta,       foco por defecto (x, y)
    "fondo":   ((320, 180), 32, "backgrounds", (0.5, 0.5)),
    "retrato": ((96, 96),   24, "portraits",   (0.5, 0.35)),
    "item":    ((64, 64),   32, "items",       (0.5, 0.5)),
    "sprite":  (None,       24, "minijuegos",  (0.5, 0.5)),
}

## Tamaño máximo (lado mayor, en píxeles del juego) de cada sprite. En pantalla se
## dibujan a escala 4 (como los fondos: 320x180 -> 1280x720), salvo las hierbas (x3).
TAM_SPRITE = {
    "sprite_martillo": 72,
    "sprite_martillo_thorgrim": 64,
    "sprite_barco": 48,
    "sprite_roca": 28,
    "sprite_olla": 60,
    "hierba_": 32,
}

## Giro (grados, antihorario) que se aplica antes de procesar, si la imagen vino mal orientada.
GIRO = {
    "sprite_martillo_thorgrim": 180,   # ChatGPT lo dibujó con la cabeza abajo
}

ORIGINALES = {
    "backgrounds/portada.png",
    *("portraits/%s.png" % n for n in
      ["aisha", "asvald", "calipso", "gisela", "hakan", "klas", "ottavio", "ralf", "thorgrim"]),
    *("items/item_%s.png" % n for n in
      ["espada", "espada_maestra", "espada_rota", "estrellas", "hierbas", "panuelo", "receta",
       "salvoconducto", "tabla"]),
}


def _pixeles(img):
    # getdata() quedó obsoleto en Pillow 12; se mantiene para versiones antiguas
    leer = getattr(img, "get_flattened_data", None) or img.getdata
    return list(leer())


# ------------------------------------------------------------------ paleta maestra

def crear_paleta(colores=64):
    """Junta todo el arte original en un mosaico y extrae una paleta común."""
    piezas = [Image.open(os.path.join(ASSETS, r)).convert("RGB") for r in sorted(ORIGINALES)]
    ancho = max(p.width for p in piezas)
    mosaico = Image.new("RGB", (ancho, sum(p.height for p in piezas)))
    y = 0
    for p in piezas:
        mosaico.paste(p, (0, y))
        y += p.height
    q = mosaico.quantize(colors=colores, method=Image.Quantize.MEDIANCUT, kmeans=3)
    pal = q.getpalette()[: colores * 3]
    lista = sorted({tuple(pal[i:i + 3]) for i in range(0, len(pal), 3)}, key=_luminancia)
    img = Image.new("RGB", (len(lista), 1))
    img.putdata(lista)
    img.save(RUTA_PALETA)
    print("Paleta maestra: %d colores -> %s" % (len(lista), os.path.relpath(RUTA_PALETA, RAIZ)))


def leer_paleta():
    if not os.path.exists(RUTA_PALETA):
        crear_paleta()
    return _pixeles(Image.open(RUTA_PALETA).convert("RGB"))


def _luminancia(c):
    return 0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]


def _distancia(a, b):
    # distancia "redmean": aproxima la percepción humana mejor que RGB plano
    rm = (a[0] + b[0]) / 2
    dr, dg, db = a[0] - b[0], a[1] - b[1], a[2] - b[2]
    return (2 + rm / 256) * dr * dr + 4 * dg * dg + (2 + (255 - rm) / 256) * db * db


def _mas_cercano(c, paleta):
    return min(paleta, key=lambda p: _distancia(c, p))


# ------------------------------------------------------------------ proceso

def recortar(img, tam, foco):
    """Recorta al formato final (como 'cover'), centrado en el foco (fracciones 0-1)."""
    w, h = img.size
    objetivo = tam[0] / tam[1]
    if w / h > objetivo:
        nw, nh = round(h * objetivo), h
    else:
        nw, nh = w, round(w / objetivo)
    x = min(max(round(foco[0] * w - nw / 2), 0), w - nw)
    y = min(max(round(foco[1] * h - nh / 2), 0), h - nh)
    return img.crop((x, y, x + nw, y + nh))


def limpiar(img, alfa=None):
    """Quita píxeles sueltos (un píxel sin ningún vecino de su mismo color)."""
    w, h = img.size
    src = img.load()
    out = img.copy()
    dst = out.load()
    a = alfa.load() if alfa else None
    for y in range(1, h - 1):
        for x in range(1, w - 1):
            if a and a[x, y] == 0:
                continue
            c = src[x, y]
            vecinos = [src[x + dx, y + dy] for dx in (-1, 0, 1) for dy in (-1, 0, 1)
                       if (dx or dy) and (not a or a[x + dx, y + dy])]
            if vecinos and c not in vecinos:
                dst[x, y] = Counter(vecinos).most_common(1)[0][0]
    return out


def _ajustar(img, realce, brillo):
    # realce > 0 refuerza color y contraste (compensa lo que se apaga al promediar);
    # realce < 0 los baja. brillo < 1 oscurece.
    if realce:
        img = ImageEnhance.Color(img).enhance(max(0.0, 1.0 + 0.15 * realce))
        img = ImageEnhance.Contrast(img).enhance(max(0.0, 1.0 + 0.08 * realce))
    if brillo != 1.0:
        img = ImageEnhance.Brightness(img).enhance(brillo)
    return img


def _cuantizar(img, colores, paleta, dither):
    q = img.quantize(colors=colores, method=Image.Quantize.MEDIANCUT, kmeans=3,
                     dither=Image.Dither.FLOYDSTEINBERG if dither else Image.Dither.NONE)
    if paleta == "maestra":
        maestra = leer_paleta()
        pal = q.getpalette()
        for i in range(0, colores * 3, 3):
            pal[i:i + 3] = _mas_cercano(tuple(pal[i:i + 3]), maestra)
        q.putpalette(pal)
    return q.convert("RGB")


def pixelar(img, tipo, colores=None, paleta="libre", foco=None, dither=False, realce=0.0,
            nitidez=True, limpieza=True, brillo=1.0, tam=None):
    if tipo == "sprite":
        return pixelar_sprite(img, tam or 48, colores, paleta, dither, realce, nitidez, limpieza, brillo)
    tam, n_def, _, foco_def = TIPOS[tipo]
    colores = colores or n_def
    img = img.convert("RGB")
    img = recortar(img, tam, foco or foco_def)
    img = _ajustar(img, realce, brillo)
    # Reducción en dos pasos: suave hasta el doble y promedio exacto al tamaño final.
    doble = (tam[0] * 2, tam[1] * 2)
    if img.width > doble[0]:
        img = img.resize(doble, Image.LANCZOS)
    img = img.resize(tam, Image.BOX)
    if nitidez:
        img = img.filter(ImageFilter.UnsharpMask(radius=1, percent=45, threshold=3))
    out = _cuantizar(img, colores, paleta, dither)
    if limpieza:
        out = limpiar(out)
    return out


def pixelar_sprite(img, lado, colores=None, paleta="libre", dither=False, realce=0.0,
                   nitidez=True, limpieza=True, brillo=1.0):
    """Objeto con transparencia: recorta al objeto, reduce y deja el borde nítido."""
    colores = colores or TIPOS["sprite"][1]
    img = img.convert("RGBA")
    caja = img.getchannel("A").point(lambda v: 255 if v > 128 else 0).getbbox()
    if caja:
        img = img.crop(caja)
    escala = lado / max(img.size)
    tam = (max(1, round(img.width * escala)), max(1, round(img.height * escala)))
    if img.width > tam[0] * 2:
        img = img.resize((tam[0] * 2, tam[1] * 2), Image.LANCZOS)
    img = img.resize(tam, Image.BOX)   # Pillow promedia con alfa premultiplicado
    alfa = img.getchannel("A").point(lambda v: 255 if v >= 110 else 0)
    rgb = _ajustar(img.convert("RGB"), realce, brillo)
    if nitidez:
        rgb = rgb.filter(ImageFilter.UnsharpMask(radius=1, percent=35, threshold=3))
    # Cuantizar solo con los píxeles visibles: el fondo no debe gastar colores.
    fondo = Image.new("RGB", rgb.size, _color_medio(rgb, alfa))
    rgb = _cuantizar(Image.composite(rgb, fondo, alfa), colores, paleta, dither)
    if limpieza:
        rgb = limpiar(rgb, alfa)
    out = rgb.convert("RGBA")
    out.putalpha(alfa)
    return out


def _color_medio(rgb, alfa):
    px = [c for c, a in zip(_pixeles(rgb), _pixeles(alfa)) if a]
    if not px:
        return (0, 0, 0)
    return tuple(sum(c[i] for c in px) // len(px) for i in range(3))


def deducir_tipo(nombre):
    if nombre.startswith("item_"):
        return "item"
    if nombre.startswith(("sprite_", "hierba_")):
        return "sprite"
    if nombre.startswith("mj_"):
        return "fondo"
    for tipo, (_, _, carpeta, _) in TIPOS.items():
        if os.path.exists(os.path.join(ASSETS, carpeta, nombre + ".png")):
            return tipo
    return None


def carpeta_destino(nombre, tipo):
    if nombre.startswith(("mj_", "sprite_", "hierba_")):
        return "minijuegos"
    return TIPOS[tipo][2]


def tam_sprite(nombre):
    for clave, lado in TAM_SPRITE.items():
        if nombre == clave or (clave.endswith("_") and nombre.startswith(clave)):
            return lado
    return None


def vista(original, resultado, ruta):
    """Imagen de comparación: entrada a la izquierda, resultado ampliado a la derecha."""
    escala = max(1, 720 // resultado.height)
    grande = resultado.resize((resultado.width * escala, resultado.height * escala), Image.NEAREST)
    izq = original.convert("RGBA")
    izq = izq.resize((round(izq.width * grande.height / izq.height), grande.height), Image.LANCZOS)
    lienzo = Image.new("RGBA", (izq.width + grande.width + 16, grande.height), (30, 30, 30, 255))
    lienzo.alpha_composite(izq, (0, 0))
    lienzo.alpha_composite(grande.convert("RGBA"), (izq.width + 16, 0))
    lienzo.convert("RGB").save(ruta)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("entradas", nargs="*", help="imágenes a convertir (acepta comodines)")
    ap.add_argument("--tipo", choices=TIPOS, help="fondo, retrato, item o sprite (por defecto se deduce del nombre)")
    ap.add_argument("--nombre", help="nombre del asset de destino, sin .png (por defecto, el del archivo)")
    ap.add_argument("--salida", help="ruta de salida explícita (en vez de assets/...)")
    ap.add_argument("--colores", type=int, help="cantidad de colores (por defecto 24 en retratos y sprites, 32 en el resto)")
    ap.add_argument("--paleta", choices=["libre", "maestra"], default="libre",
                    help="libre = mejores colores para cada imagen, como el arte original (por defecto); "
                         "maestra = colores forzados a la paleta común (unifica el tono, pero es cálida: "
                         "apaga verdes y azules)")
    ap.add_argument("--foco", help="punto a mantener al recortar, en fracciones: 0.5,0.3 = centro, parte alta")
    ap.add_argument("--dither", action="store_true", help="tramado Floyd-Steinberg (más textura, más ruido)")
    ap.add_argument("--realce", type=float, default=0.0,
                    help="color y contraste: positivo los refuerza, negativo los apaga (por defecto 0 = sin cambio)")
    ap.add_argument("--brillo", type=float, default=1.0, help="multiplicador de brillo (0.85 = un poco más oscuro)")
    ap.add_argument("--tam", type=int, help="sprites: lado mayor en píxeles (por defecto, el de TAM_SPRITE)")
    ap.add_argument("--sin-nitidez", action="store_true", help="no enfocar después de reducir")
    ap.add_argument("--sin-limpieza", action="store_true", help="conservar píxeles sueltos")
    ap.add_argument("--vista", help="guarda una comparación antes/después (con varias entradas, una carpeta)")
    ap.add_argument("--forzar", action="store_true", help="permite reemplazar el arte original")
    ap.add_argument("--crear-paleta", action="store_true", help="regenera tools/paleta_maestra.png desde el arte original")
    a = ap.parse_args()

    if a.crear_paleta:
        crear_paleta()
        if not a.entradas:
            return
    archivos = [f for patron in a.entradas for f in (glob.glob(patron) or [patron])]
    if not archivos:
        ap.print_help()
        return
    if len(archivos) > 1 and (a.nombre or a.salida):
        sys.exit("--nombre y --salida solo sirven con una imagen a la vez.")
    foco = tuple(float(v) for v in a.foco.split(",")) if a.foco else None

    errores = 0
    for ruta in archivos:
        nombre = a.nombre or os.path.splitext(os.path.basename(ruta))[0]
        tipo = a.tipo or deducir_tipo(nombre)
        if tipo is None:
            print("? %s: no sé si es fondo, retrato, item o sprite. Usa --tipo o nómbralo como el asset." % ruta)
            errores += 1
            continue
        destino = a.salida or os.path.join(ASSETS, carpeta_destino(nombre, tipo), nombre + ".png")
        relativo = os.path.relpath(destino, ASSETS).replace(os.sep, "/")
        if relativo in ORIGINALES and not a.forzar:
            print("! %s: %s es arte original. Agrega --forzar si de verdad quieres reemplazarlo." % (ruta, relativo))
            errores += 1
            continue
        try:
            original = Image.open(ruta)
            original.load()
        except OSError as e:
            print("! %s: no se pudo abrir (%s)" % (ruta, e))
            errores += 1
            continue
        if GIRO.get(nombre):
            original = original.rotate(GIRO[nombre], expand=True)
        res = pixelar(original, tipo, a.colores, a.paleta, foco, a.dither, a.realce,
                      not a.sin_nitidez, not a.sin_limpieza, a.brillo, a.tam or tam_sprite(nombre))
        os.makedirs(os.path.dirname(os.path.abspath(destino)), exist_ok=True)
        res.save(destino)
        n = len({p[:3] for p in _pixeles(res.convert("RGBA")) if p[3]})
        print("OK %s -> %s (%s %dx%d, %d colores)" % (ruta, os.path.relpath(destino, RAIZ), tipo,
                                                      res.width, res.height, n))
        if a.vista:
            ruta_vista = a.vista
            if len(archivos) > 1 or os.path.isdir(a.vista):
                os.makedirs(a.vista, exist_ok=True)
                ruta_vista = os.path.join(a.vista, nombre + "_vista.png")
            vista(original, res, ruta_vista)
    sys.exit(1 if errores else 0)


if __name__ == "__main__":
    main()
