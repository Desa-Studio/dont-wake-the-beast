# 007 · V2 Tráiler y clips

Sexto punto de la lista que aprobó el usuario el 2026-12-24. El guion y las normas de Roblox están en `docs/trailer.md`; los planos, en
`assets/trailer/shots.json`.

## Qué verá quien aún no juega

En la página del juego, 30 segundos que empiezan en silencio, con alguien diminuto de puntillas junto a un toro enorme dormido, y acaban en
desastre. En TikTok, Shorts y Reels, tres clips verticales que cuentan una sola cosa cada uno.

## Criterios

**T1 · Guion**
1. Tres ideas distintas dibujadas plano a plano, una elegida con su porqué, y una para cada clip.
2. Quien ve los dos primeros segundos sin sonido sabe que hay que no despertar a algo grande.

**T2 · Cámara**
1. El mismo guion de cámara, corrido dos veces, da el mismo encuadre en el mismo segundo.
2. Funciona con una versión nueva del juego sin cambiar el juego: ningún archivo de `src/` sabe del tráiler.
3. Está medido el tamaño, los fotogramas por segundo y la calidad de lo que graba Studio.

**T3 y T4 · Montaje y primer corte**
1. 1920 × 1080, 30 s, cada corte en su golpe con un fotograma de margen.
2. Todo lo que se ve pasa en el juego. Ningún nombre ni avatar de una persona real, ni nada de otros juegos.
3. Como mucho cuatro palabras a la vez, legibles a 400 píxeles de ancho, sin tapar la barra de sueño cuando el plano va de ella.

**T5 · Clips**
1. 1080 × 1920, de 12 a 20 s, con subtítulos y portada. Nada importante donde la aplicación pone sus botones.

## Decisiones

- **V2-D01 · Idea A, «Shhh…».** Es la única que cuenta en 30 s qué se hace, qué puede salir mal y qué se gana, y se rueda con lo que hay hoy.
  Deshacerla: otra lista en `shots.json`; las tomas se aprovechan.
- **V2-D02 · Todo se rueda en el juego; nada de Blender.** Roblox prohíbe en el vídeo imágenes que no sean del juego. Las miniaturas de L1 no tienen
  esa norma. Deshacerla: no se puede en la página; en los clips, sí.
- **V2-D03 · Los cortes van a 132 golpes por minuto,** el ritmo de la primera pista propuesta. Deshacerla: el número `bpm` de `shots.json`.
- **V2-D06 · El protagonista es el dummy R15 de Studio,** gris y con su cara de siempre. Lo prefiere el usuario para la página (2026-12-24) y así todo
  parece del mismo juego. Un segundo jugador, si sale, es otro dummy con camiseta de color. Deshacerla: `actor()`, en `film/Director.server.luau`, y rodar de nuevo.
- **V2-D08 · El protagonista es el del pijama de estrellas,** uno solo en vídeos, iconos y miniaturas. Lo eligió el usuario el 2026-12-24 y anula V2-D06.
- **V2-D09 · Antes de animar, un montaje de poses fijas** de los 20 planos (`assets/trailer/previs/`). En D14 salen los cinco biomas y en D8 solo el
  pie; la historia no cambia. Deshacerla: `HOLDS`, en `animatic.py`, reparte los golpes de cada plano.
- **V2-D10 · Dos montajes para que elija el usuario.** El A es la historia aprobada, de 20 planos. El B, «el vilano», tiene 28: cambia el porqué de las
  cosas, porque un vilano hace cosquillas al protagonista, revienta la burbuja y acaba en la nariz del Gigante (lista `dandelion` de `shots.json`).
  Los 20 planos afinados de `docs/trailers-2026-12-24/guion.md` son un tercer guion, sin aprobar y sin montar.
- **V2-D11 · El juego se llama «Carry a Sleeping Beast»** (D143). En el tráiler va en dos líneas: `CARRY A`, pequeña, y `SLEEPING BEAST`, grande.
  `title`, en `shots.json`, guarda las dos y sigue siendo el único sitio donde está.
- **V2-D12 · La actuación se escribe con números y se comprueba sin Blender** (`assets/trailer/act/`). Así se corrige en un segundo y vale para A y para B.
  Deshacerla: animar a mano sobre `personajes/pajamas.blend`.
- **V2-D13 · En el montaje B, cada mundo lleva su bestia:** Mossy Mumbler, Rumblerest, Snowdrift Snorer y Magma Mumbler, copiadas de sus ramas. El usuario
  aún no las ha aprobado; si cambia alguna, se vuelve a copiar en `v2/bestias/`.
- **V2-D07 · Se graba con la calidad de Studio en 10.** Con la 14 y la gráfica limitada, A1 salía a 12 fotogramas por segundo; con la 10, todas las tomas
  salen a 30 y sin huecos de más de 61 ms. Al terminar se deja en 8, como estaba, con el simulador ya parado: si no,
  el valor no se guarda.
- **V2-D05 · Primer corte sin Remotion.** Lo que trae Windows corta y pone rótulos a 1080p y 60 fotogramas (`assets/trailer/cut/`). No hace cámara lenta ni
  efectos sobre la imagen. Deshacerla: el montaje con Remotion está en el commit `b8dbc293`, sin probar.
- **V2-D04 · El nombre del juego está en un solo sitio** (`title`), porque el usuario puede cambiarlo. Deshacerla: nada que deshacer.
