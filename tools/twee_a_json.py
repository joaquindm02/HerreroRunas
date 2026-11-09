#!/usr/bin/env python3
"""
Convierte la historia de Twine (formato .twee, Harlowe 3) al JSON que lee Godot.

Uso:
    python3 tools/twee_a_json.py "ruta/a/historia.twee" data/historia.json

Qué hace:
  * Lee cada pasaje y lo transforma en una lista de "nodos" (texto, set, if/else,
    links, sonidos, color, print) que el juego interpreta en tiempo de ejecución.
  * Convierte las condiciones de Harlowe ($klas and not $aisha, $x is true...) a
    expresiones que entiende la clase Expression de Godot.
  * Marca quién habla en cada línea de diálogo (@@klas@@—...) para que la novela
    visual muestre el retrato y el nombre correctos.
  * Calcula en qué fase del viaje del héroe está cada pasaje (según su posición
    en el mapa de Twine) y le asigna un fondo.

Si agregan pasajes nuevos en Twine, solo tienen que:
  1. Agregar el fondo del pasaje en FONDOS (si no, se usa el de la fase anterior).
  2. Volver a correr este script.
"""
import json
import re
import sys

# ---------------------------------------------------------------- configuración

INICIO = "Una vida vikinga"

# Pasajes de Twine que no son historia (Godot los reemplaza con escenas propias)
IGNORAR = {
    "StoryTitle", "StoryData", "Instrucciones", "Inventario", "Inventario inicial",
    "Variables", "StoryScript", "Estilo portada e inventario", "Sonidos", "Portada",
}

# Fondo de cada pasaje (archivo en assets/backgrounds/<id>.png)
FONDOS = {
    "herreria": ["Una vida vikinga", "La sorpresa de su padre", "La espada del mercader",
                 "El quiebre de la espada curva", "La reunión del pueblo", "Martillo y negación"],
    "salon": ["Se anuncia una visión"],
    "casa_noche": ["Después de la reunión", "La pesadilla"],
    "sueno": ["El sueño", "Conflicto interno"],
    "aldea_llamas": ["PERDER - El herrero que se quedó"],
    "casa_ralf": ["En busca de la verdad", "La revelación"],
    "mar_gris": ["PERDER - Que vaya otro"],
    "muelle": ["Se izan las velas"],
    "tormenta": ["La primera tormenta", "Atravesar la tormenta"],
    "mar_amanecer": ["La aventura"],
    "aldea_klas": ["La aldea de Klas", "Aceptar la ayuda de Klas", "Klas y las estrellas",
                   "Un nuevo aliado vikingo", "Adios Klas", "Sin ayuda de Klas"],
    "bosque": ["El bosque de Gisela", "Con espada", "Sin espada"],
    "italia": ["La mesa de Ottavio", "Ottavio se une", "Un plato roto", "La disculpa"],
    "grecia": ["Calipso", "La fiebre", "La fiebre no se cura", "Las hierbas de Calipso",
               "Nos despedimos de Calipso"],
    "frontera": ["La frontera", "Las palabras de Hakan", "Por la fuerza"],
    "bagdad": ["La bailarina de Bagdad", "El último acertijo", "No gracias Aisha"],
    "desierto_noche": ["El pasado de Thorgrim", "La propuesta de Thorgrim"],
    "desierto": ["El pueblo del pasado", "PERDER - La sombra del norte"],
    "forja_hefesto": ["El reencuentro", "La pérdida de un aliado", "La forja",
                      "PERDER - El martillo de Thorgrim"],
    "ruinas": ["Entre las cenizas", "La espada maestra", "El temple", "PERDER - Acero quebradizo"],
    "mar_rojo": ["Perdidos en el fin del mundo", "PERDER - Tragados por el mar",
                 "PERDER - A la deriva en el fin del mundo", "Las estrellas de Klas"],
    "batalla": ["El ejército del norte", "Todos para uno y uno para todos", "El duelo",
                "Matar a Thorgrim", "La verdad", "PERDER - El último vikingo"],
    "aldea_paz": ["El fin", "El fin solitario", "El fin con Aisha"],
}

