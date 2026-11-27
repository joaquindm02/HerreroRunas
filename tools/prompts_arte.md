# Arte con IA: un prompt por imagen

Cada bloque de este archivo es un prompt **completo**: se copia tal cual en el generador
de imágenes. Están en inglés porque los generadores responden mejor así.

## Cómo entregar

Guarda cada imagen con el **nombre exacto** indicado, en esta estructura dentro del
proyecto (la carpeta `arte_ia/` no se sube a git):

```
HerreroRunas/arte_ia/
  1_retratos/      padre.png, madre.png, ...
  2_expresiones/   asvald_enojado.png, ...
  3_fondos/        aldea_klas.png, grecia.png, ...
  4_minijuegos/    mj_forja.png, sprite_martillo.png, hierba_sauce.png, ...
```

- Cualquier tamaño sirve; mientras más grande, mejor. Formato PNG (JPG también funciona).
- No hace falta entregar todo de una vez: el **Lote 1** ya mejora mucho el juego.
- Si una imagen no te convence, genera varias y deja solo la mejor.
- Después yo las convierto con `tools/pixelar.py`, las reviso dentro del juego y hago
  los cambios de código que necesiten (expresiones y minijuegos).

### Lotes sugeridos

| Lote | Qué | Imágenes |
|---|---|---|
| 1 | Familia de Asvald + 6 fondos más vistos | padre, madre, sigrid, aldea_klas, grecia, batalla, ruinas, italia, forja_hefesto |
| 2 | Resto de retratos y fondos | abuelo, anciano, guardia + 16 fondos |
| 3 | Expresiones | 7 imágenes |
| 4 | Minijuegos | 4 fondos + 12 sprites |

## Antes de generar

- **Usa imagen de referencia siempre que la herramienta lo permita** (Midjourney
  `--sref`/`--cref`, ChatGPT o Gemini subiendo una imagen, IP-Adapter en Stable Diffusion):
  - fondos y minijuegos → `assets/backgrounds/portada.png`;
  - retratos → el retrato original indicado en cada uno;
  - expresiones → el retrato del mismo personaje (obligatorio).
- **Prompt negativo** (si la herramienta tiene ese campo), igual para todas:
  ```
  text, letters, words, watermark, signature, logo, frame, border, blurry, 3d render, photo, photorealistic, anime chibi, modern clothing, extra fingers, cropped head
  ```
- **Formato**: fondos en **16:9**; retratos, expresiones y sprites en **1:1**.

---

## Set 1 · Retratos que faltan (1:1)

Referencia: `assets/portraits/asvald.png` para la familia; `ralf.png` para los demás.

### `padre.png` — Padre de Asvald · Lote 1
```
Detailed pixel art character portrait in a painterly 16-bit style, bust shot from the chest up, three-quarter view, head in the upper half of the frame, warm dramatic side lighting, rich earthy palette, Viking saga visual novel. An older Norse blacksmith in his fifties, father of a young blond smith: grey-streaked dark blond hair tied back, thick braided grey beard, kind but proud eyes, weathered face, a worn brown leather blacksmith apron over a linen shirt, soot on his strong forearms. Background: warm forge interior with glowing embers and hanging tools, softly blurred. No text, no border. Square 1:1.
```

### `madre.png` — Madre de Asvald · Lote 1
```
Detailed pixel art character portrait in a painterly 16-bit style, bust shot from the chest up, three-quarter view, head in the upper half of the frame, warm dramatic side lighting, rich earthy palette, Viking saga visual novel. A Norse woman in her forties, mother of a blacksmith family: long dark blond hair in a crown braid, warm gentle and worried expression, wool dress in muted blue with an embroidered apron dress held by two oval bronze brooches and a string of amber beads. Background: cozy Viking longhouse interior with a hearth fire, softly blurred. No text, no border. Square 1:1.
```

### `sigrid.png` — Sigrid, hermana pequeña · Lote 1
```
Detailed pixel art character portrait in a painterly 16-bit style, bust shot from the chest up, three-quarter view, head in the upper half of the frame, warm dramatic side lighting, rich earthy palette, Viking saga visual novel. A Norse girl about nine years old, little sister of a blacksmith: light blond hair in two braids, freckles, curious playful smile as if telling a riddle, simple wool dress with a small fur collar. Background: Viking village at dusk with wooden longhouses, softly blurred. No text, no border. Square 1:1.
```

