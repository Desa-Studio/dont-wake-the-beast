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