# Quién habla: nombres que aparecen en la acotación ("—dijo Klas") -> id
NOMBRES = [
    ("Ralf", "ralf"), ("Thorgrim", "thorgrim"), ("Klas", "klas"), ("Gisela", "gisela"),
    ("Ottavio", "ottavio"), ("Calipso", "calipso"), ("Hakan", "hakan"), ("Aisha", "aisha"),
    ("mi padre", "padre"), ("mi madre", "madre"), ("Sigrid", "sigrid"),
    ("anciano", "anciano"), ("abuelo", "abuelo"), ("guardia", "guardia"),
    ("alguien", "alguien"),
]
# Verbos en primera persona -> habla Asvald
PRIMERA_PERSONA = re.compile(
    r"\b(dije|digo|respondo|respond[ií]|admit[ií]|decid[ií]|pens[eé]|repet[ií]|"
    r"acept[eé]|pregunt[eé]|grit[eé])\b", re.IGNORECASE)

# Correcciones manuales: (pasaje, inicio de la línea) -> hablante.
# Se usan cuando la línea no tiene acotación ("—Te lo prometo.").
HABLANTES_MANUALES = {
    ("Una vida vikinga", "—¡Ven hijo!"): "padre",
    ("Una vida vikinga", "—Ya voy."): "asvald",
    ("La sorpresa de su padre", "—Mira lo que"): "padre",
    ("La espada del mercader", "—De dónde"): "asvald",
    ("La espada del mercader", "—Se la compré"): "padre",
    ("La espada del mercader", "—¡Bah!"): "asvald",
    ("El quiebre de la espada curva", "—¡¿Pero qué"): "padre",
    ("El quiebre de la espada curva", "—Tranquilo padre"): "asvald",
    ("El quiebre de la espada curva", "—Te pareces"): "padre",
    ("La reunión del pueblo", "—Bueno, cambiando"): "asvald",
    ("La reunión del pueblo", "—Así es hijo"): "padre",
    ("La reunión del pueblo", "—Mientras no sea"): "asvald",
    ("Se anuncia una visión", "—Pero no todo"): "ralf",
    ("Se anuncia una visión", "—¿Y quién es?"): "alguien",
    ("Después de la reunión", "—Si el fin"): "madre",
    ("La pesadilla", "—¿Todo estará bien"): "sigrid",
    ("La pesadilla", "—Siempre"): "asvald",
    ("Conflicto interno", "—No soy yo"): "asvald",
    ("Conflicto interno", "—¡Tengo que"): "asvald",
    ("Martillo y negación", "—Si el fin"): "asvald",
    ("Martillo y negación", "—Hijo, ¿está"): "madre",
    ("En busca de la verdad", "—(if:"): "asvald",
    ("Las palabras de Hakan", "—La verdad"): "hakan",
    ("La revelación", "—Tu camino"): "ralf",
    ("La revelación", "—Cada acertijo"): "ralf",
    ("La revelación", "—Sé que no"): "ralf",
    ("Se izan las velas", "—Thorgrim, acompañarás"): "ralf",
    ("Se izan las velas", "—Su primer destino"): "ralf",
    ("Se izan las velas", "—Prométeme"): "sigrid",
    ("Se izan las velas", "—Te lo prometo"): "asvald",
    ("La primera tormenta", "—¡Echen el ancla"): "thorgrim",
    ("Atravesar la tormenta", "—¡A los remos!"): "asvald",
    ("Atravesar la tormenta", "—Puede que"): "thorgrim",
    ("La aventura", "—No creo"): "asvald",
    ("La aldea de Klas", "—¿Así que vienen"): "klas",
    ("La aldea de Klas", "—¿Y quién"): "asvald",
    ("La aldea de Klas", "—Jajaja"): "klas",
    ("La aldea de Klas", "—Okay Klas"): "asvald",
    ("La aldea de Klas", "—Pues yo mismo"): "klas",
    ("Aceptar la ayuda de Klas", "—Todas las estrellas"): "klas",
    ("Aceptar la ayuda de Klas", "—La estrella polar"): "asvald",
    ("Klas y las estrellas", "—Ralf dijo"): "asvald",
    ("Sin ayuda de Klas", "—No, gracias"): "asvald",
    ("Sin ayuda de Klas", "—Oh... Okay"): "klas",
    ("Sin ayuda de Klas", "—¿En qué puedo"): "anciano",
    ("Sin ayuda de Klas", "—Necesitamos su"): "asvald",
    ("Sin ayuda de Klas", "—Es la estrella"): "anciano",
    ("Adios Klas", "—Gracias. Toma"): "asvald",
    ("Adios Klas", "—No hay de qué"): "klas",
    ("El bosque de Gisela", "—Me llamo Gisela"): "gisela",
    ("El bosque de Gisela", "—Perfecto"): "asvald",
    ("El bosque de Gisela", "—Pero en mi bosque"): "gisela",
    ("El bosque de Gisela", "—Ni lo pienses"): "thorgrim",
    ("Con espada", "—Bueno, ahora"): "asvald",
    ("Sin espada", "—Para ser vikingo"): "gisela",
    ("La mesa de Ottavio", "—¡Viajeros!"): "ottavio",
    ("Ottavio se une", "—Voy con ustedes"): "ottavio",
    ("La disculpa", "—Ottavio... lo siento"): "asvald",
    ("La disculpa", "—Sirve para todo"): "ottavio",
    ("La fiebre", "—En el norte"): "thorgrim",
    ("Calipso", "—Hola, estamos"): "asvald",
    ("Calipso", "—Sí, de hecho"): "calipso",
    ("La fiebre no se cura", "—Lo curaremos"): "asvald",
    ("Las hierbas de Calipso", "—Hazlo"): "asvald",
    ("Las hierbas de Calipso", "—Siganme"): "calipso",
    ("Las hierbas de Calipso", "—Habla de Hefesto"): "calipso",
    ("Las hierbas de Calipso", "—Quiero ir"): "calipso",
    ("Nos despedimos de Calipso", "—Está bien"): "asvald",
    ("La frontera", "—Ningún extranjero"): "guardia",
    ("La frontera", "—Déjenme hablar"): "hakan",
    ("La frontera", "—No confíes"): "thorgrim",
    ("Las palabras de Hakan", "—Habla con ellos"): "asvald",
    ("Las palabras de Hakan", "—¿Qué les dijiste?"): "asvald",
    ("Las palabras de Hakan", "—Quiero ver cómo"): "hakan",
    ("Por la fuerza", "—Esta noche"): "asvald",
    ("La bailarina de Bagdad", "—¿Qué haces"): "aisha",
    ("El último acertijo", "—Esto..."): "aisha",
    ("No gracias Aisha", "—Una lástima"): "aisha",
    ("No gracias Aisha", "—Emm..."): "calipso",
    ("No gracias Aisha", "—Yo conozco"): "thorgrim",
    ("No gracias Aisha", "—¿Qué haremos"): "asvald",
    ("El pasado de Thorgrim", "—Cuando era niño"): "thorgrim",
    ("El pasado de Thorgrim", "—Por eso desprecio"): "thorgrim",
    ("La propuesta de Thorgrim", "—Escúchame bien"): "thorgrim",
    ("El pueblo del pasado", "—No, Thorgrim"): "asvald",
    ("El pueblo del pasado", "—He cuidado"): "abuelo",
    ("El reencuentro", "—Tú..."): "thorgrim",
    ("El reencuentro", "—No puede ser"): "abuelo",
    ("La pérdida de un aliado", "—¡Me robaste"): "thorgrim",
    ("La pérdida de un aliado", "—Eran otros"): "abuelo",
    ("La pérdida de un aliado", "—¡Abuelo!"): "aisha",
    ("La pérdida de un aliado", "—¡Todos ustedes"): "thorgrim",
    ("La forja", "—¡Si quieres"): "asvald",
    ("La forja", "—Con gusto"): "thorgrim",
    ("La forja", "—¡Asvald, ven!"): "aisha",
    ("PERDER - La sombra del norte", "—¡Apártate!"): "thorgrim",
    ("Entre las cenizas", "—¡Esto no termina"): "thorgrim",
    ("Entre las cenizas", "—Asvald, mira"): "aisha",
    ("Entre las cenizas", "—\"La forja"): "hakan",
    ("La espada maestra", "—Un fuelle"): "gisela",
    ("La espada maestra", "—Esta noche"): "klas",
    ("La espada maestra", "—Estas plantas"): "calipso",
    ("La espada maestra", "—Las inscripciones"): "hakan",
    ("El temple", "—¡Esperen!"): "ottavio",
    ("El temple", "—¿No había"): "klas",
    ("Perdidos en el fin del mundo", "—Estamos perdidos"): "hakan",
    ("Perdidos en el fin del mundo", "—No —respondo"): "asvald",
    ("Las estrellas de Klas", "—Klas, ¿qué miras?"): "asvald",
    ("Las estrellas de Klas", "—Ahí"): "klas",
    ("Las estrellas de Klas", "—Al principio"): "klas",
    ("El ejército del norte", "—¡Ahí está"): "thorgrim",
    ("Todos para uno y uno para todos", "—Lo mismo"): "asvald",
    ("El duelo", "—¡Asvald!"): "thorgrim",
    ("La verdad", "—No voy a matarte"): "asvald",
    ("La verdad", "—Me fui de aquí"): "asvald",
    ("PERDER - El herrero que se quedó", "—No, pero"): "asvald",
    ("PERDER - Que vaya otro", "—Que vaya otro"): "asvald",
    ("Un plato roto", "—Gracias Ottavio"): "asvald",
    ("Un plato roto", "—Bien hecho"): "klas",
    ("Un plato roto", "—Bueno, pudo"): "asvald",
    ("Un plato roto", "—No te preocupes"): "thorgrim",
    ("Un plato roto", "—No necesitamos"): "thorgrim",
}