### `anciano.png` — Sabio de la aldea de Klas · Lote 2
```
Detailed pixel art character portrait in a painterly 16-bit style, bust shot from the chest up, three-quarter view, head in the upper half of the frame, warm dramatic side lighting, rich earthy palette, Viking saga visual novel. An elderly Viking village elder with a long white braided beard and bald head, wise calm expression, wearing brightly dyed wool clothing with colorful woven patterns in red, blue and yellow, holding a carved walking staff. Background: a village of brightly painted wooden houses under a cold northern sky, softly blurred. No text, no border. Square 1:1.
```

### `abuelo.png` — Abuelo de Aisha · Lote 2
```
Detailed pixel art character portrait in a painterly 16-bit style, bust shot from the chest up, three-quarter view, head in the upper half of the frame, warm dramatic side lighting, rich earthy palette, Viking saga visual novel. An old Middle Eastern desert guardian in his seventies, long white beard, weathered brown skin, deep solemn tired eyes carrying an old guilt, cream turban with a red band, layered sand-colored robes and a dark cloak. Background: torch-lit stone passage carved inside a mountain, softly blurred. No text, no border. Square 1:1.
```

### `guardia.png` — Guardia de la frontera · Lote 2
```
Detailed pixel art character portrait in a painterly 16-bit style, bust shot from the chest up, three-quarter view, head in the upper half of the frame, warm dramatic side lighting, rich earthy palette, Viking saga visual novel. A stern medieval Anatolian city gate guard, short dark beard, suspicious frown, conical steel helmet over a wrapped cloth, scale armor over a red tunic, holding a tall spear across his body. Background: sandstone city walls and gate at dusk, softly blurred. No text, no border. Square 1:1.
```

---

## Set 2 · Expresiones (1:1) · Lote 3

**Obligatorio subir el retrato original como referencia.** El prompt pide que solo
cambie la cara: si la ropa, el fondo o el encuadre cambian mucho, genera de nuevo.

### `asvald_enojado.png` — referencia: `assets/portraits/asvald.png`
```
Use the reference image as the exact same character: keep the same face, long dark blond hair with braids, short beard, leather blacksmith apron, hammer on the shoulder, framing, lighting, background and pixel art style. Only change the facial expression to: angry and proud, furrowed brows, clenched jaw, eyes narrowed in defiance. Detailed pixel art character portrait in a painterly 16-bit style. No text, no border. Square 1:1.
```

### `asvald_triste.png` — referencia: `assets/portraits/asvald.png`
```
Use the reference image as the exact same character: keep the same face, long dark blond hair with braids, short beard, leather blacksmith apron, hammer on the shoulder, framing, lighting, background and pixel art style. Only change the facial expression to: grieving and heartbroken, eyes lowered, brows raised in pain, mouth tight, a trace of tears. Detailed pixel art character portrait in a painterly 16-bit style. No text, no border. Square 1:1.
```

### `asvald_decidido.png` — referencia: `assets/portraits/asvald.png`
```
Use the reference image as the exact same character: keep the same face, long dark blond hair with braids, short beard, leather blacksmith apron, hammer on the shoulder, framing, lighting, background and pixel art style. Only change the facial expression to: calm and determined, steady gaze straight ahead, slight confident set of the mouth, a humble leader. Detailed pixel art character portrait in a painterly 16-bit style. No text, no border. Square 1:1.
```

### `thorgrim_furioso.png` — referencia: `assets/portraits/thorgrim.png`
```
Use the reference image as the exact same character: keep the same face, dark hair and beard, heavy fur cloak, amulet, framing, lighting, background and pixel art style. Only change the facial expression to: blind fury, teeth bared, eyes wide with hatred, veins on the temple, shouting. Detailed pixel art character portrait in a painterly 16-bit style. No text, no border. Square 1:1.
```

### `thorgrim_dolido.png` — referencia: `assets/portraits/thorgrim.png`
```
Use the reference image as the exact same character: keep the same face, dark hair and beard, heavy fur cloak, amulet, framing, lighting, background and pixel art style. Only change the facial expression to: old buried pain surfacing, haunted distant eyes, brows drawn together, a hard man close to breaking. Detailed pixel art character portrait in a painterly 16-bit style. No text, no border. Square 1:1.
```

