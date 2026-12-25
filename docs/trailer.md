# Tráiler y clips

Un tráiler de 30 segundos para la página de Roblox (1920 × 1080) y tres clips verticales (1080 × 1920) para TikTok, Shorts y Reels. **Nada de esto se
ha publicado.** Los planos, sus tiempos y sus textos están en [`assets/trailer/shots.json`](../assets/trailer/shots.json): la lámina, la cámara y el
montaje leen de ahí, y un cambio se hace una sola vez.

## Segunda versión: «El peor momento para estornudar»

**Es la base desde el 2026-12-24; falta el visto bueno del usuario.** La primera versión no gustó: el muñeco sin estilo, parece un vídeo de juego con poca edición, y pocas tomas y ángulos. Lo rodado
queda de boceto, y la idea de abajo, «Shhh…», de historia de partida.

**La historia en una frase:** roba una bestia sin hacer ruido y la despierta una burbuja; al final estornuda un Gigante, tiembla el mapa entero, y la bestia
que lleva en brazos ni se entera.

El chiste va en tres veces: pide silencio a la cámara, luego a la bestia y al final al Gigante. Son 20 planos y 22 imágenes distintas en 30,0 s, contra 14 en la
primera versión, y en 14 planos se le ve la cara. Va al mismo ritmo, 132 golpes por minuto.

| # | Segundo | Dura | Cámara | Qué pasa | Cara | Texto | Sonido |
|---|---|---|---|---|---|---|---|
| 1 | 0,0 | 1,8 s | Primerísimo plano del hocico | Negro. Un ronquido. Una burbuja crece hasta llenar el cuadro y en ella se refleja alguien diminuto que se acerca | — | — | Un ronquido grave, solo |
| 2 | 1,8 | 0,9 s | A ras de suelo | Un pie gris baja de puntillas delante de la lente. Detrás, borrosa, la bestia | — | — | Primer paso: la música empieza aquí |
| 3 | 2,7 | 1,4 s | Cara, de frente | Nos mira y se lleva el dedo a la boca | Shhh | `SHHH...` | Todo calla |
| 4 | 4,1 | 1,4 s | Desde arriba, en vertical | Cruza entre seis bestias dormidas como por un campo de minas | — | — | Un paso por golpe |
| 5 | 5,5 | 1,4 s | Por encima del hombro | Las manos se acercan a la Thundernap; ella resopla y las manos se paran | — | — | Cuerda que sube |
| 6 | 6,8 | 1,4 s | Contrapicado | La levanta. Pesa el triple que él y le tiemblan las rodillas | Esfuerzo | `PICK IT UP` | Golpe |
| 7 | 8,2 | 1,4 s | De lado, siguiéndole | Camina de puntillas; la burbuja se hincha y se deshincha con cada paso | Tranquilo | `CARRY IT HOME` | Entra el ritmo |
| 8 | 9,5 | 1,4 s | A ras de suelo | Solo el pie, en el aire sobre un bache. Se tambalea. La cara llega con el corte al plano 9 | No se ve | — | El ritmo se corta |
| 9 | 10,9 | 1,4 s | Desde el ojo de la bestia | Dos párpados negros se entreabren y entre ellos está su cara, enorme | Pánico | — | Corazón |
| 10 | 12,3 | 1,8 s | General, cámara quieta | Nadie se mueve. Él le hace «shhh» bajito y la mece. Los párpados se cierran | Mira de reojo | — | **Silencio total** |
| 11 | 14,1 | 0,9 s | Cara, muy cerca | Suelta el aire y sonríe | Alivio | — | Un suspiro |
| 12 | 15,0 | 0,9 s | Primerísimo plano de la burbuja | Se hincha, tiembla y… ¡pop! | — | — | **Pop** |
| 13 | 15,9 | 1,8 s | Contrapicado, gran angular | Él salta del susto. La bestia se levanta y pasa corriendo por encima de la lente | Pánico | `IT WOKE UP!` | El golpe más fuerte |
| 14 | 17,7 | 2,7 s | El mismo encuadre: cambia el mundo, él no | Los cinco biomas, un golpe cada uno; en Swamp, con otro jugador. En el sexto golpe lo persiguen | Esfuerzo | `5 BIOMES` | La música en lo más alto |
| 15 | 20,5 | 1,4 s | Grúa hacia arriba | El corral lleno, las monedas saltan y los dos lo celebran | Alegría | `FILL YOUR PEN` | Monedas al compás |
| 16 | 21,8 | 1,8 s | Cara delante, fondo borroso | Una más en brazos. Se apoya a descansar en una colina. Detrás, muy grandes, se abren dos ojos | Alivio | — | La música se apaga sola |
| 17 | 23,6 | 0,9 s | Por encima del hombro del Gigante | Se gira despacio y le pide silencio, dedo en la boca | Shhh | `SHHH...` | Nada |
| 18 | 24,5 | 1,4 s | Desde muy abajo | El Gigante coge aire: hojas, flores y nubes se van hacia él | Pánico | — | Aire que entra, cada vez más |
| 19 | 25,9 | 2,3 s | General | **¡ACHÍS!** El estornudo barre el mapa y las letras llegan con el viento | — | El título | El estornudo, y el título en el golpe |
| 20 | 28,2 | 1,8 s | Cara, de frente | Él, cubierto de hojas y sin parpadear. La bestia, en sus brazos, **sigue roncando**. La burbuja crece. ¡Pop! Negro | Mira de reojo | — | Un ronquido. Pop |

