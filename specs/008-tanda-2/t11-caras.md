# T11 · Las caras de una bestia, de dormida a furiosa

Rama `a1-despertares`. **Es una propuesta de aspecto: no se une hasta que el usuario la vea.**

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

## Qué falta

