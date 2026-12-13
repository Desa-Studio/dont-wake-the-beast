# Balance

Números de balance del juego y lo que dan. Los valores viven en `src/shared/Config/`; este
documento explica de dónde salen. Todos son **de partida** (D54): el control del viaje de
R001-T033 los ajusta, y cada ajuste cambia `Config` y esta página en el mismo commit.

## Meadow: las cuatro especies

`src/shared/Config/Beasts.luau`. La spec fija «a más rareza, más monedas, más peso, barra más
rápida y más daño» (lo comprueba `Config/Validate` al arrancar el servidor) y que la `Common` frene
a un jugador nuevo un 10 % como mucho (`Config.Movement.CommonMeadowMaxSlow`, con su prueba en
`MovementRules.spec`). El resto son valores de partida.

| id | Nombre en pantalla | Rareza | `weight` | `sleepDrain` (por s) | `cageDamage` | `coinsPerSecond` |
|---|---|---|---|---|---|---|
| `meadow_common` | Meadow Snoozer | `Common` | 8 | 1,8 | 5 | 1 |
| `meadow_uncommon` | Dandy Dozer | `Uncommon` | 20 | 2,2 | 8 | 3 |
| `meadow_rare` | Snorehorn | `Rare` | 35 | 2,4 | 12 | 8 |
| `meadow_epic` | Thundernap | `Epic` | 70 | 3,0 | 18 | 20 |

## Lo que dan con `FixedSpeed = 0`

El sprint 2 se juega con el `Speed` de un jugador nuevo (D58). Distancia: recta desde el centro de
la banda de cada especie (`x = 0`) hasta la zona de entrega de una parcela del centro de la fila.
Con `WorldLayout`, la zona de entrega está en `z = 25` y `Meadow` empieza en `z = −60`, así que los
centros de banda (0,30, 0,50, 0,70 y 0,885 de la longitud) quedan a 205, 285, 365 y 439 studs.

Calculado con `MovementRules.estimateSleep` e `indicator` (R001-T025) sobre los valores de arriba:
la barra baja a ritmo `sleepDrain` y, por debajo de `RestlessAt` (30), la bestia inquieta frena a
quien la lleva un 15 % (sin bajar del tope del 35 %) el resto del camino. La columna de baches
cuenta los cuatro que todo camino recto cruza como mínimo (8 cada uno andando), con el mismo frenazo
desde que la barra cruza 30. Es el peor caso: los cuatro baches al principio del camino, de modo
que la barra cruza 30 lo antes posible y el tramo inquieto es el más largo. En `Meadow` los baches
están al final, en el pasillo junto a la plaza, y se llega igual o con algo más.

| Especie | Velocidad | Tiempo | `Sleep` al llegar, sin baches | Con 4 baches andando (−32) | Indicador |
|---|---|---|---|---|---|
| Meadow Snoozer | 14,7 studs/s (frena un 8 %) | 13,9 s | 74,9 | 42,9 | `reach` |
| Dandy Dozer | 12,8 | 22,3 s | 51,0 | 17,1 | `reach` |
| Snorehorn | 10,4; 8,8 inquieta | 36,1 s | 13,3 | se pierde sin `Calm` | `tight` |
| Thundernap | 5,6 (tope del 35 %) | 78,4 s | por debajo de 0 | se pierde | `heavy` |

- **El frenazo de la bestia inquieta cuenta.** Desde R001-T025, `estimateSleep` calcula por tramos
  pasado `RestlessAt`. Por eso la `Rare` llega con 13,3 y no con 16, tarda 36,1 s y no 35,1, y la
  `Uncommon` con baches llega con 17,1 y no con 19. Los indicadores no cambian.
- **El indicador cambia de una parcela a otra.** Las bestias se reparten ±176 studs a lo ancho y
  las zonas de entrega van de x = −161 a x = +161. Desde la parcela más lejana (161 studs a un
  lado), la `Common` llega con 68,1 (`reach`), la `Uncommon` con 43,7 (`reach`) y la `Rare` con 4,0
  (`tight`). El indicador calcula con la parcela de cada jugador (clave `plot`).
- **El indicador no cuenta los baches** (la spec lo define por `Speed` y peso). Andando, la
  `Uncommon` llega inquieta y la `Rare` pide un `Calm`: esa es la decisión «cuándo gastar `Calm`»
  del objetivo 2, y el control del viaje dice si pesa demasiado.
- **E02** («camina sin tropiezos… llega dormida») se cumple aun cruzando los baches andando: 42,9.
- **E03 con la `Common`:** con `Sprint` el camino dura unos 10 s y quita unos 18; los cuatro baches
  mínimos quitan el doble, 64. Llega inquieta, con unos 16 o 17 según dónde caigan los baches (el
  último tramo, ya inquieta, va más lento). Con tres baches llegaría por encima de 30, todavía
  dormida; por eso la regla de los baches garantiza cuatro, no tres.

## Meadow: el pasillo de baches

`src/shared/Config/Biomes.luau` y `SpawnRules.potholes`. Ocho filas de baches de 10 × 4 studs,
con 6 de hueco, entre 8 y 72 studs desde la plaza. Las filas van por pares y la segunda se desplaza
medio periodo (8 studs), así que cada par tapa todo el ancho. Las filas van de muro a muro (D60):
los baches de los extremos quedan recortados por los lados de la franja, y cada fila tiene 23 o 24
según la semilla. Así todo camino recto hacia la plaza cruza al menos cuatro baches, también
pegado a un muro.
