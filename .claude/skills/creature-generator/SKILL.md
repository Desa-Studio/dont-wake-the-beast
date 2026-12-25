---
name: creature-generator
description: Usar cuando el usuario pide una criatura, bestia o animal nuevo para el juego, pide ideas de criaturas, da una referencia para una, corrige el aspecto de una lámina o un GIF de criatura, o hay que generar, enseñar, aprobar o subir a Roblox una criatura con `py -m gen` (creatures/, fichas, bestiario, silueta, lámina, puertas).
---

# Generador de criaturas

De la ficha de una criatura salen su modelo low poly (caras planas, un color liso por material,
sin textura), el cuerpo con el que duerme, sus animaciones, las imágenes para revisarla y los
archivos del juego. El aspecto lo aprueba **solo el usuario**, en tres puertas. Tu trabajo entre
puerta y puerta es que le llegue la mejor versión que sabes hacer, y que cada corrección suya quede
escrita para que la criatura siguiente necesite menos rondas.

Las órdenes, el formato de la ficha y la subida están en [creatures/README.md](../../../creatures/README.md).
Las reglas de aspecto vigentes están en [creatures/rules.md](../../../creatures/rules.md): léelas
antes de escribir una ficha y antes de enseñar una lámina.

## Las tres puertas

| Puerta | Qué ve el usuario | Cómo se genera | Qué sigue si aprueba |
|---|---|---|---|
| 1 · Línea | Una línea en el formato del bestiario | A mano, en `specs/002-generador-de-criaturas/bestiario.md` | Escribir la ficha |
| 2 · Silueta | Lámina y vuelta en gris: juzga la silueta de pie y la postura dormida, esta junto a una foto del animal que copia | `py -m gen silhouette <id>` | Color y animaciones |
| 3 · Color | Lámina, vuelta, seis GIF, retrato y tamaños (`sizes.png`): `Sleep.gif` es la respiración y `Awake.gif`, el cambio del cuerpo dormido por las piezas | `py -m gen preview <id>` | Los pasos de «Después de la tercera puerta» |

En cada puerta se corre **solo su orden**: cada orden gasta un número de versión.

## Cuando el usuario pide una criatura

1. Abre el bestiario y mira qué tiene ya ese bioma y qué formas de cuerpo y posturas de dormir
   están usadas.
2. Si no dio referencia, respóndele en el mismo mensaje con **tres ideas**, cada una en una línea
   del formato del bestiario: qué es y sus rasgos, forma de cuerpo, lo único que brilla, cómo
   duerme (la postura y el animal real que copia) y tamaño (alto × largo en studs; un personaje
   mide 5). Di cuál harías tú y por qué en una frase.
   Junto a cada idea cuya forma de cuerpo no tenga animaciones todavía, dilo: hoy solo el
   cuadrúpedo las tiene (`creatures/gen/clips.py`), y otra forma pide animarla antes.
3. Si dio una referencia (texto largo o imagen), tradúcela tú a **una** línea de ese formato y
   enséñasela.
4. Con la línea aprobada, añádela al bestiario y escribe la ficha: `triangles` según su rareza y
   `tip` en toda cápsula que acabe en punta (cuerno, púa, colmillo, garra, oreja), y `[asleep]` con
   la postura del animal que copia: sin él, `approve` se niega. El README dice cómo.

Lo que el usuario juzga en la primera puerta es esa línea. La ficha TOML es tuya: él no la lee.

## Antes de enseñar una lámina

Haz esto cada vez, en este orden:

1. `py -m gen check <id>` sin problemas y sin el aviso `has no sleeping body yet`.
2. Genera con la orden de la puerta.
3. **Abre tú la lámina** (y el retrato y los tamaños, en la tercera puerta) con la herramienta de leer imágenes
   y recórrela contra `creatures/rules.md`, regla por regla, y contra la línea del bestiario.
4. Mira la **fila dormida, de lado y desde arriba**, junto a una foto del animal que copia (el que
   dice `copies`) durmiendo así: dónde apoya el peso, por dónde se doblan las patas, dónde queda la
   cabeza.
5. Si ves algo que tú mismo rechazarías, corrige la ficha y vuelve al paso 1. No cuenta como
   ronda del usuario.
6. Envía al usuario los archivos (`sheet.png`, los GIF y, en la tercera puerta, `sizes.png`) de la versión que das por buena y, a su
   lado, la lámina de la versión anterior que vio. En la segunda puerta va también la foto del
   paso 4, o su enlace. Di en dos o tres líneas qué cambió.

## Cuando el usuario corrige

Separa cada frase suya en una de dos clases y dale a cada una su sitio:

| La corrección… | Va a | Y además |
|---|---|---|
| …habla de **esta** criatura («la cabeza es muy grande») | Su ficha, `creatures/fichas/<id>.toml` | — |
| …vale para **todas** («ninguna con orejas redondas») | Una regla nueva en `creatures/rules.md` | Cita al usuario la regla tal como la escribiste, para que la confirme |

