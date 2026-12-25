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