### `klas_serio.png` — referencia: `assets/portraits/klas.png`
```
Use the reference image as the exact same character: keep the same face, red hair, beard, fur cloak, star chart, starry night background, framing, lighting and pixel art style. Only change the facial expression to: serious and focused for the first time, no smile, eyes fixed on the sky, quiet concentration. Detailed pixel art character portrait in a painterly 16-bit style. No text, no border. Square 1:1.
```

### `klas_enfermo.png` — referencia: `assets/portraits/klas.png`
```
Use the reference image as the exact same character: keep the same face, red hair, beard, fur cloak, framing and pixel art style. Only change him to look gravely ill with fever: pale sweaty skin, half-closed tired eyes, damp hair stuck to the forehead, a weak attempt at a smile. Detailed pixel art character portrait in a painterly 16-bit style. No text, no border. Square 1:1.
```

---

## Set 3 · Fondos de escena (16:9)

Referencia: `assets/backgrounds/portada.png`. La caja de texto tapa el **tercio
inferior**, por eso todos piden lo importante arriba.

### `aldea_klas.png` · Lote 1 · 40 páginas
```
Detailed pixel art illustration in a painterly 16-bit style, cinematic wide shot, warm dramatic side lighting, rich earthy palette with muted blues, Viking saga atmosphere, soft atmospheric depth, clear readable shapes. A distant Viking village unlike any other: wooden longhouses painted in bright red, blue, yellow and green with carved dragon roof ends, colorful banners, villagers in unusual colorful clothing seen tiny in the distance, snowy mountains behind, cold clear northern sky in late afternoon. The main subject sits in the upper two thirds of the image; the bottom third is a simple grassy path. No main characters, no text, no letters, no UI, no border. Aspect ratio 16:9.
```

### `grecia.png` · Lote 1 · 32 páginas
```
Detailed pixel art illustration in a painterly 16-bit style, cinematic wide shot, warm dramatic side lighting, rich earthy palette with Mediterranean ochre and turquoise, Viking saga atmosphere, soft atmospheric depth, clear readable shapes. Ruins of an ancient Greek temple on a sunny hillside: broken white marble columns, a fallen pediment, wild herbs, lavender and yellow chamomile growing between the stones, olive trees, the sea glimpsed far away under a bright sky. The main subject sits in the upper two thirds of the image; the bottom third is simple stone ground with herbs. No main characters, no text, no letters, no UI, no border. Aspect ratio 16:9.
```

### `batalla.png` · Lote 1 · 31 páginas
```
Detailed pixel art illustration in a painterly 16-bit style, cinematic wide shot, dramatic lighting from a burning sky, palette of blood red, ash grey, snow white and dark browns, Viking saga atmosphere, soft atmospheric depth, clear readable shapes. Ragnarok: a blood-red apocalyptic sky over a snowy field, a huge army of northern Viking warriors with round shields, spears and banners facing a small Viking village with a wooden palisade, smoke rising from some roofs, snowy mountains behind. The main subject sits in the upper two thirds of the image; the bottom third is a simple trampled snowy field. No main characters, no text, no letters, no UI, no border. Aspect ratio 16:9.
```

### `ruinas.png` · Lote 1 · 24 páginas
```
Detailed pixel art illustration in a painterly 16-bit style, cinematic wide shot, warm dramatic side lighting, rich earthy palette of deep browns and burnt orange, Viking saga atmosphere, soft atmospheric depth, clear readable shapes. The legendary forge inside a mountain after its collapse: broken stone pillars, a caved-in ceiling with a shaft of daylight, heaps of rubble, and in the middle a small improvised forge with a glowing fire, a leather bellows and an anvil, dust floating in the light. The main subject sits in the upper two thirds of the image; the bottom third is simple rubble-strewn floor. No main characters, no text, no letters, no UI, no border. Aspect ratio 16:9.
```

### `italia.png` · Lote 1 · 23 páginas
```
Detailed pixel art illustration in a painterly 16-bit style, cinematic wide shot, warm golden lighting, rich earthy palette with turquoise sea and terracotta, Viking saga atmosphere, soft atmospheric depth, clear readable shapes. A medieval Italian harbor town: stone houses with terracotta roofs climbing a hill, a turquoise sea with fishing boats, and in front a long outdoor feast table with bread, cheese, olives, wine jugs and golden olive oil amphorae under a vine pergola. The main subject sits in the upper two thirds of the image; the bottom third is a simple stone-paved terrace. No main characters, no text, no letters, no UI, no border. Aspect ratio 16:9.
```

