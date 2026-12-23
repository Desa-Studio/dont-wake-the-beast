# Evidencia de aceptación · 003-mapa-voxel

Una entrada por hito. Cada afirmación lleva lo que salió de verdad o dice que falta.

## S1 · La prueba y la forma

Redactado el 2026-12-22 en la rama `r003-mapa-voxel`. El usuario vio las capturas, preguntó por qué el
juego no se parecía aún a las imágenes de diseño y, con la explicación de que solo estaba hecha la forma,
dio paso a la base («Sí, empieza», 2026-12-22).

### Prueba P1

Las cinco preguntas salieron que sí: [P1-tacos.md](trials/P1-tacos/P1-tacos.md).

### Jugado

En Studio, con un lugar local construido de la rama y un solo jugador movido por órdenes desde el servidor
(el juego usa su autoridad, D40).

| Aceptación | Qué se jugó | Resultado |
|---|---|---|
| M01 | Salir de las parcelas 1, 4 y 8 y entrar en Meadow en línea recta por la boca | Entran, en 10,1, 6,2 y 10,0 s. Las otras cinco parcelas, sin jugar |
| M04, a pie | 12 empujones contra muros: hombros, sus esquinas, la boca, los lados de la etapa y la fila | Ninguno sale. El personaje queda a 0,5 studs del borde |
| M04, con carro | Rodear las dos esquinas de la boca con el quinto carro cargado | Pasa. El carro queda siempre a 10,3 studs o menos del jugador |
| M03 | De la plaza a Canyon y vuelta a la parcela 1 con el quinto carro y una `canyon_common` | Vuelve en 41 s sin engancharse |

- M03 se probó con una bestia en el carro, no con las seis, y sin las piezas grandes, que aún no existen:
  se repite al cerrar cada etapa.
- La bestia llegó despierta, con 5.000 de `Speed`, y se quedó en el carro: es la regla de la jaula. En un
  viaje anterior, una bestia más pesada rompió la jaula. Entregar una dormida no se jugó en este hito.
- Desde las parcelas de los extremos, el camino recto a una bestia pegada al mismo lado de Meadow corta el
  hombro de la plaza: hay que rodear la esquina, unos 5 studs más.

Capturas del juego: [desde arriba](jugado/s1/01-desde-arriba.jpg),
[la plaza y su hombro](jugado/s1/02-plaza-y-hombro.jpg),
[Meadow hacia la base](jugado/s1/03-meadow-hacia-la-base.jpg), [Canyon](jugado/s1/04-canyon.jpg) y
[al aparecer](jugado/s1/05-al-aparecer.jpg). El decorado es el de antes, recolocado.

### Balance (M07)

`tests/balance` pasa en sus ventanas. Los cruces por viaje quedan entre un 2 % y un 15 % de los de antes:
tabla en `docs/balance.md`, medida por `tests/balance/Crossings.spec.luau`.

### Puerta

`lune run tools/check`:

```text
arch: 659 files, 0 errors, 37 warnings
Tests  2312 passed (2312)
check: 6 steps passed in 119 s
```

### Sin medir

El teléfono (M08), a falta de elegir uno, y varios jugadores a la vez.
