# 007 · Tanda 1

El usuario la pidió el 2026-12-24: «No necesito avanzar de poco en poco, necesito realmente aprovechar el x2 de usage de claude y el reset que hay, por lo
tanto es importante el multitasking en paralelo, avanzar rápido con el juego».

## Qué se quería

Avanzar a la vez, antes de publicar, en lo que le faltaba a `Carry a Sleeping Beast`: bestias con modelo propio, más cosas que pasen en el juego, la
página pública y el tráiler.

## Qué entra

- **Bestias (B1 a B5):** las 21 que se dibujaban con bloques, incluidas las míticas.
- **Juego:** la noche y los eventos (J1), el viaje y la carreta (J2), casa y progreso (J3), mutaciones (J4), los despertares (A1), el Gigante (G1),
  el clima (W1), la mascota (M1), el corral (P1), e insignias, códigos e invitaciones (I1). Sale de los hallazgos de
  `desa-studio/docs/referencias-juegos-2026-12-24/hallazgos.md` y de ocho frentes que el usuario añadió.
- **Alrededor:** la skill de efectos (V1), el tráiler (V2), la página (L1), el repaso y el rendimiento (Q1) y el equipo rojo (X1).

## Qué no entra

- Los hallazgos H09, H19, H20, H23 y H24, para después de lanzar.
- Subir bestias a Roblox sin que el usuario apruebe su aspecto.
- Publicar el juego o la página.
- Los sonidos, que los hace otra persona.
- `push` y `main`: esperan a que el usuario los pida.

## Criterios de aceptación

El detalle de cada línea está en su archivo. Los de la tanda:

| Id | Criterio |
|---|---|
| C01 | Las 21 bestias nuevas tienen lámina y pasan las comprobaciones del generador; ninguna se sube sin el sí del usuario |
| C02 | Cada línea de juego cumple los criterios de su archivo, con pruebas automáticas y jugada en Studio |
| C03 | El primer renacimiento sigue entre 720 y 1.080 s y el segundo entre 2.100 y 2.700 s, y lo que paga cada línea no adelanta ninguno más de un 5 % |
| C04 | El servidor decide, y cada acción nueva tiene su prueba de ataque en `tests/security` |
| C05 | Se ve en PC y en un iPhone 7 simulado; con `Beast effects` en `Low` o menos movimiento quedan la luz y el texto |
| C06 | El coste de lo nuevo está medido con todo unido y cabe en el presupuesto, o se dice qué recortar |
| C07 | La página, los iconos y el tráiler llevan el nombre `Carry a Sleeping Beast` y el mismo protagonista |
| C08 | Hay una skill propia de VFX con sus fuentes, probada |
| C09 | La unión pasa tres revisiones con contexto limpio y la puerta completa en verde sobre el commit final |
| C10 | La tanda llega a `main` solo cuando el usuario lo pide |

## Líneas

| Línea | Qué | Archivo |
|---|---|---|
| A1 | Despertares con carácter | [a1-despertares.md](a1-despertares.md) |
| G1 | El Gigante despierta | [g1-gigante.md](g1-gigante.md) |
| I1 | Insignias, códigos e invitaciones | [i1-recompensas.md](i1-recompensas.md) |
| J1 | La noche y los eventos con hora | [j1-noche.md](j1-noche.md) |
| J2 | El viaje de vuelta y la carreta | [j2.md](j2.md) |
| J3 | Casa y progreso | [j3.md](j3.md) |
| J4 | Espectáculo de mutaciones | [j4-espectaculo.md](j4-espectaculo.md) |
| M1 | La mascota que te sigue | [m1-mascota.md](m1-mascota.md) |
| P1 | El corral que crece | [p1-corral.md](p1-corral.md) |
| V2 | Tráiler y clips | [v2-trailer.md](v2-trailer.md) |
| W1 | El clima de cada bioma | [w1-clima.md](w1-clima.md) |
| X1 | Equipo rojo | [x1-rojo.md](x1-rojo.md) |

B1 a B5, V1, L1 y Q1 no tienen archivo propio aquí: su ficha está en [plan.md](plan.md), las bestias en el
[bestiario](../002-generador-de-criaturas/bestiario.md), la página en [docs/pagina.md](../../docs/pagina.md), los efectos en
[docs/vfx](../../docs/vfx/) y las medidas en [docs/rendimiento.md](../../docs/rendimiento.md).
