# El Herrero de las Runas y las Arenas — versión Godot

Novela visual con minijuegos basada en el juego de Twine del mismo nombre.
Asvald, un herrero vikingo, viaja por tierras extranjeras siguiendo el viaje del héroe.
Sus decisiones hacen avanzar la historia o terminan en derrota, y en los momentos
clave hay minijuegos relacionados con lo que está pasando.

## Cómo abrirlo

1. Instalar **Godot 4.4 o superior** (probado en 4.4.1 y 4.7.2).
2. En el gestor de proyectos: *Importar* → elegir `project.godot`.
3. Ejecutar con F5. La escena principal es `scenes/titulo.tscn`.

El proyecto usa el renderizador **Compatibilidad** (OpenGL), así que funciona en
computadores modestos y se puede exportar a la web para itch.io.

## Controles

| Acción | Teclas |
|---|---|
| Avanzar el texto | Clic, Espacio o Enter |
| Elegir una opción | Clic o teclas 1, 2, 3… |
| Inventario | I |
| Menú (volumen, velocidad del texto, pantalla completa) | Esc |
| Pantalla completa (en cualquier momento) | F11 o Alt+Enter, o la casilla en *Opciones* (portada) y en el menú Esc |
| Minijuegos | Se explican en la pantalla de introducción de cada uno |
| Ganar un minijuego al instante (solo al probar desde el editor) | F9 |

La partida se guarda sola al entrar a cada escena; «Continuar» aparece en la portada.

## Minijuegos

Si el jugador falla un minijuego, reintenta sin castigo todas las veces que quiera.
Los aliados que reúnes dan ventajas en algunos.

| Minijuego | Mecánica | Dónde aparece | Ventaja por aliados |
|---|---|---|---|
| **Forja** | Golpear cuando el indicador pasa por la zona dorada | *Una vida vikinga* (tutorial) y *El temple* (espada maestra) | Cada compañero amplía la zona dorada de la espada maestra |
| **La visión** | Memoria de secuencia: repetir el orden en que se encienden las piedras rúnicas | *En busca de la verdad* (le cuentas el sueño a Ralf) | — |
| **Tormenta** | Esquivar rocas y olas con el barco | *Atravesar la tormenta* y *Las estrellas de Klas* (el mar del Ragnarök) | — |
| **El sendero** | Seguir las huellas de Gisela antes de que se borren; fuera del camino hay trampas | *Sin espada* | — |
| **Los lobos** | Hacer clic sobre los enemigos antes de que te alcancen | *Con espada* (la manada) y *Todos para uno y uno para todos* (defender la aldea) | En la manada ayuda Thorgrim; en la defensa **cada compañero derriba enemigos** |
| **Las palabras** | Memorice de runas: al formar un par, Hakan dice qué letra es | *Las palabras de Hakan* | — |
| **Estrella polar** | Encontrar la única estrella que no gira; si tardas aparecen estelas como pista | *Aceptar la ayuda de Klas* | — |
| **Infusión** | Elegir 3 hierbas según las pistas de Calipso y luego mantener el fuego bajo | *Las hierbas de Calipso* | — |
| **Mecanismo** | Alinear anillos rúnicos acoplados (girar uno arrastra a otro) | *El último acertijo* (Aisha) y *No gracias Aisha* (Calipso) | Aisha muestra qué anillos están unidos |
| **Combate** | Presionar la flecha indicada cuando el anillo llega al centro | *Entre las cenizas* (huida hacia Aisha) y *El duelo* | Gisela detiene golpes con sus flechas; en el duelo cada compañero da más tiempo de reacción |

### Dificultad

El jugador elige **Fácil**, **Normal** o **Difícil** al empezar una nueva partida, y puede
cambiarla en *Opciones* (portada) o en el menú Esc, incluso con la introducción de un
minijuego abierta. Es una opción global (se guarda en `user://opciones.json`).

