# AQ · De dónde salen 3 MB

Línea de W1, rama `w1-memoria`, desde `tanda-1`. Medido el 25-12.

**Los 3 MB no son del juego.** Los 6,7 y 9,9 MB se leyeron con `gcinfo()` desde `execute_luau`, que lee la memoria del asistente de Studio. Desde allí
no se ve el `_G` del cliente, y cargar `Config/Creatures` con esa herramienta la sube 2,97 MB. Leída así en esta medida da 9,69 MB con `5b8cdbe7`
y 9,67 con la quinta. No se sabe qué cargó esa memoria en la medida original.

## Lo que ocupa el juego

El mismo robot en todas las copias: ocho corrales de 30, un jugador, rondas de 30 s (bioma, capturar, andar, entregar, abrir un panel; cada tanto una noche,
una estrella o una maravilla). «Vivo» es `GetScriptMemoryAsync`; el resto es `gcinfo` leído por el propio cliente en cada fotograma, durante 30 s. En MB.

| Versión | Minuto | Vivo | Mínimo / media / máximo | Posturas guardadas |
|---|---|---|---|---|
| `5b8cdbe7` | 2 | 22,97 | 23,4 / 31,3 / 41,7 | 5,2 MB |
| `5b8cdbe7` | 10 | 24,48 | 24,9 / 33,4 / 43,8 | 6,0 MB |
| `5b8cdbe7` | 20 | 25,58 | 26,9 / 34,9 / 44,4 | 6,0 MB |
| `f018c8ab` (quinta) | 2 | 23,37 | 24,8 / 32,4 / 43,2 | 5,4 MB |
| `855afde5` (`tanda-1` con el arreglo) | 2 | 21,90 | 22,3 / 30,1 / 40,1 | 3,8 MB |
| `855afde5` | 10 | 24,00 | 26,6 / 33,7 / 43,6 | 4,6 MB |
| `855afde5` | 20 | 24,56 | 26,9 / 33,9 / 45,0 | 4,6 MB |

Lo vivo se leyó entre 15 y 45 s antes de cumplirse el minuto, salvo en el 20. La quinta a los 10 y 20 minutos no se midió: se apagó el PC.

- **No hay fuga:** en las dos versiones que llegaron al 20, lo que queda tras cada limpieza deja de crecer hacia el minuto 11.
- **Lo más grande son las posturas de las bestias** (`CreaturePose`), que se guardan para no calcularlas en cada fotograma. Tienen tope: 8.625 con las 25 especies.

## El arreglo (`855afde5`)

- AQ-D01: un hueso que no se mueve por su cuenta usa la misma posición que su padre, en vez de guardar una copia. Eran 34.957 de 84.561. Cada postura baja
  de 1.101 a unos 827 bytes, un 25 %: 1,5 MB menos con las que salen en 20 minutos. Deshacerla: revertir ese commit.
- **Las bestias se mueven igual:** 8.700 posturas de las 25 especies, comparadas número a número con la fórmula de antes: ninguna diferencia. En el juego, unas
  veinte especies andando en el corral, enteras. Capturas solo en PC.
- Prueba en rojo y luego en verde; `BeastView`, 260 en verde; tipos y arquitectura, limpios. Un revisor con contexto limpio: ningún hallazgo.

## La memoria de usar y tirar

El cliente crea de 3 a 5 MB por segundo, que el recolector limpia: por eso sube y baja unos 20 MB. Por etiqueta, sobre la quinta: `BeastView`, unos 2 MB por
segundo; `PenView`, 0,5; las demás, menos de 0,15 casi siempre. `TutorialView` y `PeddlerView` suben a ratos hasta 0,5.

- AQ-D02: se queda como está. Contando el código, lo de `BeastView` es mover hasta 40 bestias pieza a pieza: cada pieza pide posiciones nuevas en cada fotograma, y se
  lee el sitio de cada dibujo. No se midió cuánto pone cada parte. Bajarlo pide mover menos piezas o menos veces, y eso se ve.
- Entre los minutos 3,5 y 6 de la partida con el arreglo subió hasta 8,7 MB por segundo y volvió solo. No se sabe por qué; no se apuntaron los fotogramas.

## Lo que hay que saber de estas cifras

- `tests/perf/full-server` mandaba los ajustes sin `pajamas`, y `tanda-1` los rechazaba: la partida con el arreglo fue con los efectos en `Auto`, no fijos en `High`.
  Corregido. Por eso el ahorro se dice por postura, que no depende de eso, y el ritmo de usar y tirar no se compara entre versiones.
- Es Studio en este PC. No se ha medido en un teléfono ni se ha corrido la puerta completa.

**Para repetirlo:** `D:\desa-studio-trabajo\tanda1\w1\mem\`: `copia.py <ref> <nombre>` y `basura.py <ref> <nombre>`, que apunta lo que crea cada etiqueta.
