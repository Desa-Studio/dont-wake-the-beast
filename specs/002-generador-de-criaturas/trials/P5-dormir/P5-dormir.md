# Ensayo P5 · Dormir como un animal de verdad

Prueba de usar y tirar de la [spec 002](../../spec.md), hecha el 2026-12-19. Enseña la Snorehorn
dormida en tres posturas copiadas de animales reales, para que el usuario elija antes de construir
nada. Sigue la regla «Dormir como un animal de verdad» de `creatures/rules.md`.

- Lámina: [sleep_postures.png](sleep_postures.png). Una fila por postura y cuatro vistas: las tres
  pedidas y una cuarta desde atrás y del otro lado, para que ningún defecto quede fuera de cámara.
- Respiración: [breath_1.gif](breath_1.gif), [breath_2.gif](breath_2.gif),
  [breath_3.gif](breath_3.gif).

## Lo que se construyó

Tres guiones en esta carpeta. No tocan `creatures/gen/`, la ficha ni `src/`.

```
cd creatures
py ../specs/002-generador-de-criaturas/trials/P5-dormir/build.py final        # lámina y GIF
py ../specs/002-generador-de-criaturas/trials/P5-dormir/build.py look lado    # seis vistas en out/p5/
```

Se corrió con `py` (Python 3.14.6; la 3.13 no está instalada) y Blender 5.2.

1. **Más articulaciones, en código** ([rig.py](rig.py)). Carga `fichas/meadow_rare.toml` y arma una
   copia en la que los mismos volúmenes cuelgan de 24 huesos en vez de 9: pecho, lomo, panza y
   cadera; cuello y cabeza; cada mano en brazo, antebrazo y pezuña (hombro, codo, muñeca); cada pata
   trasera en muslo, caña y pezuña (cadera, rodilla, corvejón); ancas, cola, barba y mechón del
   pecho. Los pivotes son los extremos de las cápsulas de la ficha. Con todos los ángulos a cero
   sale la criatura de pie de la lámina v08: se comprobó.
2. **Una postura es una malla.** Con los ángulos de [postures.py](postures.py) se esculpe la criatura
   entera con `gen.sculpt._shape` y `gen.smooth.shell`, y `gen/bpy_reduce.py` la alisa y la baja a
   3.000 triángulos de caras planas. Salen 3.000, 2.998 y 3.000, cada una de una sola pieza.
3. **Peso en el suelo.** El suelo entra en el campo como un volumen que corta: lo que queda bajo
   y = 0 desaparece. El cuerpo baja hasta hundirse unos 0,1 studs y apoya en zonas planas.
4. **Ojos cerrados.** Se quita el volumen `eye`: queda la cuenca oscura. El cuerno sigue brillando.
5. **Pintura.** `gen/bpy_preview.py` sin cambios: cámara ortográfica, misma luz, celdas de 768 px.
6. **Respiración.** La malla entera cambia de tamaño alrededor del centro de su apoyo: un 2,5 % más
   alta y un 1,5 % más ancha, 1,6 s al inspirar y 2,4 s al espirar, a 10 cuadros por segundo. No se
   mueve nada más.

## Ángulos

Grados. `rx` negativo baja el hocico y positivo lleva una pata hacia delante; `ry` positivo gira
el hocico a la izquierda de la criatura; `rz` positivo la vuelca sobre su costado izquierdo. `ty`
y `tx` son studs. Donde pone «luego», los giros se hacen en ese orden. Las tres posturas tienen
las patas hacia la derecha de la criatura.

| Hueso | 1 · Sobre el vientre | 2 · De lado | 3 · Recogida |
|---|---|---|---|
| Pecho (raíz) | ty −1,08 · rz 4 | ty −1,18 · rz 90 | ty −1,08 · rz 4 · ry −6 |
| Lomo | ry 6 · rz 10 | rx 4 | ry 10 · rz 10 |
| Panza | alto × 0,94 · ty −0,12 | tx −0,12 (cuelga hacia el suelo) | alto × 0,94 · ty −0,12 |
| Cadera | rx 6 · ry 6 · rz 22 | rx 6 | rx 6 · ry 10 · rz 22 |
| Cuello | rx −35 · ry −8 | ry 22 | ry −62, luego rx −22, luego rz −5 |
| Cabeza | rx 50 | ry −6 · rz 12 | rx 22, luego ry −55 |
| Brazo izq. / der. | rx −30 / −26 | rx 10 / ry 60, luego rz −46, luego rx −5 | rx −30 / −26 |
| Antebrazo izq. / der. | rx 100 / 96 | rx 25 / 50 | rx 100 / 96 |
| Pezuña delantera izq. / der. | rx −110 / −110 | rx −25 / −30 | rx −110 / −110 |
| Muslo izq. | rx 70 · rz 50 | rx 5 | rx 70 · rz 50 |
| Muslo der. | rx 20 · rz −18 | ry −60, luego rz −46, luego rx 15 | rx 20 · rz −18 |
| Caña izq. / der. | rx −20 / −31 | rx −15 / −50 | rx −20 / −31 |
| Pezuña trasera izq. / der. | 0 / rx 82 | rx 10 / 25 | 0 / rx 82 |
| Cola, barba, mechón | 0 | rz −50, −60, −50 (caen hacia el suelo) | 0 |