### `forja_hefesto.png` · Lote 1 · 22 páginas
```
Detailed pixel art illustration in a painterly 16-bit style, cinematic wide shot, warm dramatic lighting from molten metal, rich earthy palette of deep browns, burnt orange and gold, Viking saga atmosphere, soft atmospheric depth, clear readable shapes. The legendary Forge of Hephaestus carved inside a mountain: a gigantic ancient stone anvil, channels of glowing molten metal, a colossal furnace, torches on walls carved with runes and ancient symbols, a mythic and sacred atmosphere. The main subject sits in the upper two thirds of the image; the bottom third is a simple stone floor. No main characters, no text, no letters, no UI, no border. Aspect ratio 16:9.
```

### `bagdad.png` · Lote 2 · 21 páginas
```
Detailed pixel art illustration in a painterly 16-bit style, cinematic wide shot, warm golden-hour lighting, rich palette of gold, sand, deep red and turquoise tiles, Viking saga atmosphere, soft atmospheric depth, clear readable shapes. A bustling medieval Baghdad bazaar: domes and minarets against an orange sky, colorful market awnings, piles of spices, hanging silk and brass lanterns, palm trees, a crowd seen small in the distance. The main subject sits in the upper two thirds of the image; the bottom third is a simple dusty street. No main characters, no text, no letters, no UI, no border. Aspect ratio 16:9.
```

### `frontera.png` · Lote 2 · 20 páginas
```
Detailed pixel art illustration in a painterly 16-bit style, cinematic wide shot, warm dusk lighting, rich palette of sandstone, gold and purple sky, Viking saga atmosphere, soft atmospheric depth, clear readable shapes. The massive sandstone walls and great gate of a medieval Anatolian city closing the road to the east: towers, guards on the battlements, merchants' carts and camels waiting at the gate, a dusty road leading to it. The main subject sits in the upper two thirds of the image; the bottom third is the simple dusty road. No main characters, no text, no letters, no UI, no border. Aspect ratio 16:9.
```

### `bosque.png` · Lote 2 · 18 páginas
```
Detailed pixel art illustration in a painterly 16-bit style, cinematic wide shot, dramatic lighting with thin sunbeams, palette of deep forest greens, moss and warm brown, Viking saga atmosphere, soft atmospheric depth, clear readable shapes. An ancient Germanic forest so dense it looks like night at midday, huge dark trunks, and in the center an enormous ancient oak with twisted roots and carved marks on its bark, lit by a few beams of light, ferns and mist. The main subject sits in the upper two thirds of the image; the bottom third is a simple forest floor with ferns. No main characters, no text, no letters, no UI, no border. Aspect ratio 16:9.
```

### `mar_rojo.png` · Lote 2 · 18 páginas
```
Detailed pixel art illustration in a painterly 16-bit style, cinematic wide shot, dramatic lighting, palette of blood red, black and dark crimson, Viking saga atmosphere, soft atmospheric depth, clear readable shapes. Ragnarok at sea: a lone Viking longship with a red and white striped sail lost on a raging dark sea, the sky blood red with heavy clouds, the sun a faint dark disc, huge waves. The main subject sits in the upper two thirds of the image; the bottom third is simple dark water. No main characters, no text, no letters, no UI, no border. Aspect ratio 16:9.
```

### `aldea_paz.png` · Lote 2 · 16 páginas (finales de victoria)
```
Detailed pixel art illustration in a painterly 16-bit style, cinematic wide shot, warm soft summer lighting, rich earthy palette with green meadows and blue fjord, Viking saga atmosphere, soft atmospheric depth, clear readable shapes. A peaceful Viking village by a fjord on a bright summer day after the war: longhouses with smoke from the chimneys, a blacksmith's workshop with an open door, merchant ships from distant lands with colorful sails in the harbor, a clear blue sky. The main subject sits in the upper two thirds of the image; the bottom third is a simple green meadow. No main characters, no text, no letters, no UI, no border. Aspect ratio 16:9.
```