# ---------------------------------------------------------------- lectura .twee

CABECERA = re.compile(r"^:: (.*?)(?: \[([^\]]*)\])?(?: (\{.*\}))?\s*$")


def leer_twee(ruta):
    pasajes = []
    actual = None
    with open(ruta, encoding="utf-8") as f:
        for linea in f.read().splitlines():
            if linea.startswith(":: "):
                m = CABECERA.match(linea)
                nombre, tags, meta = m.group(1).strip(), m.group(2), m.group(3)
                actual = {
                    "nombre": nombre,
                    "tags": tags.split() if tags else [],
                    "meta": json.loads(meta) if meta else {},
                    "lineas": [],
                }
                pasajes.append(actual)
            elif actual is not None:
                actual["lineas"].append(linea)
    for p in pasajes:
        p["texto"] = "\n".join(p.pop("lineas")).strip("\n")
    return pasajes


# ---------------------------------------------------------------- hablantes

def detectar_hablante(pasaje, linea, retrato):
    """linea empieza con '—'. Devuelve el id de quien habla (o '' = narrador)."""
    for (p, inicio), quien in HABLANTES_MANUALES.items():
        if p == pasaje and linea.startswith(inicio):
            return quien
    # Acotación: lo que viene después del segundo guion largo
    partes = linea.split("—")
    acotacion = partes[2] if len(partes) > 2 else ""
    if PRIMERA_PERSONA.search(acotacion):
        return "asvald"
    for nombre, quien in NOMBRES:
        if nombre in acotacion:
            return quien
    if acotacion.strip():
        return retrato or ""
    return None  # sin acotación: hay que revisarla a mano