- **Fácil** es el juego original: usa `params` tal cual.
- **Normal** y **Difícil** usan la sección `dificultad` de cada minijuego en `mundo.json`,
  cuyos valores reemplazan a los de `params`:

  ```json
  "params": {"golpes": 6, "velocidad": 0.85, "zona": 0.22, "fallos": 4},
  "dificultad": {
    "normal": {"golpes": 7, "velocidad": 0.95, "zona": 0.18},
    "dificil": {"golpes": 8, "velocidad": 1.1, "zona": 0.14, "fallos": 3}
  }
  ```
- Después de 3 derrotas seguidas en un minijuego, la pantalla de reintento ofrece
  **«Bajar a …»** un nivel de dificultad.

Parámetros que se pueden ajustar (los comentarios al inicio de cada script los explican):

| Minijuego | Parámetros |
|---|---|
| Forja | `golpes`, `velocidad`, `zona`, `fallos`, `bono_por_aliado`, `aceleracion` |
| Tormenta | `duracion`, `vidas`, `ritmo_rocas`, `velocidad_rocas`, `apuntar`, `invulnerable` |
| Estrella polar | `tiempo`, `giro`, `senuelos`, `castigo`, `pista1`, `pista2`, `estela` (`-1` = sin esa ayuda) |
| Infusión | `meta`, `banda`, `cuantas_malas` |
| Mecanismo | `anillos` (2 a 4), `mezcla` |
| Combate | `objetivo`, `vidas`, `ventana`, `aviso_inicio`, `aviso_fin`, `fintas` (Thorgrim amaga y cambia de dirección) |
| La visión | `runas`, `rondas`, `velocidad`, `errores`, `repetir` |
| El sendero | `columnas`, `filas`, `paso`, `huella`, `espera` (0 = Gisela no te espera), `vidas`, `ayuda` |
| Los lobos | `modo` (`lobos` / `defensa`), `total`, `vidas`, `velocidad`, `ritmo`, `resistentes`, `ayuda` |
| Las palabras | `parejas`, `vistazo`, `intentos` (0 = sin límite), `mostrar` |

Las pruebas automáticas revisan que cada clave de `dificultad` la use de verdad el script
del minijuego (un error de tipeo hace fallar las pruebas) y que Fácil sea idéntico a `params`.

Dónde se activa cada minijuego y su dificultad se configuran en `data/mundo.json`,
sin tocar código. `antes_de` puede ser `""` (al entrar al pasaje), `"FIN"`
(después del texto, antes de las opciones) o el comienzo de un párrafo del pasaje.
`si` es una condición opcional con las variables de la historia (por ejemplo `"ottavio"`).

### Agregar un minijuego nuevo

1. Crear `scripts/minijuegos/mi_juego.gd` que extienda `Minijuego` y llame a
   `ganar()` o `perder()`. Usar los existentes como plantilla.
2. Crear `scenes/minijuegos/mi_juego.tscn` con ese script.
3. Registrarlo en `ESCENAS` dentro de `scripts/minijuegos/host.gd`.
4. Agregarlo a `minijuegos` en `data/mundo.json`, con su sección `dificultad` (normal y dificil).
   Los parámetros se leen con `param("clave", valor_facil)`: las pruebas revisan que cada
   clave de `dificultad` aparezca así en el script.

Importante: si un minijuego dibuja texturas en `_draw()`, hay que cargarlas antes en
`_ready()` con `precargar()`. Si se cargan por primera vez dentro de `_draw()`,
el renderizador de compatibilidad las dibuja en blanco.

## Audio

La música y los ambientes se definen **por escena** en `data/mundo.json`, sección `audio`:

- `lugares`: qué suena según el fondo del pasaje (por ejemplo, `italia` → banquete).
- `pasajes`: excepciones para pasajes puntuales (por ejemplo, *Matar a Thorgrim* queda en silencio).
- `titulo`: música de la portada.
- Cada minijuego puede tener su propio `audio` mientras se juega (por ejemplo, la forja
  silencia los martillazos de fondo para no confundir el ritmo).

Formato: `{"musica": "music_cut.mp3", "ambiente": {"waves.mp3": 1.0, "storm.mp3": 0.4}}`
(`""` = sin música; el número es el volumen de 0 a 1).