### `desierto_noche.png` · Lote 2 · 10 páginas
```
Detailed pixel art illustration in a painterly 16-bit style, cinematic wide shot, warm campfire light against a cool night, palette of deep indigo, purple and fire orange, Viking saga atmosphere, soft atmospheric depth, clear readable shapes. A desert at night: rolling dunes, a small campfire with bedrolls around it in the middle distance, an immense starry sky with the Milky Way and a thin crescent moon. The main subject sits in the upper two thirds of the image; the bottom third is simple dark sand. No main characters, no text, no letters, no UI, no border. Aspect ratio 16:9.
```

### `desierto.png` · Lote 2 · 10 páginas
```
Detailed pixel art illustration in a painterly 16-bit style, cinematic wide shot, warm dramatic side lighting, palette of sand, ochre and red rock, Viking saga atmosphere, soft atmospheric depth, clear readable shapes. A hidden desert village of mud-brick houses among dunes and red rocks, at the foot of a rocky mountain with an ancient carved stone entrance, palm trees by a small well, heat haze. The main subject sits in the upper two thirds of the image; the bottom third is simple sand. No main characters, no text, no letters, no UI, no border. Aspect ratio 16:9.
```

### `casa_ralf.png` · Lote 2 · 10 páginas
```
Detailed pixel art illustration in a painterly 16-bit style, cinematic wide shot, warm firelight, rich earthy palette of deep browns and amber, Viking saga atmosphere, soft atmospheric depth, clear readable shapes. Interior of an old Norse seer's hut: a central hearth fire, bundles of herbs and bones hanging from the beams, runestones and carved wooden idols on shelves, furs on a bench, smoke curling toward the roof. The main subject sits in the upper two thirds of the image; the bottom third is a simple earthen floor. No main characters, no text, no letters, no UI, no border. Aspect ratio 16:9.
```

### `muelle.png` · Lote 2 · 8 páginas
```
Detailed pixel art illustration in a painterly 16-bit style, cinematic wide shot, soft dawn lighting, palette of cold blue, grey and warm wood, Viking saga atmosphere, soft atmospheric depth, clear readable shapes. A wooden Viking dock at dawn with a longship ready to sail, red and white striped sail, shields along the hull, a calm fjord and snowy mountains behind, mist on the water. The main subject sits in the upper two thirds of the image; the bottom third is the simple wooden planks of the dock. No main characters, no text, no letters, no UI, no border. Aspect ratio 16:9.
```

### `sueno.png` · Lote 2 · 7 páginas
```
Detailed pixel art illustration in a painterly 16-bit style, cinematic wide shot, dramatic dreamlike lighting, palette of blood red, black and ember orange, Viking saga atmosphere, soft atmospheric depth, clear readable shapes. A nightmare vision: silhouettes of foreign cities (domes, minarets, Greek columns) merged with a Viking village, all burning together under a swirling red sky, distorted and dreamlike. The main subject sits in the upper two thirds of the image; the bottom third is simple dark ground. No main characters, no text, no letters, no UI, no border. Aspect ratio 16:9.
```

### `casa_noche.png` · Lote 2 · 7 páginas
```
Detailed pixel art illustration in a painterly 16-bit style, cinematic wide shot, dim warm ember light against cool moonlight, palette of dark browns, amber and night blue, Viking saga atmosphere, soft atmospheric depth, clear readable shapes. Inside a Viking longhouse at night: a wooden bed with furs, dying hearth embers, a small window showing stars, a candle on a wooden table, tools hanging on the wall. The main subject sits in the upper two thirds of the image; the bottom third is a simple wooden floor. No main characters, no text, no letters, no UI, no border. Aspect ratio 16:9.
```

### `tormenta.png` · Lote 2 · 7 páginas
```
Detailed pixel art illustration in a painterly 16-bit style, cinematic wide shot, dramatic lightning light, palette of dark navy, storm grey and white foam, Viking saga atmosphere, soft atmospheric depth, clear readable shapes. A Viking longship fighting a violent storm at night: enormous waves, a bolt of lightning, heavy rain, sharp black rocks near a cliff coast. The main subject sits in the upper two thirds of the image; the bottom third is simple dark churning water. No main characters, no text, no letters, no UI, no border. Aspect ratio 16:9.
```