SIN_RESOLVER = []


def marcar_hablantes(nombre, texto, retrato):
    """Inserta @@id@@ antes de cada guion largo que abre un diálogo."""
    salida = []
    for linea in texto.split("\n"):
        resultado = ""
        i = 0
        while i < len(linea):
            c = linea[i]
            abre = c == "—" and (linea[:i].strip() == "" or resultado.endswith("["))
            if abre:
                fin = linea.find("]", i)
                segmento = linea[i:] if fin == -1 else linea[i:fin]
                quien = detectar_hablante(nombre, segmento.strip(), retrato)
                if quien is None:
                    SIN_RESOLVER.append((nombre, segmento[:60]))
                    quien = ""
                resultado += "@@%s@@" % quien
            resultado += c
            i += 1
        salida.append(resultado)
    return "\n".join(salida)


# ---------------------------------------------------------------- expresiones

def expr_godot(expr):
    e = expr.strip()
    e = re.sub(r"\$(\w+)", r"\1", e)
    e = re.sub(r"\bis not\b", "!=", e)
    e = re.sub(r"\bis\b", "==", e)
    e = re.sub(r"\band\b", "&&", e)
    e = re.sub(r"\bor\b", "||", e)
    e = re.sub(r"\bnot\b", "!", e)
    return e


