# E · Burbujas en la caminadora

Encargo del 2026-12-25, punto 6 de los candidatos del ciclo 1 (hallazgos H20 y H04). Lo decide J4 con la autonomía que el usuario dio al orquestador.

## Qué hace

- Mientras entrenas sale una burbuja cada 7 segundos junto al corredor, una vez a la derecha y otra a la izquierda, con lo que da (`+5`). Sube
  meciéndose durante 5 segundos y se va sola.
- Tocarla la revienta: suena el «pop» de capturar, saltan chispas y sube el `+5`. Vale el dedo, el ratón, la `R` o el `R1` del mando.
- No tocarla no quita nada, no avisa y no cuenta fallos.
- Sigue el nivel de la caminadora, la escalera de la tienda, el VIP y la `Energy Drink`: siempre es una parte de lo que ya entrenas.

## Los números, para X1

En `src/shared/Config/Treadmill.luau`, `Bubbles`:

| Campo | Valor | Qué es |
|---|---|---|
| `Every` | 7 | segundos de entreno de una a otra, y hasta la primera |
| `Seconds` | 5 | cuánto se ve cada una; solo es de pantalla |
| `Share` | 0,15 | parte de lo entrenado en `Every` segundos que da cada una |

`BubbleRules.gain(training, now)` da el `Speed` de una: `rate × Every × Share`, sin decimales, por 2 con la bebida. Para un jugador que revienta una
parte `p` de las burbujas, el `Speed` por segundo pasa de `rate` a `rate + p × gain / Every`.

| Nivel | `Speed` por segundo | Cada burbuja | Más rápido con todas |
|---|---|---|---|
| 0 | 5 | 5 | 14,3 % |
| 1 | 8 | 8 | 14,3 % |
| 2 | 12 | 12 | 14,3 % |
| 3 | 18 | 18 | 14,3 % |
| 10 | 300 | 315 | 15 % |

## Quién decide

- El servidor. El cliente solo dice «he reventado la burbuja número `n`» (`PopBubble`).
- Las burbujas son una función del tiempo desde que te subes (`Rules/BubbleRules`): servidor y cliente las cuentan igual y no hay un mensaje por
  cada una. El servidor manda una sola vez desde cuándo se cuentan (`bubblesFrom`).
- Se paga si `n` es la que toca ahora y no se había pagado. Pedir mil veces por segundo cobra una cada 7 segundos.
- Bajar y volver a subir empieza la cuenta: nunca adelanta la siguiente.

## Decisiones

| Id | Decisión | Por qué | Cómo se deshace |
|---|---|---|---|
| E-D01 | Cada 7 s y 15 %, no cada 5 s y 20 % como decía H20 | El encargo pone el tope en 15 %. Con 7 s la primera caminadora da un `+5` redondo; con 5 s daría `+3` | `Config/Treadmill.Bubbles` |
| E-D02 | `ValidateProgress` no deja arrancar con más del 15 %, ni con burbujas que se pisen o que den menos de 1 | El tope es del encargo: subirlo tiene que ser a propósito | `MAX_BUBBLES` |
| E-D03 | El servidor acepta la burbuja hasta que sale la siguiente, 2 s después de que deje de verse | Un teléfono con mala conexión toca a tiempo y el aviso llega tarde. No da nada de más: sigue siendo una por tramo | `BubbleRules.numberAt` |
| E-D04 | La pantalla la revienta al tocar, sin esperar respuesta, y un «no» del servidor no dice nada | Medio segundo de espera mata el gusto. El `Speed` de verdad llega siempre del servidor | `ProgressControls.popBubble` |
| E-D05 | La tecla es la de salvar una bestia (`R`, `R1`) | Son las únicas libres en la caminadora: `E` y `X` paran, `Q` y `Y` pueden ayudar a un amigo que pase. Si sale una `Second Chance`, la burbuja se quita y la tecla es suya | `ACTION` en `TrainBubble` |
| E-D06 | No sale en el tutorial ni con una ventana abierta | La línea D está quitando estorbos del primer viaje | `isTime` en `TrainBubble` |
| E-D07 | Sin palabras: el dibujo de `Speed`, el número y la tecla | Se entiende igual en tres idiomas y no toca la tabla de traducción | — |
| E-D08 | Suena `Capture`, que en la tienda se llama «Cute Pop» | Los sonidos los hace otra persona; este ya está y es justo eso | Una línea en `Audio/Cues` |
| E-D10 | El doble de la bebida se mira al tocar, no a lo largo del tramo | Es lo que la burbuja enseña. Quien compre la bebida justo antes de tocar gana una vez el doble en esa burbuja (5 de `Speed` en el nivel 0, por 2.000 monedas) | `BubbleRules.gain` |
| E-D09 | Con menos movimiento la burbuja no sube ni se mece; con `Effects: Low` no hay chispas | Regla del ciclo | — |

