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


## Recorridos repetidos en el mapa unido (2026-12-23, rama `n-recorridos`)

Jugado en Studio sobre `2f63e15`: cinco etapas, un jugador, PC, siempre en la parcela 1, que es de las extremas (la más lejos del
centro). Capturas en [jugado/recorridos/](jugado/recorridos/).

**Cómo se movió el personaje.** Casi todo lo anduvo un guion de prueba, fuera de git, que empuja el mando de movimiento del móvil,
aprieta las acciones del juego y gira la cámara; nunca escribe la posición. Con teclas reales se jugaron el último paso de E01
(teclado y ratón), un viaje de E02 (`E` y `W`), la vuelta de `Canyon` con el carro 5 (`W` y `Q`, con la cámara del guion) y la compra
del arreglo (ratón). «Andar recto» es ir sin esquivar baches.

### E01 y E02

E01, perfil nuevo, sin sembrar nada. Segundos desde que la sesión está lista:

| Paso | Segundo |
|---|---|
| Sale la primera frase | 2,6 |
| Captura la primera `Common` | 20,8 |
| **La entrega** (barra en 52,6; 6 baches y 1 `Calm`) | **42,0** |
| Cobra | 43,2 |
| Termina en la caminadora | 76,6 |
| Captura la segunda (Snorehorn) | 104,2 |
| La entrega (barra en 46,4) | 143,1 |
| Compra la mejora; tutorial 6 de 6 | 174,2, con unos 28 s perdidos por clics del guion fuera del botón |

**E01 pasa** (menos de 120 s), pero rodeando lo que se cruza en la estela. Quien la sigue al pie de la letra no llega: en dos partidas
se quedó contra un sólido desde los 6,9 y los 10,9 s, y ahí seguía a los 51 y los 75,9 s (fallo 1).

E02, `Speed` 0, sin mejoras ni `Calm`:

| Cómo anda | Barra al llegar | Baches |
|---|---|---|
| Sin tropiezos, tres viajes (20,4 a 21,5 s) | 63,3 · 62,3 · 61,3 | 0 |
| Recto, seis viajes | 40,5 · 31,9 · 28,6 · 14,0 · 8,7 · 6,8 | 4 · 5 · 5 · 6 · 7 · 7 |
| Con teclas reales, un viaje | 45,6, con una pausa a la entrada de la parcela | 0 |

**E02 pasa**: las tres llegan dormidas.

### Carros

Sembrado: renacimientos, etapas compradas, `Speed` y todas las mejoras al máximo (5 `Calm`). La etapa y la `Speed` son las que
`docs/balance.md` da al jugador simulado cuando tiene ese carro. «Ida y vuelta» va de la salida de la parcela a la entrega.

| Carro | Sembrado | Etapa y por qué | Carga | Ida y vuelta | Vuelta | Baches | Barras al entregar | Resultado |
|---|---|---|---|---|---|---|---|---|
| 1 | 2 renacimientos, 5.400 | `Canyon`; `Frost` llega tras el 5.º | 2 | 102 s | 63 s | 11 y 2 rocas | 41,8 · 54,0 | 2 entregadas |
| 2 | 4, 10.800 | `Frost`; se compra tras el 5.º, aún con este carro | 3 | 171 s | 120 s | 11 | de 8,4 a 37,1 | 3 entregadas |
| 3 | 6, 27.000 | `Volcano`; se compra tras el 7.º, aún con este carro | 4 | 207 s | 145 s | 12 | de 12,0 a 43,1 | 4 entregadas |
| 4 | 8, 40.500 | `Volcano`, la última | 5 | 207 s | 144 s | 13 | de 4,6 a 12,8 | 5 entregadas |
| 5 | 10, 54.000 | `Canyon` | 6 | 115 s | 59 s | 9 | de 0,7 a 32,4 | 6 entregadas |
| 5 | igual | `Frost` | 6 | 164 s | 94 s | 11 | de 1,1 a 9,3 | 6 entregadas |
| 5 | igual | `Volcano` | 4 | 200 s | 141 s | 11 y 1 embestida | de 6,6 a 40,2 | 4 entregadas |
| 5 | igual | `Volcano` | 5 | — | 139 y 144 s | 15; 11 y 2 embestidas | tres o cuatro en 0 | **dos viajes, dos carros rotos** a la entrada de la parcela |
| 5 | igual | `Volcano`, esquivando | 5 | — | 215 s | 3 y 2 rocas | todas en 0 | roto; unos 40 s los perdió el guion contra un poste (fallo 3) |
| 5 | igual | `Canyon`, vuelta con `W` real | 2 | — | 35 s | 10 | 17,1 · 0 | 1 entregada; la despierta sigue en el carro |