Al entrar a una escena, el juego apaga con un fundido lo que sobra y enciende lo que falta.
El audio queda correcto llegues por el camino que llegues, vuelvas atrás o cargues
una partida. En el Twine, en cambio, los sonidos se encendían y apagaban en pasajes
puntuales, y en algunos caminos quedaban sonando para siempre (por ejemplo, el banquete
de Italia seguía sonando el resto del juego si Klas no viajaba contigo). Los comandos
`sonarLoop` y `parar` del Twine ya no se usan; `sonar` (efecto de una vez) sí.

Las derrotas quedan en silencio después del golpe de `boom.mp3`.

`scripts/autoload/audio.gd` tiene una tabla `GANANCIA_DB` que empareja los volúmenes
de los archivos. Venían muy dispares: las olas y el bosque estaban ~30 dB más bajos
que la forja y la batalla. Si agregan un audio nuevo, conviene medirlo con
`ffmpeg -i archivo.mp3 -af volumedetect -f null -` y ajustar su ganancia ahí.

## Pantalla completa

- La casilla del menú muestra el estado **real** de la ventana: si el jugador sale con
  Esc del navegador o con el botón verde de macOS, se desmarca sola.
- En la **web** el navegador solo deja entrar a pantalla completa justo después de un clic
  o una tecla, así que la preferencia no se restaura al abrir el juego (en escritorio sí).
- En itch.io hay que marcar *Fullscreen button* en la configuración del embed, o el
  iframe no permite pantalla completa.

## Volver atrás y guardado

- En una derrota aparece **«Volver a la última decisión»**, que lleva a la última escena
  con más de una opción, con el estado (aliados, objetos, variables) que tenías ese momento.
- «Continuar» en la portada, después de una derrota, también lleva a esa decisión.
- Volver a una escena ya visitada (con ese botón, con «Volver a Italia con Ottavio» o
  con «Volver al inicio») funciona como retroceder en el tiempo: se olvida todo lo
  que pasó después.
- El tutorial de la forja solo se juega la primera vez; al volver a jugar se salta.
  Para que se repita, quitar `"solo_una_vez": true` de su entrada en `mundo.json`.

## Editar la historia

La historia sigue escribiéndose en **Twine**. El archivo original está en `twine/historia.twee`.
Después de editarlo en Twine y exportarlo como Twee (*Build → Export as Twee*):

```
python3 tools/twee_a_json.py twine/historia.twee data/historia.json
```

El convertidor entiende la parte de Harlowe que usa el juego: `(set:)`, `(if:)`,
`(else:)`, `(unless:)`, `(print:)`, `(text-color:)`, links `[[texto->destino]]` y
los `<script>` de sonido (`sonarLoop`, `parar`, `sonar`). Avisa si hay links rotos
o pasajes sin fondo.

Para pasajes nuevos hay que:
- agregar su fondo en `FONDOS` dentro de `tools/twee_a_json.py`;
- si tienen diálogos sin acotación (por ejemplo «—Te lo prometo.»), indicar quién
  habla en `HABLANTES_MANUALES`. Las líneas con acotación («—dijo Klas») se detectan solas;
- si dan o quitan objetos y aliados, agregarlos en `eventos` de `data/mundo.json`.

## Estructura

