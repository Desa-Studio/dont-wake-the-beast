# 010 · P La cama de los sueños: reglas, guardado, ventana y aviso al volver

Rama `j3-casa`, con la cama de P1 unida ([p-cama.md](p-cama.md)). Fichas H25 y H30.

## Qué se quería

Que un niño deje a su bestia preferida en su camita, se vaya, y mañana entre corriendo a ver cuánto ha crecido.

## Cómo se juega

1. En `My Pen`, cada bestia que puede crecer tiene `Grow!` junto a `Follow me`. Una pulsación y duerme: la ficha pasa a `Bigger in 10m`.
2. La cama, tras la valla del fondo, la enseña roncando con lo que falta, a todos.
3. Al cumplirse la hora, dentro o fuera del juego, es un tamaño más grande. Al volver, lo primero que se lee es `Your Snorehorn woke up BIG!`, y después las monedas.

## Decisiones

D156 a D158, en [decisions.md](decisions.md). Y estas, menores:

| Id | Regla | Motivo |
|---|---|---|
| P-D07 | Se llama `Dream Bed` | `Big Nap` se confundía con la noche `LONG NAP!` |
| P-D08 | La hora de despertar vive dentro de la bestia, en hora Unix; con el jugador dentro cuenta el reloj del servidor | Vender otra cambia los puestos del corral: un índice apuntaría a la que no es |
| P-D09 | Al cargar, nadie espera más de lo que dura su siesta, diga lo que diga lo guardado | Un reloj que retrocede dejaría a la bestia dormida para siempre |
| P-D10 | La ausencia se paga a lo que el corral daba al irse | La cama solo cambia eso si despierta en las dos primeras horas; son pocas monedas y no hay cuenta que explicar |
| P-D11 | Acostar es una pulsación; despertar antes de tiempo, dos | Lo primero se deshace sin perder nada. Lo segundo tira las horas dormidas |
| P-D12 | `Grow!` se queda en gris con la cama ocupada, pero se puede pulsar y dice por qué | Un botón apagado sin explicación parece roto |