- **Todas las entregas contaron:** el corral subió justo lo entregado.
- **El quinto lleno de `Volcano` se rompe.** No contradice la marca: recalculada con `HaulRules`, las barras estimadas y los tamaños de
  esos dos viajes, la quinta bestia daba `tight` (`Risky`); la cuarta, `reach` (`Easy`). El guion la cogió porque no contaba los
  tamaños. No se capturó la etiqueta de esa quinta en pantalla.
- **Se llega muy justo.** Salvo el carro 1, todo viaje lleno gasta los 5 `Calm`, y el último tramo de `Meadow`, con 4 a 6 baches, quita de 19 a 26 puntos.
- **Enganches:** el carro va entre 8,4 y 10,3 studs detrás, sin volcar (menos de 1° en marcha) ni quedarse atrás en portones, esquinas o corral.
  Los cuatro portones se cruzaron en los dos sentidos. Paradas de cerca de 1 s: el pilar de (-80, -944), dos veces; el hueco entre
  piezas de (80, -1430) y (80, -1398); la caminadora propia al salir; una bestia dormida en (-66, -840). Una larga: fallo 3.
- **Puentes:** no hay ninguno que se pise (la spec los deja fuera).
- **Romper y arreglar, carro 5:** al romperse, `Your cart broke!` y `Go home to fix it`. Pagando, `Fix now (600,000)` cobró 600.000 y lo
  devolvió a 425/425. Gratis, volvió solo unos 20 s después de llegar a casa.
- **Consola:** ningún error del juego; solo un recurso ajeno (`203785492`) de tipo equivocado y avisos de límite de texturas.

### Fallos

1. **Media-alta · La estela del tutorial atraviesa sólidos.** Perfil nuevo en la parcela 1: anda recto por la estela rosa. Choca con el puesto
   del mercado en (-134, -34) y, si insiste, queda en el hueco entre el puesto y la pared, hacia (-110, -60). Causa:
   `src/client/Controllers/TutorialView/Trail.luau` tiende un `Beam` recto del jugador al destino, sin mirar qué hay en medio. Medido con
   una semilla: la ida a la `Common` está tapada desde las parcelas 1, 2, 7 y 8, y libre desde la 3 a la 6; la vuelta, en las cinco
   `Common` probadas desde 1, 2, 6, 7 y 8, y en parte desde 3, 4 y 5 (casi siempre por la caminadora propia).
2. **Baja-media · Un `Calm` pedido nada más soltar `W`, yendo rápido, se cancela.** A 43 studs por segundo el personaje resbala unos 10 studs
   antes de parar, y `Calm.luau` cancela si se aparta más de `CalmMoveTolerance` (1 stud) de donde empezó. No gasta carga, pero las
   barras pierden lo de ese rato. Con teclas reales, de dos `Q` (al soltar y 3 s después) solo se gastó una carga; al guion le pasó tres
   veces con el carro 5 en `Canyon`, esperando 0,15 s.
3. **Baja · Un poste pegado al muro en `Swamp`.** Entre el muro (-4, -711) y el poste (3, -685) quedan 1,5 studs: parece paso y no lo es. El guion
   insistió unos 40 s; con `S` real se sale a la primera.
4. **Baja-media · Desde una parcela extrema, andar recto deja casi despierta a la primera `Common`,** marcada `Easy`: cuatro de seis viajes por
   debajo de 30. `docs/balance.md` espera 42,9 con 4 baches; aquí se pisan de 4 a 7.

### Sin probar

- Parcelas 2 a 8 andando (la estela desde ellas solo se midió con rayos), más de un jugador, móvil y mando.
- Viajes enteros con carro solo con teclas, `Sprint` con carro y carros con mejoras a medias.
- Un solo viaje por carro del 1 al 4: son muestras, no porcentajes.
- Romper y arreglar los carros 1 a 4.
- La puerta `tools/check` no se corrió: solo cambia documentación.