## Juicio de cada postura

### 1 · Sobre el vientre

**Se lee como un jabalí echado.** El pecho y el vientre apoyan planos, el lomo hace una curva
suave, la cadera está rodada sobre el anca izquierda y la mandíbula descansa entera en el suelo.
Se reconoce desde las cuatro vistas y conserva la silueta de la bestia: joroba, púas y cuerno.

Lo que sigue mal:

- **Las patas traseras son bultos oscuros.** Se ven dos pezuñas y un corvejón al pie del anca, no
  una pata doblada con su muslo y su rodilla: el muslo se funde con el anca. La pezuña de la pata de
  abajo asoma junto a la de arriba y el conjunto puede leerse como tres bultos.
- **Las manos casi no se ven.** Asoman las rodillas bajo el pecho. Las pezuñas, dobladas hacia
  atrás, quedan bajo el suelo y se cortan.
- **La barba y el mechón del pecho se cortan** al ras del suelo en vez de aplastarse.
- **El cuerno queda a unos 50° hacia arriba**, porque la cabeza se nivela para apoyar la mandíbula.
  No estorba, pero es lo más «levantado» de una bestia dormida.

### 2 · De lado

**Se lee como un animal tumbado sobre el costado, en sueño profundo.** El costado apoya plano, la
cabeza descansa sobre la mejilla, el cuerno queda tendido en el suelo y las patas de arriba cuelgan
dobladas.

Lo que sigue mal:

- **Es la que más puede parecer un animal muerto**, sobre todo quieta: el cuerpo es el de pie
  volcado, sin aplastarse, y las patas de abajo salen rectas.
- **Las pezuñas de arriba no llegan a apoyarse.** Quedan a ras o hasta 0,2 studs por encima de las
  patas de abajo, y en la vista de lado se ven colgando delante del vientre: el cuerpo es ancho y
  las patas cortas.
- **La barba y el mechón son conos rígidos** que salen de lado; se inclinaron hacia el suelo pero
  no cuelgan.
- **Las púas del lado de abajo se cortan** contra el suelo y las vecinas salen a ras de él.
- **El colmillo de arriba apunta al aire** y el vientre oscuro queda a la vista.
- **Ocupa más sitio:** 4,5 × 6,1 studs en planta, frente a 3,1 × 5,5 de la postura 1.

### 3 · Recogida, con el hocico al costado

**Funciona mejor de lo esperado y se lee como un animal acurrucado**, con el lomo en curva y la
cabeza vuelta sobre el hombro. Desde el lado de las patas se ve la cara dormida: ojo cerrado,
colmillos y hocico. No hizo falta sustituirla.

Lo que sigue mal:

- **El hocico no llega al costado.** El cuello es demasiado corto: la cabeza queda contra el hombro
  y el brazo, con medio cráneo fundido en el hombro. Es «cabeza vuelta», no «hocico en el flanco».
- **El hocico cuelga sobre el antebrazo** con hasta 0,2 studs de hueco, que tapa la barba.
- **El cuerno queda de pie como una vela** junto a la joroba y tapa parte de la cara en la vista de
  tres cuartos.
- **Una oreja asoma como una púa suelta** por delante del pecho.
- **Desde el lado izquierdo y desde atrás no se ve la cabeza:** solo esa oreja y la punta del cuerno.
- Las patas tienen los mismos defectos que en la postura 1.

## La respiración

El cambio de tamaño se ve como una respiración lenta y no como un bote: el suelo no se mueve y el
lomo sube unos 0,08 studs. El defecto es que respira todo a la vez. La cabeza y el cuerno también
crecen, y en la postura 2 la punta del cuerno se desliza unos 0,05 studs por el suelo. Para que
respiren solo las costillas haría falta partir la malla en dos piezas o deformarla.

## Cuál elegiría

**La 1, sobre el vientre.** Es la que se lee como «dormida» desde cualquier lado, mantiene la
silueta y el cuerno a la vista, ocupa menos sitio y es la más cercana a la postura de pie para
levantarse. La 3 es la más tierna y serviría de variante, pero su cabeza solo se entiende desde un
lado. La 2 es la más arriesgada.

## Lo que necesitaría el generador

- **Un esqueleto de esculpir**, con más articulaciones que piezas tiene el juego y con el orden de
  los giros, y una postura de dormir por ficha escrita con él. Los límites de 9 huesos y 75° no
  cambian: valen para las piezas rígidas de la criatura despierta.
- **El suelo como corte** en `sculpt` y `smooth`, y no quitar las islas sueltas de esa malla.
- **Una malla de dormir de cerca**, de una pieza, además de las piezas despiertas: hoy la malla
  entera dormida solo existe de lejos, a 600 triángulos. Es otro asset por criatura.
- **En el juego:** dormida se dibuja esa malla y respira cambiando de tamaño. Queda sin resolver el
  paso de dormida a despierta, porque las piezas rígidas no pueden ponerse en esta postura: haría
  falta un cambio rápido de una a otras o un fundido. Tampoco se probó dónde nace la burbuja del
  ronquido en cada postura.

## Lo que no se probó

Nada se vio en Roblox: no se exportó ni se subió nada. Las imágenes son de Blender, con la luz de
las láminas. La postura solo se hizo para la Snorehorn.
