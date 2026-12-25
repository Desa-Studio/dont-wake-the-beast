# AZ · Que en la cinta pase algo

Línea de J4, rama `az-cinta`. Sale del problema 2 de [AN](an-segundo-dia.md): 7:50 seguidos en la cinta, cien segundos sin un aviso, sin saber cuánto
faltaba para renacer y sin enterarme de que las burbujas se tocan.

## Diseño

1. **Hacia dónde vas.** `TrainingGoal` se turna: nueve segundos la bestia siguiente y cuatro el renacimiento, con su dibujo, su barra y su
   `7,370 to go`. Es la misma tarjeta, sin crecer: más alta taparía los pies del corredor en el teléfono. Solo se turna si a la bestia le faltan más de 20
   segundos; cerca de llegar, manda la bestia. Cada bestia nueva empieza su turno entero.
2. **Las burbujas se tocan.** `Tap!` encima de la burbuja hasta que el jugador revienta la primera de su vida. Lo guarda el perfil (`metBubble`), como
   `metMom` y `metHazards`: sin versión nueva. El servidor lo dice al subirse (`bubbleTip`).
3. **La burbuja dorada.** Una de cada cinco: cada 35 segundos. Es dorada, más grande y se menea; al reventarla caen papelitos sobre el corredor, suena a
   premio y da el triple. Sale siempre, la toques o no, así que nadie pasa más de 35 segundos sin ver algo distinto.

**El `Speed` no sube.** La dorada sale de las otras: las normales bajan del 15 % al 10,75 % de su tramo y la dorada da el 32 %. Quien las toca todas
sigue ganando un 15 % como mucho, y Sam y las burbujas juntos siguen bajo el 20 % (`tests/balance/Extras`).

## Decisiones

| Id | Decisión | Por qué | Cómo se deshace |
|---|---|---|---|
| AZ-D01 | La tarjeta se turna, no gana una fila | En el teléfono la tarjeta ya llega a los pies del corredor | `Turns` en `Theme.Hud.Training` |
| AZ-D02 | El renacimiento dice lo que falta (`7,370 to go`) y no `1,630 / 9,000` | Es como cuenta la bestia, el `Speed` ya está en su contador, y no añade textos a tres idiomas | `count` en `TrainingGoal` |
| AZ-D03 | `Tap!` se queda hasta la primera reventada, no solo en la primera burbuja | Quien no la vio es justo quien lo necesita | `metBubble` |
| AZ-D04 | La dorada es la quinta y no antes | Con cuatro, bajarse y subirse justo tras ella daría más del 15 % | `Treadmill.Bubbles.GoldenEvery` |
| AZ-D05 | Nada de `x2` corto ni de `Speed` extra | El tope ya está gastado: todo lo que dé la dorada tiene que salir de las otras | — |
| AZ-D06 | Quien compre la bebida justo antes de tocar la dorada cobra el doble de esa | Ya pasaba con las normales (E-D10). Contra los 35 s anteriores es un 21 % una vez por bebida: unos 17 de `Speed` en el nivel 1, por 15.000 monedas | `BubbleRules.gain` |
| AZ-D07 | El cristal dorado es casi opaco | Con la transparencia de las normales, el oro se veía beige | `Golden.FaceFade` en `ThemeBubble` |

## Medido: el mismo tramo de 7:50

Mismo jugador que en AN (1 renacimiento, `Swamp`, 1.630 de `Speed`), iPhone 7 simulado, dos bebidas al empezar. Un guion apuntó cada cosa nueva en
pantalla: cambio de la tarjeta, aviso o burbuja dorada. Las burbujas normales no cuentan.

| | Antes (`39ca04ff`) | Después |
|---|---|---|
| Hueco más largo sin nada nuevo | 177 s | 35 s |
| Huecos de más de 40 s | 4 (66, 63, 86 y 177 s) | 0 |
| Se ve lo que falta para renacer | desde el minuto 4:37 | desde el segundo 25 |
| La burbuja dice que se toca | no | sí, hasta la primera reventada |
| `Speed` al final | 9.132, sin tocar burbujas | 9.183, tocando una dorada (+34) |
| Llega al `Speed` de renacer | 7:43 | 7:41 |

## Comprobado

- Pruebas vistas en rojo antes del arreglo. La mayor parte del código se escribió antes de correrlas: se quitó, se vieron fallar 13 y se repuso.
- En la nube, con `09306d2c`: `Hud` y `App` 546, resto de interfaz y controladores de la A a la M 1.375, controladores de la N a la Z y servicios de la
  A a la R 1.045, el resto con `shared` y seguridad 2.515, `balance` 93. Con el código final, solo lo que cambió después: `Hud/Train*`, `Layouts` y
  `CleanScreen`, 107. Tipos, arquitectura y formato limpios.
- Estados nuevos en `Layouts`: la dorada a cada lado, con `Tap!`, y la tarjeta en el turno del renacimiento.
- Jugado con toques: la primera burbuja se revienta, la siguiente ya dice `+6`, y al bajar y volver a subir `Tap!` no vuelve.
- Revisión con contexto limpio: nada bloqueante. Se arreglaron tres detalles (la bebida al medir si la bestia está lejos, un salto de más al volver a
  subir y `Tap!` si el servidor no llegó a saberlo) y el cuarto es AZ-D06.
- Lámina: `galeria/az-cinta.png`, fuera del repo.

## Sin comprobar

- Que `metBubble` siga ahí en otra visita de verdad: Studio no guarda. Lo cubre la prueba del servidor sobre el perfil.
- El sonido de la dorada (`Reward`) no se ha oído; se sabe que se toca (`Audio.spec`).
- Si el turno de la tarjeta cansa en media hora, y un teléfono de verdad.
- Quien no mira la pantalla sigue sin enterarse de nada: la dorada solo suena si la tocas.