VARIABLES = set()


def registrar_vars(expr):
    for v in re.findall(r"\$(\w+)", expr):
        VARIABLES.add(v)


# ---------------------------------------------------------------- parser Harlowe

SCRIPT = re.compile(r"<script>(.*?)</script>", re.S)
LLAMADA = re.compile(r"(sonarLoop|parar|sonar)\(\s*\"([^\"]+)\"\s*(?:,\s*([\d.]+))?\s*\)")


class Parser:
    def __init__(self, texto, pasaje):
        self.s = texto
        self.i = 0
        self.pasaje = pasaje

    def parsear(self, cierre=None):
        nodos = []
        buf = []

        def vaciar():
            if buf:
                nodos.append({"t": "text", "v": "".join(buf)})
                buf.clear()

        s = self.s
        while self.i < len(s):
            if cierre and s[self.i] == "]" and not s.startswith("]]", self.i):
                self.i += 1
                vaciar()
                return nodos
            if s.startswith("<!--", self.i):
                self.i = s.index("-->", self.i) + 3
                continue
            if s.startswith("<script>", self.i):
                fin = s.index("</script>", self.i)
                cuerpo = s[self.i + 8:fin]
                self.i = fin + 9
                vaciar()
                for f, archivo, vol in LLAMADA.findall(cuerpo):
                    op = {"sonarLoop": "loop", "parar": "stop", "sonar": "play"}[f]
                    nodos.append({"t": "sfx", "op": op, "file": archivo,
                                  "vol": float(vol) if vol else 1.0})
                continue
            if s.startswith("[[", self.i):
                fin = s.index("]]", self.i)
                cuerpo = s[self.i + 2:fin]
                self.i = fin + 2
                vaciar()
                if "->" in cuerpo:
                    texto, destino = cuerpo.split("->", 1)
                elif "<-" in cuerpo:
                    destino, texto = cuerpo.split("<-", 1)
                elif "|" in cuerpo:
                    texto, destino = cuerpo.split("|", 1)
                else:
                    texto = destino = cuerpo
                nodos.append({"t": "link", "text": texto.strip(), "to": destino.strip()})
                continue
            m = re.match(r"\(([\w-]+):", s[self.i:])
            if m:
                nombre = m.group(1)
                # argumentos hasta el paréntesis que cierra
                j = self.i + len(m.group(0))
                prof = 1
                while prof:
                    if s[j] == "(":
                        prof += 1
                    elif s[j] == ")":
                        prof -= 1
                    j += 1
                args = s[self.i + len(m.group(0)):j - 1].strip()
                self.i = j
                vaciar()
                self.macro(nombre, args, nodos)
                continue
            buf.append(s[self.i])
            self.i += 1
        vaciar()
        if cierre:
            raise ValueError("Hook sin cerrar en " + self.pasaje)
        return nodos

    def hook(self):
        if self.i < len(self.s) and self.s[self.i] == "[":
            self.i += 1
            return self.parsear(cierre="]")
        raise ValueError("Se esperaba un hook [...] en " + self.pasaje)

    def macro(self, nombre, args, nodos):
        if nombre == "set":
            asignaciones = []
            for parte in re.split(r",\s*(?=\$)", args):
                var, valor = re.split(r"\s+to\s+", parte, maxsplit=1)
                registrar_vars(var)
                registrar_vars(valor)
                asignaciones.append([var.strip().lstrip("$"), expr_godot(valor)])
            nodos.append({"t": "set", "assign": asignaciones})
        elif nombre in ("if", "unless"):
            registrar_vars(args)
            c = expr_godot(args)
            if nombre == "unless":
                c = "!(%s)" % c
            nodos.append({"t": "if", "c": c, "then": self.hook(), "else": []})
        elif nombre == "else":
            ultimo = next(n for n in reversed(nodos) if n["t"] != "text" or n["v"].strip())
            assert ultimo["t"] == "if", "(else:) sin (if:) en " + self.pasaje
            ultimo["else"] = self.hook()
        elif nombre == "text-color":
            nodos.append({"t": "color", "color": args.strip(), "body": self.hook()})
        elif nombre == "print":
            registrar_vars(args)
            nodos.append({"t": "print", "e": expr_godot(args)})
        else:
            raise ValueError("Macro no soportada (%s:) en %s" % (nombre, self.pasaje))


