# 010 · S La promesa antes de jugar

Rama `l1-pagina`. Sale de la ficha H29 (Grow a Garden): decir antes de jugar qué te llevas.

## Frase bajo el «Shh…»

Mientras carga el juego sale una frase útil, elegida al azar entre seis cada vez que entras: `Walk, don't run!`, `Carts carry more beasts!`,
`Your beasts earn while you're away!`, `Night falls every 5 minutes!`, `BIG beasts make more coins!` y `Friends can calm your beast!`.

| Id | Regla | Motivo | Deshacerla |
|---|---|---|---|
| S-D01 | Las frases y sus traducciones viven en `src/first/Tips`, no en `Config/Copy` ni en `game.csv` | Se leen antes de que llegue la tabla de traducciones: con ella, el texto cambiaría de idioma a la vista | — |
| S-D02 | El idioma es el de la cuenta (`Player.LocaleId`) y se pregunta cuando la letra ya está lista. Lo que no es español ni portugués, en inglés | Es el que usa Roblox para traducir el resto del juego | `tip` en `src/first/Main.client` |
| S-D03 | Una sola frase por entrada, sin rotar | La portada dura unos segundos: cambiarla a medias no deja leer ninguna | — |
| S-D04 | «Shh…» sube un poco (del 86 % al 82 % del alto) | Hace sitio a la frase sin achicar nada | `TextAt` y `TipAt` en `src/first/CoverLook` |

«Every 5 minutes» no puede leerse de `Config/Night` desde ahí: una prueba falla si dejan de decir lo mismo.

**Comprobado**
- Prueba primero, en rojo: `tests/first/Tips.spec` y las nuevas de `FirstCover.spec`. Después, todas en verde en la nube con las de `LoadingCover`; tipos limpios; `tools/arch`
  sin errores y sus 102 pruebas en verde.
- Una prueba mide las 18 frases en 640 × 360: caben con 40 px libres a cada lado, no tocan el «Shh…» y la letra mide 19 px. La más larga ocupa unos 390 px de los 640 (medida con la misma letra fuera de Studio).
- Jugado dos veces en Studio con la cuenta en español: salieron «¡Un carrito lleva más bestias!» y «¡Cada 5 minutos cae la noche!», sin cambiar de idioma por el camino.
- Teléfono simulado (Galaxy A06, 800 × 360): visto en inglés y en español, montando la portada a mano para que no se fuera.

- Revisión con contexto limpio: nada grave; arreglados sus cuatro apuntes (dos frases incompletas, un giro en portugués y dos pruebas que faltaban).

**No comprobado:** entrar de verdad con una cuenta en inglés o en portugués; y con el PC cargado la letra tardó 4 s en llegar, así que la frase se leyó unos 2 o 3 s.

## Miniatura `THEY EARN WHILE YOU SLEEP!`

La sexta de la página, `assets/page/thumb-6.jpg`: de noche, el del pijama duerme despatarrado sobre un montón de monedas y sus cuatro bestias siguen soltando más.

| Id | Regla | Motivo | Deshacerla |
|---|---|---|---|
| S-D05 | Se añade como sexta; las otras cinco no cambian | Las cinco ya estaban aprobadas, y Roblox puede probar cuál funciona mejor | No subirla |
| S-D06 | El texto va en dos líneas algo más bajas que las otras (12,5 % del alto) | Son cinco palabras: en una línea no se leerían en pequeño | `asleep` en `assets/page/make/thumbs.py` |
| S-D07 | Solo salen bestias de Meadow que ya están en el juego, y la moneda lleva la estrella de la del juego | Promete lo que se ve en la primera partida | — |

**La promesa tiene un tope:** el corral gana hasta 2 h sin jugar (`OfflineCapSeconds`). La imagen no lo dice; la descripción de la página sí avisa de que es «for a while after you leave».

**Comprobado:** pintada a 1920 × 1080 y 96 muestras, 0,7 MB (el tope es 3 MB). En pequeño, a 256 y a 160 px de ancho junto a las otras cinco, se lee el texto. Las cinco de antes salen idénticas byte a byte.

**No comprobado:** cómo la recorta Roblox en su página: no se ha subido.

**Revisión con contexto limpio:** nada grave. Se quitó la burbuja, que parecía pegada a la manga. Queda fuera de esta línea `docs/lanzamiento.md:138`, que aún dice «cinco miniaturas».