### `salon.png` · Lote 2 · 7 páginas
```
Detailed pixel art illustration in a painterly 16-bit style, cinematic wide shot, warm firelight, rich earthy palette of deep browns and amber, Viking saga atmosphere, soft atmospheric depth, clear readable shapes. A great Viking mead hall during a storm: carved wooden pillars, round painted shields on the walls, a long central fire, the whole village gathered as dark silhouettes, rain visible through the open door. The main subject sits in the upper two thirds of the image; the bottom third is a simple wooden floor. No main characters, no text, no letters, no UI, no border. Aspect ratio 16:9.
```

### `aldea_llamas.png` · Lote 2 · 4 páginas (derrota)
```
Detailed pixel art illustration in a painterly 16-bit style, cinematic wide shot, dramatic fire lighting, palette of fire orange, blood red and black, Viking saga atmosphere, soft atmospheric depth, clear readable shapes. A Viking village burning at night: longhouses engulfed in flames, a red sky full of smoke and falling ash, a lone blacksmith's workshop still standing in the foreground shadows. The main subject sits in the upper two thirds of the image; the bottom third is simple dark ground. No main characters, no text, no letters, no UI, no border. Aspect ratio 16:9.
```

### `mar_gris.png` · Lote 2 · 4 páginas (derrota)
```
Detailed pixel art illustration in a painterly 16-bit style, cinematic wide shot, flat overcast lighting, palette of cold greys and slate blue, Viking saga atmosphere, soft atmospheric depth, clear readable shapes. A lonely grey sea under a heavy overcast sky, a single distant Viking ship sailing away toward the horizon, a melancholic farewell. The main subject sits in the upper two thirds of the image; the bottom third is simple grey water. No main characters, no text, no letters, no UI, no border. Aspect ratio 16:9.
```

### `mar_amanecer.png` · Lote 2 · 3 páginas
```
Detailed pixel art illustration in a painterly 16-bit style, cinematic wide shot, warm sunrise lighting, palette of gold, peach and deep blue, Viking saga atmosphere, soft atmospheric depth, clear readable shapes. A calm sea at sunrise after a storm, a Viking longship with a red and white striped sail heading toward the rising sun, golden reflections on the water, a few seabirds. The main subject sits in the upper two thirds of the image; the bottom third is simple calm water. No main characters, no text, no letters, no UI, no border. Aspect ratio 16:9.
```

---

## Set 4 · Minijuegos · Lote 4

Hoy los minijuegos se dibujan con figuras simples. Con estas imágenes los rehago con el
mismo estilo que el resto.

### Fondos de minijuego (16:9)

Estos fondos van **detrás** de las piezas que se mueven, así que deben ser tranquilos y
dejar libre la zona central.

#### `mj_forja.png` — taller de la forja
```
Detailed pixel art illustration in a painterly 16-bit style, wide shot, warm dramatic forge lighting, rich earthy palette of deep browns and burnt orange, Viking saga atmosphere. Interior of a Viking blacksmith workshop: a glowing stone furnace on the left, tools and tongs hanging on the wall, barrels and a quenching trough, and a dark iron anvil standing in the lower center of the image. The center and upper middle are calm and uncluttered. No people, no text, no letters, no UI, no border. Aspect ratio 16:9.
```

#### `mj_estrellas.png` — cielo para buscar la estrella polar
```
Detailed pixel art illustration in a painterly 16-bit style, wide shot, night scene, palette of deep navy, indigo and faint purple. An empty night sky over the dark silhouette of a Viking village of small wooden houses on a low hill at the very bottom of the image. The sky must have NO stars and NO moon: only a smooth dark gradient with a few faint wisps of cloud. No people, no text, no letters, no UI, no border. Aspect ratio 16:9.
```

#### `mj_hierbas.png` — mesa de la herborista
```
Detailed pixel art illustration in a painterly 16-bit style, wide shot, warm soft daylight, palette of ochre, sand, olive green and terracotta, Mediterranean atmosphere. Top-down view of a large weathered wooden table in a Greek ruin, scattered with a few dried leaves, a mortar and pestle in one corner and a clay jug in another, the middle of the table empty and clean. No people, no text, no letters, no UI, no border. Aspect ratio 16:9.
```

