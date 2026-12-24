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

## S2 a S7 · Las cinco etapas en el juego (2026-12-23)

Jugado en Studio, en PC y con un jugador. Las capturas están en [jugado/](jugado/), cada una junto a su concepto y
desde la misma cámara.

| Escenario | Resultado | Cómo se comprobó |
|---|---|---|
| M01, del corral a Meadow sin chocar | pasa | a pie, andando de verdad desde la base; `Statics` de los tests |
| M02, nada dentro de una pieza sólida | pasa | pruebas con 20 semillas y revisión de las cajas sólidas contra los baches |
| M03, el quinto carro cargado hasta Canyon | pasa | jugado: ida vacío y vuelta de Canyon con tres bestias, 58 s, sin engancharse y siempre a 11 studs o menos del jugador. Las bestias despertaron y rompieron la jaula antes de llegar (sin mejoras, sin `Calm` y pisando baches y barro). El cuarto, vacío, hizo las cinco etapas de ida y vuelta en 121 s |
| M04, nadie sale del mapa por los escalones | pasa en pruebas | `WorldService` |
| M05, toda bestia se ve desde el camino | pasa en pruebas | 20 semillas |
| M06, portones cerrados y abiertos | pasa | jugado: cerrado al entrar, abierto tras comprar |
| M07, balance en sus ventanas | pasa | `tests/balance`, 45 de 45, con cinco etapas |
| M08, el teléfono de referencia | sin medir | no hay teléfono elegido; las cifras de PC están en `docs/rendimiento.md` |
| M09, el usuario aprueba cada zona | cumplido | «Sí, las seis», 2026-12-23, en la sesión que cerró la spec 001. Vio las láminas `01-base`, `05-meadow`, `07-swamp`, `09-canyon`, `13-frost` y `16-volcano` de `jugado/`, sabiendo que Swamp se ve algo más oscura que su concepto |

Recorridos a pie, ida y vuelta: Meadow, Swamp y Canyon en 164 s, con un roce contra una roca que es obstáculo; Frost
y Volcano en 109 s, con dos.

### Puerta

`lune run tools/check` sobre `3bf9d16`, el 2026-12-23 a la 01:31:

```text
Tests  2455 passed (2455)
check: 6 steps passed in 342 s
```

## La unión con la interfaz (2026-12-23, rama `r003-union`)

| Qué se jugó | Resultado |
|---|---|
| Quinto carro vacío, de la base a la entrada de Volcano | llega sin engancharse; siempre a 11 studs o menos; un roce con una roca de Canyon |
| Vuelta de Volcano con una `volcano_common`, 25.000 de `Speed` y sin mejoras | 107 s, dos roces; la bestia despertó y rompió la jaula |
| Captura en Meadow con la marca `Easy` y entrega en casa | entregada; confeti, el tutorial avanza y `Index` avisa |
| Comprar Swamp con 50.000 monedas | cobra 40.000, celebra y ofrece Canyon con lo que falta |
| `Beast effects` en `Low`, junto al portón de Swamp | sin sombras; de 170.225 a 153.351 triángulos |
| HUD en un iPhone 7 simulado | nada tapado; el portón enseña su precio |

Con el cierre de la interfaz y las criaturas nuevas de Meadow (`200c1da`), jugado de nuevo el mismo día:

| Qué se jugó | Resultado |
|---|---|
| Entrega andando desde Meadow (perfil nuevo, sin mejoras) | entregada dentro de la zona, a los 5 studs de entrar |
| Cruzar la placa corriendo, a 48 studs por segundo | cobra |
| Tercer viaje con carro (cuatro renacimientos): una `meadow_common` dorada | entregada; el carro no se engancha entre Meadow y el corral |
| Thundernap y Dandy Dozer en el carro | caben las dos; se entretuvo el viaje, despertaron y rompieron la jaula |
| Corral con criaturas de Meadow | con 10, bien; con 20 algunas se tocan; con 30 se atraviesan |

Las bestias del corral con 10, 20 y 30 son figuras puestas a mano en Studio, no entregas.

Con la tienda nueva y la tabla de líderes (`db51a0c`), jugado el mismo día:

| Qué se jugó | Resultado |
|---|---|
| Dos compras simuladas de `Speed`, sin Robux | x2 y x4, una detrás de otra; la fila pasa al siguiente escalón |
| Entrenar con x4 | sube `Speed`, y `leaderstats` lo sigue |
| HUD junto al portón de Swamp, en PC | el precio, el tutorial, las monedas y `Speed` no se pisan |
| HUD y tienda en un iPhone 7 simulado | nada tapado; los ocho escalones se leen |

Con la compensación de la tienda (`347ba86`, D142): `Calm Refill` con el `Calm` lleno se rechaza y lo dice, `Chest of Coins` simulado
paga los 8.000 que anuncia, y los contadores se recolocan al pasar de PC a un iPad simulado y volver. Lo que paga un producto
repetido solo lo cubren las pruebas: desde la tienda no se puede pedir.

La lista de jugadores de Roblox no sale en las capturas de Studio: solo se ha comprobado su hueco y los números que lee. Las
pestañas `Friends` y `Global` necesitan el juego publicado.

Capturas en [jugado/union/](jugado/union/).

