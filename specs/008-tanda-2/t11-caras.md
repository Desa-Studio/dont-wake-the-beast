# T11 · Las caras de una bestia, de dormida a furiosa

Rama `a1-despertares`. **El usuario dijo que sí a las caras; unidas en `tanda-1` (`5b12445f`).**

## Qué se quería

Al despertar una bestia se abría un ojo y temblaba el cuerpo; la cara casi no contaba nada, y el usuario juzga por la cara. La técnica es de `beastforge` (hilo «181 mascotas», de Oddblock):
la cara cambia con párpado, ceja y pupila. Cuatro caras, con piezas puestas encima, sin tocar las mallas aprobadas ni subir nada, para las 25 y sin colocarlas a mano.

## Qué se hizo

| Cara | Cuándo | Ojo |
|---|---|---|
| Dormida | duerme, en el mundo, en brazos, en la carreta o en el corral | cerrado, con la línea de las pestañas |
| Un ojo abierto | te ha oído, o le queda poco para despertar en brazos o en la carreta | el de arriba, a medio abrir; el otro sigue cerrado |
| Despierta | de pie, en el corral o de mascota | los dos enteros, pupila ancha, ceja alta |
| Furiosa | se escapa, o se despierta en la carreta | párpado y ceja caen hacia el hocico, pupila de rendija |

- Cinco piezas por ojo: globo, pupila, dos párpados y ceja. Dormida, el globo es el párpado cerrado y los dos párpados, las pestañas.
- `creatures/gen/faces.py` (`py -m gen faces all`) saca de cada ficha el centro de cada ojo y de la malla aprobada, el sitio exacto sobre la piel, hacia dónde mira, la piel de alrededor y dónde
  queda ese ojo en la postura dormida. Lo escribe en `Config/Faces.luau`.
- `Config/Expressions.luau` tiene el aspecto de las cuatro; `Rules/ExpressionRules.luau`, la forma de cada pieza; `BeastView/Expressions.luau` las dibuja soldadas a la cabeza o al cuerpo dormido.

## Decisiones

- **T11-D01 · El ojo se dibuja más grande que el de la malla:** 1,4 veces su ancho o un décimo de la cabeza, sin pasar de 2,2 veces. Con su tamaño no se lee a la distancia de juego.
- **T11-D02 · Solo tienen cara las 12 criaturas más cercanas a menos de 60 studs,** seis en `Low`. Las demás llevan los ojos de su malla.
- **T11-D03 · En `Low` el ojo no brilla,** pero conserva su color, el párpado y la ceja.
- **T11-D04 · Sobre piel oscura la ceja va más clara, y sobre piel clara, más oscura.**
- **T11-D05 · Un ojo que duerme contra el suelo o contra el cuerpo no se dibuja.** `canyon_common` (Dustdozer) duerme hecha una bola y no enseña ninguno.
- **T11-D06 · Sustituye al ojo suelto de `Tantrums.Eyes` en las criaturas con cara.** Las de bloques siguen como estaban.
- **T11-D07 · El ojo abierto brilla al 60 %.** Con el brillo entero, el halo se comía la pupila y la ceja (visto en Studio).
- **T11-D08 · Se crea una cara por fotograma.** Crear doce a la vez costaba de 7 a 10 ms, un tirón. Hasta que le toca, la criatura lleva los ojos de su malla.
- **T11-D10 · El generador apoya cada ojo en la piel y saca la ceja lo que haga falta.** Un ojo no flota más de media altura ni se deja comer el borde, y la ceja queda por fuera de la piel.
  Lo pidió la revisión de Q1: dos cejas dormidas hundidas, el tercer ojo de `swamp_common` flotando y el borde del de `meadow_uncommon`.
- **T11-D09 · Cada mutación lleva sus colores de párpado, ceja y ojo,** sacados de su malla pintada. El sitio de los ojos es el de la bestia base.

## Coste

En Studio, con otros dos Studio abiertos, criaturas de pie; milisegundos por fotograma del dibujo de las caras:

| Situación | Con caras | Sin caras |
|---|---|---|
| 12 quietas | 0,04–0,05 | 0,01–0,02 |
| Una cambiando de cara (dura 0,15 s) | 0,39–0,44 | — |
| 12 cambiando sin parar, el peor caso | 2,7 | — |
| Peor fotograma cuando 12 reciben cara a la vez | 0,8–1,4 (antes de T11-D08, 7–10) | — |

## Comprobado

- En Studio, tres bestias (`meadow_common`, `frost_epic`, `frost_legendary`) por cuatro caras, de cerca y a 16–33 studs, y en `Low` a 16–22 studs.
- **En una partida en Studio**, cogiendo y corriendo con las teclas. En brazos: dormida, un ojo unos 2,5 s después de inquietarse, y furiosa al escaparse. En la carreta, dos a la vez: lo mismo, calmarla cierra el ojo,
  despierta se pone furiosa dentro y sigue furiosa cuando la jaula se rompe. La mascota y las dormidas del mapa no cambian de cara.
- Q1 miró las 25 en el juego antes y después de T11-D10, y cinco mutadas más con sus colores.
- Las 25, además, en una vista previa local hecha con sus mallas aprobadas.
- Láminas: `D:\desa-studio-trabajo\tanda1\galeria\caras-bestias.png` y `caras-bestias-distancia.png`.

## Qué falta

- **En `Low`, a más de unos 30 studs, no hay cara:** la criatura ya se dibuja con su malla de lejos, como hoy.
- Ver las 60 mutaciones: se han mirado unas pocas con los colores nuevos.
- **Leve, sin prisa: a `meadow_rare` (Snorehorn) la punta del colmillo le toca la pupila,** despierto desde el principio y dormido desde T11-D10. El colmillo nace pegado al ojo: apartarlos es mover el ojo hacia atrás,
  y eso cambia un aspecto ya aprobado. Comparación: `D:\desa-studio-trabajo\tanda1\q1\caras\jabali.png`.
- Medir en un teléfono.
- Recapturar una bestia furiosa: comprobado con una prueba, no en la partida.
- Los ojos no respiran con el cuerpo dormido; en las capturas no se nota.
