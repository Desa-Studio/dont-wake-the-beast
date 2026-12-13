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

## Corral y monedas

`src/shared/Config/Economy.luau`, `Mutations.luau` y `Upgrades.luau` (D63, D65, D67). La regla de
cada número vive en `EconomyRules` y `UpgradeRules`.

### Producción y venta

Una bestia produce el `coinsPerSecond` de su especie por el factor `Coins` de su mutación; el
corral suma sus bestias y multiplica por `1 + 0,10 × nivel de Feeder`. Vender paga 60 s
(`SellSeconds`) de lo que produce la bestia sola, sin `Feeder` ni pases, en monedas enteras.

| Especie | Monedas/s | Venta sin mutación | `Golden` (×2) | `Crystal` (×4) | `Shadow` (×8) |
|---|---|---|---|---|---|
| Meadow Snoozer | 1 | 60 | 120 | 240 | 480 |
| Dandy Dozer | 3 | 180 | 360 | 720 | 1.440 |
| Snorehorn | 8 | 480 | 960 | 1.920 | 3.840 |
| Thundernap | 20 | 1.200 | 2.400 | 4.800 | 9.600 |

El corral empieza con 10 plazas (`PenStart`) y llega a 30 (`PenMax`). Fuera del juego produce como
mucho 7.200 s (`OfflineCapSeconds`). En la placa se cobra la parte entera, como mucho cada 0,5 s
(`CollectEverySeconds`).

### Mutaciones

| Mutación | Probabilidad | Monedas |
|---|---|---|
| `Golden` | 5 % | ×2 |
| `Crystal` | 1 % | ×4 |
| `Shadow` | 0,2 % | ×8 |

Se tira una vez por bestia que aparece, con `SpawnRules.rollMutation`, de la más rara a la más
común (D67).

### Mejoras

| Mejora | Efecto por nivel | Precios, nivel 1 a máximo |
|---|---|---|
| `Pen` | +5 plazas | 400, 1.200, 3.600, 10.000 |
| `Feeder` | +10 % de monedas | 100, 300, 900, 2.700, 8.000 |
| `CalmKit` | +1 carga de `Calm` | 150, 600, 2.400 |
| `SoftGrip` | la barra baja un 5 % más despacio | 120, 360, 1.080, 3.240, 9.720 |
| `Cage` | +25 de vida de la jaula, pide carro | 800, 2.400, 7.200, 21.600, 64.800 |
| `Suspension` | −10 % por tropiezo, pide carro | 600, 1.800, 5.400, 16.200, 48.600 |

### Simulación del jugador nuevo (R001-T043)

`tests/balance/BalanceSim.luau` juega con las reglas y los `Config` reales, así que un cambio de
números cambia el resultado y `tests/balance/FirstUpgrade.spec.luau` lo comprueba. El jugador
simulado sale del punto de aparición de su parcela, con `FixedSpeed` (0), y repite:

1. Elige la especie de más monedas por segundo cuyo indicador desde el centro de su banda
   (`x = 0`) hasta su zona de entrega es `reach`: Dandy Dozer (Snorehorn es `tight`).
2. Anda hasta allí a 16 studs/s, la captura en 2 s (`CaptureHoldSeconds`) y la mutación sale de un
   único `Random` sembrado para toda la partida.
3. Vuelve a 12,8 studs/s (`walkSpeed × loadFactor`), sin baches, `Sprint` ni `Calm`, y entrega.
   La barra llega en 50,9, dormida.
4. Anda los 16 studs de la zona a la placa (`PlotWidth × 0,4`), cobra y compra la mejora más barata
   que puede pagar, sin las que piden carro, mientras pueda.

Con la semilla 1, la parcela 4 y 600 s, cada viaje dura 43,2 s y la segunda bestia sale `Golden`:

| Segundo | Qué pasa | Saldo tras el evento |
|---|---|---|
| 40,96 | Primera Dandy Dozer entregada | 0 |
| 84,12 | Segunda, `Golden`, entregada | 3 |
| **85,12** | **Cobra 135 y compra `Feeder` 1** | **38** |
| 128,27 | `SoftGrip` 1 y `CalmKit` 1 | 199 |
| 171,43 | `Feeder` 2 y `SoftGrip` 2 | 111 |
| 214,59 | `Pen` 1 | 492 |
| 257,74 | `CalmKit` 2 | 828 |
| 300,90 | `Feeder` 3 | 1.019 |
| 344,05 | `SoftGrip` 3 y `Pen` 2 | 89 |
| 430,37 | `CalmKit` 3 | 895 |
| 473,52 | `Feeder` 4 | 50 |
| 559,83 | `SoftGrip` 4 | 1.350 |

- **La primera mejora llega a los 85,1 s**, por debajo de la meta de 180 s y donde el plan la
  esperaba (hacia los 85 s). Sin la `Golden` llegaría igual: con 3 monedas por segundo ya hay 132
  al cobrar. Desde las parcelas de los extremos (1 y 8) llega a los 96,5 y 97,5 s. Con las semillas 1,
  2 y 3 la primera compra llega a la misma hora en cada parcela: la mutación cambia cuánto se
  cobra, no cuándo se entrega, y la hora de las compras siguientes sí puede moverse.
- **El corral no se llena en los 600 s:** termina con 13 bestias y 20 plazas. En una partida
  más larga, `Pen` 3 llega a los 603 s y `Pen` 4 a los 948 s, cuando ya no queda mejora sin carro
  por comprar; el corral se llena (30) a los 1.292 s. Por eso la simulación termina al llenarse el
  corral: no modela la venta (D66).
- **El ritmo de después es rápido:** una compra cada viaje o dos, y todas las mejoras sin carro
  compradas a los 948 s. El sprint 4 mide con estos precios el ritmo hacia el primer renacimiento.