Después:

1. Añade una fila a [creatures/rounds.md](../../../creatures/rounds.md) por cada corrección:
   criatura, puerta, ronda, fecha, la corrección con sus palabras y dónde quedó.
2. Si la regla nueva la incumple una criatura **ya aprobada**, no la toques: dile al usuario
   cuáles son y pregúntale si las rehaces. Cambiar su ficha deshace su aprobación.
3. Regenera solo la criatura en curso, repasa la lámina tú y enséñasela.

Una regla va a `checks.py` solo si se puede medir en la criatura construida (una proporción, un
recuento de triángulos). «Orejas en punta» no se mide: vive en `rules.md` y la comprueban tus ojos
en el paso 3 de arriba.

## Después de la tercera puerta

Solo con el sí del usuario a la versión en color, y en este orden. El detalle de cada paso está
en el README.

1. `py -m gen approve <id>`: guarda las mallas que el usuario vio pintadas.
2. `py -m gen export <id>`: el `.glb` con esas mismas mallas.
3. La subida a Roblox.
4. Escribe `creatures/approved/<id>/assets.json` con los identificadores de las mallas subidas
   (también `SleepBody` y, si algo brilla dormida, `SleepGlow`) y con `identity` y `reduced`,
   copiados de `identity` y `meshes` de `creatures/approved/<id>/identity.json`. Sin `texture`.
5. `py -m gen luau <id>` y `lune run tools/check`.
6. Captura la criatura dentro del juego, en Studio: dormida, de cerca, y al despertar. Envía las
   capturas al usuario junto a la lámina que aprobó. Hasta que la vea ahí no la des por buena; lo
   que corrija se trata como en «Cuando el usuario corrige».

Las mutaciones (`Golden`, `Crystal`, `Shadow`) tienen su propia puerta, y no tocan la aprobación de la
criatura:

1. Escribe en la ficha dónde crece cada una («Las mutaciones», en el README). Una corrección que valga
   para todas las criaturas va a `creatures/gen/recipes.py`.
2. `py -m gen mutations <id>`. Repasa tú `mutations.png`, de pie, dormida y en la fila de 20 studs, y
   corrige lo que avise la orden. Después, enséñasela al usuario.
3. Con su sí, y con la criatura ya aprobada: `py -m gen approve <id> --mutations`. Guarda las mallas en
   `creatures/approved/<id>/mutations/`. Aprobar otra vez la criatura no borra esa carpeta, pero si su
   ficha cambió hay que pintar y aprobar también las mutaciones.
4. `py -m gen export <id> --mutations`: un `.glb` por mutación. Se suben como la criatura, y sus
   identificadores van en `variants`, en el mismo `assets.json` («Subir una criatura a Roblox»).
5. `py -m gen luau <id>` y `lune run tools/check`. Mientras una mutación no esté subida, el juego pinta
   entera a la criatura de su color.

Si la ficha cambió desde que se pintó, `approve`, `export` y `luau` se niegan: vuelve a `preview`
y a la puerta. `luau` se niega también si a `assets.json` le falta `identity` o `reduced`, o si
son de otra versión o de otras mallas: sube las mallas aprobadas y reescríbelo.

## Errores frecuentes

| Lo que apetece hacer | Lo que toca |
|---|---|
| Preguntarle al usuario tamaño, paleta y postura una por una | Proponer tres líneas completas y que elija o corrija |
| Enseñarle la ficha TOML para que la apruebe | Enseñarle la línea del bestiario |
| Anotar una corrección de aspecto como `Dnn` en `decisions.md` | Regla en `creatures/rules.md` o cambio en la ficha |
| Escribir una comprobación automática para una regla de gusto | Regla en `rules.md` |
| Arreglar de paso las criaturas aprobadas que incumplen la regla nueva | Listarlas y preguntar |
| Enseñar la lámina recién salida sin abrirla | Repasarla tú contra `rules.md` primero |
| Correr `silhouette` y luego `preview` «para validar» | Solo la orden de la puerta en la que estás |
| Enseñar una criatura cuyo cuerno, púas o colmillos acaban romos | Afilarlos con `tip` en su cápsula y regenerar antes de enseñarla |
| Dar por buena una criatura con solo su lámina aprobada | Enseñarle al usuario una captura de dentro del juego |
| Enseñar una postura de dormir sin mirar antes la fila dormida de lado y desde arriba | Compararla en esas dos vistas con la foto del animal y corregir `[asleep.pose.*]` antes de enseñarla |
| Afinar `sleep_pose` creyendo que es como duerme | Cambiar `[asleep.pose.*]`: `sleep_pose` solo coloca las piezas al empezar a levantarse |