```
assets/
  backgrounds/   fondos 320x180 (portada.png es el arte original; el resto, generados con IA)
  portraits/     retratos 96x96 (los 9 originales + 6 generados con IA)
  minijuegos/    fondos y sprites de los minijuegos (generados con IA)
  items/         íconos de objetos 64x64 (originales)
  audio/         sonidos del repositorio + 3 recortes cortos (clang, crash, sword_hit)
  fonts/         Alegreya, Cinzel y Noto Sans Runic (licencia OFL)
  tema.tres      tema visual (generado desde scripts/ui/tema.gd)
data/
  historia.json  historia convertida desde Twine (generado, no editar a mano)
  mundo.json     objetos, personajes, eventos de inventario y minijuegos (editable)
scenes/          titulo.tscn, novela.tscn y una escena por minijuego
scripts/
  autoload/juego.gd   estado de la partida, intérprete de la historia, guardado
  autoload/audio.gd   música, ambientes y efectos (buses Musica y Efectos)
  novela.gd           novela visual
  minijuegos/         base, host y los 6 minijuegos
  ui/                 tema, inventario, menú de pausa
tools/
  twee_a_json.py          convertidor Twine -> JSON
  pixelar.py              convierte imágenes (de IA o no) al pixel art del juego
  prompts_arte.md         guía de estilo y prompts para generar arte
  generar_placeholders.py fondos y retratos provisorios (solo crea los que falten)
  pruebas.tscn            pruebas automáticas (ver abajo)
  captura.tscn            herramienta para sacar capturas
  generar_tema.tscn       regenera assets/tema.tres
twine/historia.twee  historia original
```

## Pruebas automáticas

```
godot --headless --path . res://tools/pruebas.tscn                 # rápidas, ~1 minuto
godot --headless --path . res://tools/pruebas.tscn -- --completo   # todas, ~20 minutos
```

Las pruebas revisan que:
- todos los scripts compilen;
- los 68 pasajes se evalúen sin errores con cualquier combinación de variables;
- **todos** los caminos de la historia lleguen a algún lado (búsqueda exhaustiva de
  ~5.800 estados): los 11 finales son alcanzables y no hay pasajes huérfanos;
- cada minijuego se active donde está configurado y pueda ganarse y perderse;
- un bot juegue la novela visual real hasta los 3 finales de victoria, superando los minijuegos,
  y además pase a propósito por las escenas donde el audio del Twine fallaba (Calipso sin Klas,
  Por la fuerza, la tormenta, etc.), comprobando en **cada escena** que suene exactamente
  lo que dice la tabla de audio;
- «Volver a la última decisión» lleve a la decisión correcta con el estado de ese momento;
- «Volver a Italia con Ottavio» no pierda a Ottavio al rehacer el camino.

## Arte

| Qué | Origen |
|---|---|
| Portada, 9 retratos principales, 9 íconos de objetos | Arte original del equipo |
| 22 fondos de escena, 6 retratos secundarios (`padre`, `madre`, `sigrid`, `anciano`, `abuelo`, `guardia`) | Generados con IA (ChatGPT) a partir de una guía de estilo escrita sobre el arte original |
| Fondos y objetos de los minijuegos (`assets/minijuegos/`) | Generados con IA (ChatGPT), igual que los anteriores |

Todo el arte generado pasa por `tools/pixelar.py`, que replica la receta del arte original:
recorta al formato, reduce a 320x180 (fondos) o 96x96 (retratos) y deja 24–32 colores.
Los sprites de los minijuegos conservan la transparencia y se dibujan a escala 4, igual
que los fondos (320x180 → 1280x720).

### Reemplazar o agregar una imagen

1. Generarla con los prompts de `tools/prompts_arte.md` (ahí está la guía de estilo).
2. Convertirla con el nombre del asset que reemplaza:
   ```
   python3 tools/pixelar.py nueva/bosque.png --brillo 0.85 --vista vistas/
   ```
   Los ajustes usados con lo que entregó ChatGPT fueron: fondos `--brillo 0.85`,
   retratos `--realce -1 --brillo 0.8` (salían más saturados y claros que los originales),
   sprites sin ajustes.
3. Abrir Godot: reimporta la imagen solo.

El script no sobrescribe el arte original sin `--forzar`, y `tools/generar_placeholders.py`
ya no pisa imágenes existentes (solo crea las que falten).

**Importante para los fondos:** la caja de texto tapa aproximadamente el tercio inferior
de la pantalla, así que lo importante del dibujo debe ir en la parte de arriba.

