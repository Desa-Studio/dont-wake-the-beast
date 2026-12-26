# 016 · Las bestias ya no salen de bloques al entrar

Línea A1, ramas `a1-decima` y `a1-cola-mallas`, desde `tanda-1` (`a291d5ff` y `853e248f`). 26-12.

## Qué pasaba

Se pidió precargar la bestia de la meta actual y la de la siguiente. Al medirlo, el fallo era otro: cada especie pedía sus 12 o 13 mallas **una detrás de otra**, y cada una tarda unos 0,4 s en
llegar. La portada se levantaba a los 6 s, los bloques duraban hasta los 8 y el dorado llegaba a los 12.

## Qué se hizo

- **DEC-A1-D01 · Todas las mallas de una especie se piden a la vez.** Vale también para las mutaciones.
- **DEC-A1-D02 · Las especies van de cuatro en cuatro** (`Config/CreatureView.LoadedAtOnce`). Con las 25 de golpe, las piezas del mapa, que son lo que espera la portada, llegaban más tarde.
- **DEC-A1-D03 · En el orden en que se encuentran** (`BeastView/CreatureOrder`): `Meadow` de la común a la más rara, luego `Swamp`, y así. Las bestias a las que guían el tutorial y las metas de los
  primeros viajes son de esos dos biomas: van delante sin que el dibujo sepa nada de metas.
- **DEC-A1-D04 · No se precarga la meta siguiente.** A media partida una mutación nueva llega en 0,4 s desde que se pone la bestia, y mientras se ve pintada, nunca de bloques. Precargarla sería
  tener 12 o 13 mallas más en memoria sin que se note.
- **DEC-A1-D05 · Las mutaciones usan la misma cola** (`BeastView/CreatureQueue`) y pasan delante de las especies que nadie ha dibujado todavía: una mutación se pide cuando ya hay una a la vista.
- **DEC-A1-D06 · Nadie se queda el puesto.** Una especie lo suelta al acabar, a los 10 s si no contesta (`HeldSeconds`) o en cuanto le falla una malla.
- **DEC-A1-D07 · Una malla que falla se vuelve a pedir,** solo ella, tres veces más, tras esperar 3, 6 y 9 s, como las del mapa (`MeshParts.obtain`). El aviso en la consola sale una vez y dice
  «for now».

## Medido

Studio en PC, perfil con la dorada del tutorial pendiente, con otros dos Studio abiertos. Segundos de reloj (`os.clock`) desde el primer guion del cliente, mediana de 6 entradas (5 en la de antes):

| | Mapa listo | Se levanta la portada | Deja los bloques | Con su dorado | Última especie |
|---|---|---|---|---|---|
| Antes | 5,1 | 6,2 | 8,2 | 12,1 | 11,1 |
| De cuatro en cuatro, mutaciones por libre | 4,8 | 6,0 | 2,1 | 4,5 | 6,2 |
| **De cuatro en cuatro, todo en la cola** | **4,8** | **6,0** | **3,7** | **4,7** | **6,2** |

- **La dorada llegó antes de que se levantara la portada en las doce entradas nuevas,** entre 1,1 y 1,7 s antes.
- **Los bloques bailan entre 0,9 y 4,5 s** en los dos modos: depende de si la primera tanda entra antes o después del gran tirón del arranque. No es la cola: la dorada
  es de las cuatro primeras, y una mutación no se pide hasta que su especie ha llegado. Siempre detrás de la portada.
- **Mallas de más: ninguna.** Se piden las mismas, antes. Las criaturas no llevan texturas.
- **Averías provocadas:** con cuatro especies de `Meadow` que no contestan, las otras 21 llegan entre los 11,1 y los 13,1 s; antes no habrían llegado nunca. Si falla la primera petición de esas
  cuatro, están a los 4,3 s y la consola avisa una vez de cada una.

**Corrección:** la primera versión de esta nota daba 3,8 s, 0,5 s y 2,2 s. Eran del reloj del motor (`time()`), que casi se para mientras carga. Con ese mismo reloj se eligió de cuatro en cuatro: el
mapa, a 1,03 antes, 1,10 de cuatro en cuatro, 1,15 de dos en dos y 1,25 con las 25 de golpe. Sirven para comparar entre ellas, no como segundos.

## Sin comprobar

- Un teléfono de verdad y una conexión lenta. En `samsung_galaxy_a06` simulado se probó con las 25 a la vez, no de cuatro en cuatro.
- La primera descarga de todas: en este PC las mallas ya se habían bajado otras veces.
- Una malla que no contesta nunca deja a su especie de bloques toda la sesión: no se vuelve a pedir, y la consola lo dice.
- Si se cae la red, cada fallo suelta su puesto y acaban pidiéndose todas casi a la vez. De cuatro en cuatro van solo cuando contestan.