#### `mj_anillos.png` — superficie para el mecanismo
```
Detailed pixel art illustration in a painterly 16-bit style, wide shot, warm lamp lighting, palette of dark wood, bronze and amber. Top-down view of a dark wooden table inside a Baghdad workshop with a silk cloth, a brass oil lamp, a few scattered coins and scrolls near the edges, the center of the table completely empty. No people, no text, no letters, no UI, no border. Aspect ratio 16:9.
```

### Sprites (1:1)

Objetos sueltos que se mueven en pantalla. Todos van sobre **fondo magenta plano**
para poder recortarlos. Si tu herramienta exporta PNG con fondo transparente, mejor
todavía (en ese caso ignora lo del magenta).

#### `sprite_martillo.png` — martillo de herrero de Asvald
```
Detailed pixel art game sprite in a painterly 16-bit style, warm side lighting, rich earthy palette. A single Viking blacksmith's hammer seen from the side, lying horizontally: worn dark iron head on the left, wooden handle wrapped in leather on the right. Single object centered with margin around it, isolated on a solid flat magenta background (#FF00FF), no shadow, no text, no border. Square 1:1.
```

#### `sprite_martillo_thorgrim.png` — martillo de guerra de Thorgrim
```
Detailed pixel art game sprite in a painterly 16-bit style, warm side lighting, rich earthy palette. A single huge Viking war hammer standing upright, head at the top: a massive dark iron head engraved with runes, a long thick wooden shaft wrapped in leather bands. Single object centered with margin around it, isolated on a solid flat magenta background (#FF00FF), no shadow, no text, no border. Square 1:1.
```

#### `sprite_barco.png` — barco visto desde arriba (tormenta)
```
Detailed pixel art game sprite in a painterly 16-bit style, warm side lighting, rich earthy palette. A single Viking longship seen exactly from above (top-down view), bow pointing up: wooden hull, red and white round shields along both sides, a red and white striped sail, oars sticking out on both sides. Single object centered with margin around it, isolated on a solid flat magenta background (#FF00FF), no water, no shadow, no text, no border. Square 1:1.
```

#### `sprite_roca.png` — roca en el mar (tormenta)
```
Detailed pixel art game sprite in a painterly 16-bit style, cool lighting, palette of dark grey stone and white sea foam. A single jagged sea rock seen from above (top-down view), dark wet stone with a ring of white foam around its edge. Single object centered with margin around it, isolated on a solid flat magenta background (#FF00FF), no water, no shadow, no text, no border. Square 1:1.
```

#### `sprite_olla.png` — olla de la infusión
```
Detailed pixel art game sprite in a painterly 16-bit style, warm side lighting, rich earthy palette. A single Greek terracotta cooking pot with two handles, seen from the front, filled with greenish herbal water, a little steam rising. Single object centered with margin around it, isolated on a solid flat magenta background (#FF00FF), no fire, no shadow, no text, no border. Square 1:1.
```

#### Las 8 hierbas de Calipso

El minijuego pide elegir 3 de estas 8, así que cada una debe reconocerse sola. Usa
`assets/items/item_hierbas.png` como referencia de estilo. El prompt es el mismo para
todas; solo cambia la descripción entre corchetes.

```
Detailed pixel art game sprite in a painterly 16-bit style, warm side lighting, rich earthy palette, botanical illustration. [DESCRIPCIÓN]. Single object centered with margin around it, isolated on a solid flat magenta background (#FF00FF), no shadow, no text, no border. Square 1:1.
```

| Archivo | Reemplaza `[DESCRIPCIÓN]` por |
|---|---|
| `hierba_sauce.png` | `A curled strip of willow bark, pale brown outside and reddish inside, with two thin willow leaves` |
| `hierba_menta.png` | `A sprig of fresh mint with bright green serrated leaves` |
| `hierba_manzanilla.png` | `A small bunch of chamomile flowers with white petals and bright yellow centers on thin green stems` |
| `hierba_adelfa.png` | `A branch of oleander with clusters of pink flowers and long narrow dark green leaves` |
| `hierba_salvia.png` | `A sprig of sage with soft silvery grey-green velvety oval leaves` |
| `hierba_ajenjo.png` | `A sprig of wormwood with finely divided silvery feathery leaves and tiny yellow buds` |
| `hierba_roble.png` | `A thick rough chunk of dark oak bark with deep grooves and a small oak leaf` |
| `hierba_lavanda.png` | `A small bundle of lavender with purple flower spikes tied with string` |