| Archivo | Pasajes |
|---|---|
| `salon.png` | Se anuncia una visión |
| `casa_noche.png` | Después de la reunión, La pesadilla |
| `sueno.png` | El sueño, Conflicto interno |
| `aldea_llamas.png` | PERDER - El herrero que se quedó |
| `casa_ralf.png` | En busca de la verdad, La revelación |
| `mar_gris.png` | PERDER - Que vaya otro |
| `muelle.png` | Se izan las velas |
| `tormenta.png` | La primera tormenta, Atravesar la tormenta |
| `mar_amanecer.png` | La aventura |
| `aldea_klas.png` | Escenas de la aldea de Klas (6) |
| `bosque.png` | El bosque de Gisela, Con espada, Sin espada |
| `italia.png` | Escenas de Ottavio (4) |
| `grecia.png` | Escenas de Calipso (5) |
| `frontera.png` | La frontera, Las palabras de Hakan, Por la fuerza |
| `bagdad.png` | La bailarina de Bagdad, El último acertijo, No gracias Aisha |
| `desierto_noche.png` | El pasado de Thorgrim, La propuesta de Thorgrim |
| `desierto.png` | El pueblo del pasado, PERDER - La sombra del norte |
| `forja_hefesto.png` | El reencuentro, La pérdida de un aliado, La forja, PERDER - El martillo de Thorgrim |
| `ruinas.png` | Entre las cenizas, La espada maestra, El temple, PERDER - Acero quebradizo |
| `mar_rojo.png` | Perdidos en el fin del mundo, Las estrellas de Klas y dos derrotas en el mar |
| `batalla.png` | El ejército del norte hasta La verdad (6) |
| `aldea_paz.png` | Los tres finales de victoria |

Las escenas del taller (`herreria`) usan la portada original.
«Una voz entre la gente» no tiene retrato (solo muestra el nombre).

### Pendiente

- `bosque.png` y `desierto_noche.png` tienen azules y morados más saturados que el resto;
  se pueden regenerar pidiendo un bosque de día con rayos de sol.
- Expresiones de los personajes: no están implementadas. ChatGPT entregó solo algunas
  de Asvald, y su cara no coincide con el retrato original.

### Minijuegos

Cada minijuego tiene un fondo con el mismo estilo que la novela:

| Minijuego | Fondo | Sprites |
|---|---|---|
| Forja | `minijuegos/mj_forja` | martillo |
| Tormenta | mar dibujado por código (azul; rojo con `"mar": "ragnarok"`) | barco, rocas |
| Estrella polar | `minijuegos/mj_estrellas` | — |
| Infusión | `minijuegos/mj_hierbas` | 8 hierbas, caldero |
| Mecanismo | `minijuegos/mj_anillos` | — |
| Palabras de Hakan | `minijuegos/mj_anillos` | — |
| Visión | `backgrounds/casa_ralf` | — |
| Sendero / Lobos | `backgrounds/bosque` | — |
| Defensa de la aldea / Duelo | `backgrounds/batalla` | martillo de Thorgrim (duelo) |
| Huida | `backgrounds/forja_hefesto` | martillo de Thorgrim | Lo que se mueve o reacciona (la hoja al rojo,
la barra de ritmo, las estrellas, los anillos rúnicos, las llamas, el mar de la tormenta)
se sigue dibujando por código en `_draw()`, encima del arte.

### Audio

- Falta indicar **la fuente y la licencia de cada sonido** del repositorio en los créditos
  (`scripts/titulo.gd`, función `_creditos`).
- No hay sonidos propios para hervir agua, girar engranajes ni flechas. Se reutilizan
  recortes de `smith.mp3`, `sword.mp3` y `boom.mp3`.
- `music.mp3` suena en la portada y `music2.mp3` desde *La verdad* hasta los finales de victoria (en Twine no se usaban).

## Notas de diseño

- Perder en la **historia** (pasajes PERDER) permite volver a la última decisión o al
  inicio. Perder un **minijuego** solo pide reintentarlo.
- La rama «Atravesar la tormenta» siempre termina en derrota más adelante
  (el barco dañado se hunde al volver), tal como en el Twine. El minijuego de la
  tormenta está en esa rama, así que el jugador lo supera y aun así pierde después.
- El indicador «Fase N» y el letrero al cambiar de fase vienen de las columnas del
  mapa de Twine (las 12 etapas del viaje del héroe).