**Todo existe en el juego:** ir de puntillas y pedir silencio (A1), la burbuja, los baches, mecerla para calmarla, el susto, la fuga, la carreta, el corral, los
biomas y el Gigante que despierta y estornuda sin que nadie pierda nada (G1).

**Lo que cambia en el protagonista:** deja de ser el dummy gris y reacciona con ocho caras. El usuario elige entre seis que prepara L1 (`assets/page/make/hero.py`, en
la rama `l1-pagina`), y las caras del vídeo son las de allí: siguen las ocho de `assets/trailer/faces/`, que quedan como boceto, más gruesas y sin que el gorro las tape.

**El Gigante** ya tiene sus ojos nuevos en `tanda-1`: naranjas, enormes y de frente. Los planos 16 a 18 cuentan con ellos.

**La lámina** se dibuja con `bash assets/trailer/board/draw.sh`: es `second.png`, y sale de la lista `second` de `shots.json`. El muñeco gris es provisional: el
usuario elige protagonista entre los seis que prepara L1.

### El montaje de poses fijas

El guion a su duración real, con el del pijama, para juzgar el ritmo antes de animar. Hay dos, para elegir: **A**, los 20 planos aprobados, y **B**, los 28
del vilano (`desa-studio/docs/trailers-2026-12-24/variante-vilano/`, fuera del repositorio). Está en `assets/trailer/previs/`:

| Archivo | Qué hace |
|---|---|
| `stage.py [planos]` | Escribe cada plano como una escena, con los mapas, las bestias y el protagonista de L1 |
| `dandelion.py [planos]` | Lo mismo con los 28 del B, sobre las piezas de `stage.py` |
| `full.sh` | En un turno de Blender pinta lo que haya en `jobs.json`, pone rótulos y sonido y saca `v2/previs/previs-a.mp4` y `previs-b.mp4` |
| `lights.py <salida.png>` | La tira con D3, D9, D10 y D12 de día y de noche, para elegir la luz |

Usa una copia de las herramientas de L1 (`git archive 6471831f`, en `v2/previs/l1`), porque esa rama cambia mientras trabaja. El sonido es
provisional: golpes hechos con números, para marcar el ritmo.

### La actuación

En `assets/trailer/act/`. Es una sola actuación por escena, escrita como números y en golpes de música; las cámaras se eligen después.

