# 016 · Las bestias ya no salen de bloques al entrar

Línea A1, rama `a1-decima`, desde `tanda-1` (`a291d5ff`). 26-12.

## Qué pasaba

Se pidió precargar la bestia de la meta actual y la de la siguiente. Al medirlo, el fallo era otro: cada especie pedía sus 12 o 13 mallas **una detrás de otra**, y cada una tarda unos 0,4 s en
llegar. Eran unos 4 s hasta dejar los bloques y otros 3 hasta su dorado, y la portada se levanta a los 2.

## Qué se hizo

- **DEC-A1-D01 · Todas las mallas de una especie se piden a la vez.** Vale también para las mutaciones.
- **DEC-A1-D02 · Las especies van de cuatro en cuatro** (`Config/CreatureView.LoadedAtOnce`). Con las 25 de golpe, las piezas del mapa, que son lo que espera la portada, llegaban 0,2 s más tarde.
- **DEC-A1-D03 · En el orden en que se encuentran** (`BeastView/CreatureOrder`): `Meadow` de la común a la más rara, luego `Swamp`, y así. Las bestias a las que guían el tutorial y las metas de los
  primeros viajes son de esos dos biomas: van delante sin que el dibujo sepa nada de metas.
- **DEC-A1-D04 · No se precarga la meta siguiente.** A media partida una mutación nueva llega en 0,4 s desde que se pone la bestia, y mientras se ve pintada, nunca de bloques. Precargarla sería
  tener 12 o 13 mallas más en memoria sin que se note.

## Medido

Studio en PC, perfil con la dorada del tutorial pendiente, seis entradas de cada modo mezcladas en el mismo Studio. Segundos desde que arranca el cliente, de media:

| | Mapa listo | Se levanta la portada | Deja los bloques | Con su dorado |
|---|---|---|---|---|
| Antes | 1,03 | 2,21 | 3,82 | 6,7 (en 3 de 6; las otras, después de los 7) |
| Las 25 a la vez | 1,25 | 2,42 | 0,65 | 1,08 |
| De dos en dos | 1,15 | 2,33 | 0,76 | 1,15 |
| **De cuatro en cuatro** | **1,10** | **2,26** | **0,47** | **0,97** |

- **La diferencia de 0,05 s en la portada no se distingue del ruido:** entre dos entradas iguales hay hasta 0,4.
- **Mallas de más: ninguna.** Se piden las mismas, antes. Las criaturas no llevan texturas.
- **Tirones:** los de siempre detrás de la portada, de 220 a 650 ms el peor, antes y ahora.

## Sin comprobar

- Un teléfono de verdad y una conexión lenta. En `samsung_galaxy_a06` simulado se probó con las 25 a la vez, no de cuatro en cuatro.
- La primera descarga de todas: en este PC las mallas ya se habían bajado otras veces.
- Si una malla no contestara nunca, ni bien ni mal, ocuparía uno de los cuatro sitios. Que falle sí está probado: las demás siguen.
