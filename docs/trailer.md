# Tráiler y clips

Un tráiler de 30 segundos para la página de Roblox (1920 × 1080) y tres clips verticales (1080 × 1920) para TikTok, Shorts y Reels. **Nada de esto se
ha publicado.** Los planos, sus tiempos y sus textos están en [`assets/trailer/shots.json`](../assets/trailer/shots.json): la lámina, la cámara y el
montaje leen de ahí, y un cambio se hace una sola vez.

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