| Archivo | Qué hace |
|---|---|
| `moves.py` | Los movimientos: puntillas (con las manos libres, con ella encima y en brazos), pedir silencio, levantarla, quedarse congelado, la fuga y los ojos del Gigante |
| `check.py [hoja.png]` | Sin Blender y en un segundo: que el pie no patine, que nada se hunda, que la bestia siga en las manos y que cada uno dure lo que su plano |
| `play.py`, `try.sh` | Lo llevan a Blender, con el pijama de gorro y orejas sueltos, y comprueban que coincide con los números |
| `prep.py` | Saca del juego los ojos del Toro, cubo a cubo y con su regla de color, y a la Thundernap despierta y corriendo |
| `night.py`, `night.sh <carpeta> <ancho> <muestras> [look o planos]` | El robo de noche en once planos. `look` pinta tres fotogramas de cada uno |
| `worlds_prep.py [mundos]` | Saca los cinco mundos, su luz y la bestia que se lleva en cada uno. **Para cambiar una bestia, la tabla `BEASTS`** |
| `worlds.py` (`SCENE=worlds night.sh <carpeta> <ancho> <muestras> <a o b>`) | La carrera por los cinco mundos, de día: un golpe cada uno, el mismo encuadre y el mismo paso. Con `a`, un sexto golpe en que los persiguen |
| `title.py` (`SCENE=title night.sh <carpeta> <ancho> <muestras>`) | El plano del título, el mismo en los dos guiones (D19 y T27). Sin letras: las pone `finish.py` desde `title` de `shots.json` y caen en los golpes de `HITS` |
| `big.sh <1 o 2>` | Todo a 1920 × 1080 en dos filas, por tandas que se retoman. `probe` en vez de los planos pinta dos fotogramas seguidos de cada uno, con su tiempo |
| `batch.sh <carpeta> <ancho> <muestras> <grupos>` | Lo mismo en tandas cortas; lo ya pintado se conserva y se puede seguir donde quedó |
| `finish.py`, `film.sh <night, title, worlds-a o worlds-b> <yes o no> <nombre> <carpetas>` | Halo, color, un sonido provisional y el vídeo. Los rótulos van en su propia capa; con `no` sale sin ellos. Se niega si falta un fotograma |

Los giros van en el orden de Roblox y de L1, que en Blender se llama `ZYX`.

### Dónde puede ir cada vídeo