# ---------------------------------------------------------------- utilidades

def links_de(nodos):
    for n in nodos:
        if n["t"] == "link":
            yield n["to"]
        for k in ("then", "else", "body"):
            if k in n:
                yield from links_de(n[k])


def limpiar_texto(texto):
    # Twine indentaba algunos pasajes con espacios; las viñetas "* " pasan a "• "
    lineas = [l.strip() for l in texto.split("\n")]
    lineas = ["• " + l[2:] if l.startswith("* ") else l for l in lineas]
    return "\n".join(lineas)


def main(entrada, salida):
    pasajes = leer_twee(entrada)
    retratos_txt = next(p["texto"] for p in pasajes if p["nombre"] == "Inventario inicial")
    bloque = retratos_txt[retratos_txt.index("(set: $retratos"):]
    retratos = dict(re.findall(r"\"([^\"]+)\",\s*\"(\w+)\"", bloque))

    fases = []
    for p in pasajes:
        if "Fase" in p["tags"]:
            num, titulo = p["nombre"].split(". ", 1)
            x = float(p["meta"]["position"].split(",")[0])
            fases.append((x, int(num), titulo.capitalize()))
    fases.sort()

    fondo_de = {nombre: fondo for fondo, lista in FONDOS.items() for nombre in lista}

    historia = {}
    for p in pasajes:
        if p["nombre"] in IGNORAR or "Fase" in p["tags"]:
            continue
        nombre = p["nombre"]
        texto = limpiar_texto(p["texto"])
        texto = marcar_hablantes(nombre, texto, retratos.get(nombre))
        nodos = Parser(texto, nombre).parsear()
        x = float(p["meta"].get("position", "0,0").split(",")[0])
        fase = min(fases, key=lambda f: abs(f[0] - x))
        historia[nombre] = {
            "tags": [t for t in p["tags"]],
            "fase": fase[1],
            "fase_nombre": fase[2],
            "fondo": fondo_de.get(nombre, ""),
            "retrato": retratos.get(nombre, ""),
            "nodos": nodos,
        }

    # Validaciones
    errores = []
    for nombre, p in historia.items():
        for destino in links_de(p["nodos"]):
            if destino not in historia:
                errores.append("Link roto: %s -> %s" % (nombre, destino))
        if not p["fondo"]:
            errores.append("Pasaje sin fondo (agregarlo a FONDOS): " + nombre)
    for nombre, seg in SIN_RESOLVER:
        errores.append("Hablante sin identificar en '%s': %s" % (nombre, seg))

    variables = {v: False for v in sorted(VARIABLES)}
    variables["espada_curva"] = True
    variables["total_aliados"] = 0

    with open(salida, "w", encoding="utf-8") as f:
        json.dump({"inicio": INICIO, "variables": variables, "pasajes": historia},
                  f, ensure_ascii=False, indent=1)
    print("Pasajes convertidos: %d -> %s" % (len(historia), salida))
    for e in errores:
        print("  AVISO:", e)
    return 1 if any(e.startswith("Link roto") for e in errores) else 0


if __name__ == "__main__":
    if len(sys.argv) != 3:
        print(__doc__)
        sys.exit(2)
    sys.exit(main(sys.argv[1], sys.argv[2]))