**Decidido el 2026-12-24: dos vídeos del mismo guion.** La norma está en
[Thumbnails, Creator Hub](https://create.roblox.com/docs/production/publishing/thumbnails), **leída el 2026-12-24**: el vídeo de la página tiene que ser juego
auténtico, con gráficos que representen los del juego. No nombra Blender, ni para permitirlo ni para prohibirlo, pero un vídeo animado fuera del juego se arriesga a
un rechazo, y **los rechazados gastan una de las tres subidas del mes**.

| Vídeo | Hecho en | Sirve para |
|---|---|---|
| El tráiler animado | Blender, con las mallas del juego | TikTok, Shorts, Reels, YouTube y DevForum |
| El de la página | Studio, con los mismos ángulos y el mismo chiste | La página de Roblox |

En la versión de Studio, las caras son un cuidado aparte: el juego no cambia la cara de nadie. Si se usan, tienen que ser caras que un jugador pueda llevar, o el
plano se cuenta con el cuerpo.

### Qué se puede animar en Blender

Leído en las escenas de L1 (`assets/page/make/`) sin abrir Blender.

| Pieza | Hoy | Falta |
|---|---|---|
| Muñeco | 15 articulaciones que se colocan con ángulos; cuatro posturas de cuerpo entero escritas | Pasar de una postura a otra en el tiempo: andar, saltar, temblar |
| Caras | Una imagen sobre la cabeza | Cambiarla según el plano; L1 las da hechas para sus seis protagonistas |
| Bestias | Dormidas, y cuatro movimientos que se piden por segundo: `Awake`, `Idle`, `Walk` y `Run` | La respiración dormida existe en el generador; hay que conectarla. Las de los biomas no están aprobadas |
| Burbuja | Una esfera con su material y su tamaño | Que crezca con el ronquido y reviente |
| Mapas | Los cinco biomas y la base, con su luz | Nada para verlos; viento y hojas son nuevos |
| Gigante | El Toro es una sola pieza dormida | Ojos que se abren y soplido, a partir de lo que hizo G1 |
| Carreta | Montada, con bestias y quien tira | Girar las ruedas |
| Cámara | Posición, objetivo, inclinación y desenfoque | Moverla en el tiempo |
| Texto y montaje | El montaje de ahora ya sirve | Leer imágenes sueltas |

Lo principal que falta es un guion que abra la escena una vez y pinte todos los fotogramas: hoy cada imagen abre Blender de nuevo.

**Tiempo de pintado:** con la calidad de las miniaturas, L1 tardó de 44 a 130 segundos por imagen de 1920 × 1080, contando cargarla. A 24 por segundo son 720
imágenes: unas 8 horas a 40 segundos cada una. El motor rápido de Blender debería bajarlo mucho, pero **no está medido**: es lo primero que hay que probar, con un solo plano.

## La idea elegida: «Shhh…»

Un solo viaje, del silencio al desastre. Empieza con alguien diminuto de puntillas ante la cabeza de un toro del tamaño de una colina y acaba en la
misma cabeza, con el título encima.

| | Idea | A favor | En contra |
|---|---|---|---|
| **A** | **«Shhh…»: un viaje entero** | Se entiende sin sonido en dos segundos y enseña lo que se hace, el riesgo y el premio. Se rueda con lo que hay hoy | La broma tarda 15 segundos |
| B | «Cada vez más grande»: tres bestias, cada una mayor | La más graciosa en miniatura | Cuenta peor qué pasa si despierta. Se queda como clip 2 |
| C | «Cae la noche»: cuenta atrás, silencio y carrera | La más bonita | Necesita la noche y varios jugadores. Entra en el corte definitivo como un plano de A |

La lámina se dibuja con `bash assets/trailer/board/draw.sh` y queda en `D:\desa-studio-trabajo\tanda1\v2\lamina\`.

## Plano a plano

A 132 golpes por minuto, 66 golpes son 30,0 segundos. Todos los cortes caen en un golpe.

| Plano | Golpe | Segundo | Texto | Golpe de ritmo para el sonido |
|---|---|---|---|---|
| A1 | 0 | 0,0 | `SHHH...` | Solo pasos de puntillas y un ronquido grave |
| A2 | 6 | 2,7 | — | Entra la melodía, muy baja. La burbuja se hincha |
| A3 | 11 | 5,0 | `PICK IT UP` | Un golpe al levantarla |
| A4 | 16 | 7,3 | `CARRY IT HOME` | Entra el ritmo |
| A5 | 24 | 10,9 | `WATCH YOUR STEP` | Un golpe seco en cada bache |
| A6 | 29 | 13,2 | — | **Silencio total.** Es el mejor chiste del vídeo: que nadie lo rellene |
| A7 | 33 | 15,0 | `IT WOKE UP!` | El golpe más fuerte; después, la persecución |
| A8 | 39 | 17,7 | `FILL YOUR PEN` | Monedas al compás |
| A9 | 44 | 20,0 | `5 BIOMES` | Un golpe por bioma: 44, 46, 48 y 50 |
| A10 | 52 | 23,6 | `BRING THEM ALL` | La música en lo más alto |
| A11 | 57 | 25,9 | El nombre del juego: `title`, en `shots.json` | Se corta en el 57; un último ronquido en el 64 |

## Los tres clips

| Clip | Dura | Por qué no se pasa de largo |
|---|---|---|
| 1 · «¿Llega a casa?» | 15 s | Una barra que se vacía: hay que quedarse a ver si llega |
| 2 · «¿Cuánto crecen?» | 14 s | Cada bestia es mayor, y lo de atrás no era una montaña |
| 3 · «Andar o correr» | 13 s | El mismo plano dos veces con distinto final. El último encadena con el primero |

En los clips, los textos van entre el 12 % y el 25 % de la altura: la aplicación tapa la parte de abajo y la franja derecha con sus botones.

El clip 1 se rueda en dos tomas, y salta de los baches a la parcela: de una sola vez son 270 studs y no cabe en 15 segundos.

## Orden de rodaje

Todo lo que falta cabe en una ventana de Studio de 20 minutos: cinco grabaciones, ninguna de más de 25 segundos (Studio corta a los 30). Antes de cada
una, `Film:Invoke("wait 30")`, para que no la pille la noche.

| | Pantalla | `Film:Invoke` | Dura, más o menos | Qué mirar antes de seguir |
|---|---|---|---|---|
| 1 | 1920 × 1080 | `A7,A10` | 21 s | La bestia sale corriendo hacia el segundo 0,9; la carreta lleva tres |
| 2 | 1920 × 1080 | `A9a,A9b,A9c,A9d` | 18 s | Que cada bioma esté cargado entero en el primer fotograma |
| 3 | 1080 × 1920 | `clip1a,clip1b` | 22 s | La barra: entre 6 y 22 al acabar los baches, y por encima de 0 al llegar |
| 4 | 1080 × 1920 | `clip2` | 17 s | Cada bestia en el centro con su rótulo; al final, el Toro entero |
| 5 | 1080 × 1920 | `clip3a,clip3b` | 18 s | La primera la levanta; la segunda le salta la alarma a la bestia |

A11 se rueda aparte, cuando el Gigante tenga arreglados los párpados. La calidad de Studio va en 10 (V2-D07).

## Lo que pide Roblox

Leído el 2026-12-24 en su página de miniaturas \[[A]\]:

- El vídeo enseña **el juego de verdad**: valen los movimientos de cámara, los retoques ligeros, el logotipo y los textos que cuentan lo que se
  hace. No valen imágenes hechas aparte, así que **ningún plano sale de Blender**.
- Sin voz, sin letra en la música, sin reclamos (`best game`, ofertas).
- Se sube gratis en el panel → **Configurations → Places** → el lugar → **Videos**, **tres veces al mes, y las rechazadas cuentan**. Lo revisa una persona o
  un sistema suyo antes de salir.
- **Sin confirmar:** duración, tamaño y formato máximos, y si se reproduce solo y sin sonido. Se verá en el formulario al subirlo.

## Música: tres propuestas, ninguna descargada

Las tres son de Kevin MacLeod, con licencia [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/): gratis, también para uso comercial, **citando al autor**
\[[B]\]. Título, duración y ritmo salen de su propio catálogo.

| Pista | Dura | Golpes por minuto | Por qué |
|---|---|---|---|
| **[Hidden Agenda](https://incompetech.com/music/royalty-free/index.html?isrc=USUAN1200102)**, la primera opción | 2:15 | 132 | Música de ir a escondidas, con muchas pausas y golpes: el autor la hizo para poder recortarla. El montaje va a su ritmo |
| [Scheming Weasel (faster version)](https://incompetech.com/music/royalty-free/index.html?isrc=USUAN1100085) | 1:29 | 168 | Más loca: mejor para la persecución que para el principio |
| [Sneaky Snitch](https://incompetech.com/music/royalty-free/index.html?isrc=USUAN1100772) | 2:17 | 87 | La que todo el mundo reconoce como «ir de puntillas». Por eso mismo, muy usada en otros vídeos |

La cita que va en la descripción de cada vídeo, con su título:

```text
"Hidden Agenda" Kevin MacLeod (incompetech.com)
Licensed under Creative Commons: By Attribution 4.0
https://creativecommons.org/licenses/by/4.0/
```

**Para el vídeo de la página de Roblox hay una duda.** Su norma dice que la música puede salir del catálogo de audio de Roblox y no dice nada de la de
fuera \[[A]\]. Lo seguro ahí es una pista de ese catálogo, o solo los efectos del juego. Las tres de arriba son para los clips.

[A]: https://create.roblox.com/docs/production/publishing/thumbnails
[B]: https://incompetech.com/music/royalty-free/faq.html
