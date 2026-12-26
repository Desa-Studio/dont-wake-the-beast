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

## Lo que dan con `Speed` 0

Un jugador nuevo tiene `Speed` 0 (D58); desde R001-T052 la velocidad sale del `Speed` del perfil.
Distancia: recta desde el centro de la banda de cada especie (`x = 0`) hasta la zona de entrega de
una parcela del centro de la fila.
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
- **El indicador cambia de una parcela a otra.** Las bestias se reparten ±76 studs a lo ancho y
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
los baches de los extremos quedan recortados por los lados de la franja, y cada fila tiene 13 o 14
según la semilla. Así todo camino recto hacia la plaza cruza al menos cuatro baches, también
pegado a un muro.

## Barro, rocas y bestias salvajes

`src/shared/Config/Biomes.luau` (D10 de la spec 003). Las etapas miden 200 studs de ancho, no 368, así que
llevan menos obstáculos para que un viaje recto por el centro (x de −60 a 60) cruce más o menos los mismos.
`tests/balance/Crossings.spec.luau` lo mide con 400 semillas y admite un 20 % de diferencia.

| Obstáculo | Antes, en 368 | Ahora, en 200 | Cruces antes | Cruces ahora |
|---|---|---|---|---|
| Barro de Swamp | 16 | 7 | 1,37 | 1,40 |
| Barro de Canyon | 8 | 3 | 0,68 | 0,62 |
| Rocas de Canyon | 24 | 10 | 0,61 | 0,60 |
| Bestias salvajes de Canyon | 4, con recorrido de 80 en 10 s | 2, con recorrido de 70 en 8,75 s | 1,18 | 1,01 |

Canyon llevaba 4 charcos hasta que sus piezas fijas empujaron el barro hacia el centro: con 4 se cruzaban 0,83, un 22 %
más que antes (D50 de la spec 003).

| Etapa | Filas de baches, en partes de su largo | Barro | Rocas | Bestias salvajes |
|---|---|---|---|---|
| Meadow | 8, de 0,02 a 0,18 | — | — | — |
| Swamp | 4, de 0,45 a 0,55 | 7 | — | — |
| Canyon | 4, de 0,095 a 0,128 | 3 | 10 | 2 |
| Frost | 4, de 0,78 a 0,88 | — | 5 | 2 |
| Volcano | 4, de 0,45 a 0,55 | 4 (ceniza) | 10 | 3 |

Ninguna bestia duerme ni patrulla a menos de 24 studs de un muro (`EdgeMargin`): ahí van las piezas
grandes del mapa.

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
mucho 7.200 s (`OfflineCapSeconds`), y nunca más de la mitad del siguiente renacimiento (`OfflineShare`) o de
180 s de corral (`OfflineFloorSeconds`), lo que sea más. Los pases
multiplican también ese tope, y tras el décimo renacimiento solo cuentan las 2 h: [AW](../specs/012-cuarto-ciclo/aw-ausencia.md).
En la placa se cobra la parte entera, como mucho cada 0,5 s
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
| `Cage` | +25 de vida de la jaula, pide carro | 2.000, 6.000, 18.000, 54.000, 162.000 |
| `Suspension` | −10 % por tropiezo, pide carro | 1.500, 4.500, 13.500, 40.500, 121.500 |

`Cage` y `Suspension` valen 2,5 veces lo que ponía D65 (D82, R001-T107).

### Simulación del jugador nuevo (R001-T043)

`tests/balance/BalanceSim.luau` juega con las reglas y los `Config` reales, así que un cambio de
números cambia el resultado y `tests/balance/FirstUpgrade.spec.luau` lo comprueba. El jugador
simulado sale del punto de aparición de su parcela, con el `Speed` de un jugador nuevo (0), sin
entrenar, y repite:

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
  compradas a los 948 s. El renacimiento lo absorbe: ver
  [Caminadora y renacimientos](#caminadora-y-renacimientos).

## Caminadora y renacimientos

`src/shared/Config/Treadmill.luau` y `Rebirth.luau` (D71, D72, D73). La regla de cada número vive
en `TreadmillRules` y `RebirthRules`. Todo es valor de partida salvo los factores, que son de la
spec.

### `Speed` por segundo y Energy Drink

`gainPerSecond = SpeedPerSecond del nivel × escalón × 1,1 con VIP × 2 con Energy Drink`. El nivel de
la caminadora es el número de renacimientos (D10). Hasta el sprint 6 el escalón es 1 y no hay VIP.
La bebida dura 300 s; otra comprada con una activa suma 300 s al final. Se gasta también sin
conexión y renacer no la quita (D72).

| Nivel (renacimientos) | `SpeedPerSecond` | Precio de la bebida |
|---|---|---|
| 0 | 5 | 2.000 |
| 1 | 8 | 15.000 |
| 2 | 12 | 50.000 |
| 3 | 18 | 150.000 |
| 4 | 27 | 400.000 |
| 5 | 40 | 1.000.000 |
| 6 | 60 | 2.500.000 |
| 7 | 90 | 6.000.000 |
| 8 | 135 | 14.000.000 |
| 9 | 200 | 32.000.000 |
| 10 | 300 | 80.000.000 |

**Los plazos de los renacimientos se fijaron sin contar la bebida, y así se quedan** (decisión del orquestador, 2026-12-25). Es en qué gastar las monedas que
sobran. Quien la compra cada vez que puede y no le queda, y entrena como el jugador simulado, hace el primer renacimiento a los 708 s de mediana (838 sin ella) y el
segundo a los 1.759 (2.389 sin ella): ocho semillas en la parcela 4.

### Requisitos de los renacimientos

Renacer pide el `Speed` mínimo y las monedas del paso, y se lleva el saldo entero. Deja a 0 el
`Speed`, las monedas sin cobrar y las mejoras salvo `Pen`; las bestias del corral se quedan (D21,
D73). Los renacimientos 2, 4 y 6 dan un carro (D74).

| Renacimiento | `Speed` | Monedas | Carro |
|---|---|---|---|
| 1 | 2.000 | 20.000 | — |
| 2 | 9.000 | 150.000 | 1.º |
| 3 | 20.000 | 500.000 | — |
| 4 | 40.000 | 1.500.000 | 2.º |
| 5 | 75.000 | 4.000.000 | — |
| 6 | 130.000 | 10.000.000 | 3.º |
| 7 | 220.000 | 25.000.000 | — |
| 8 | 350.000 | 60.000.000 | 4.º |
| 9 | 600.000 | 140.000.000 | — |
| 10 | 1.250.000 | 320.000.000 | 5.º |

El 9.º pide 600.000 de `Speed` y no 550.000: con 550.000 tardaba menos que el 8.º (4.831 s frente a 5.133 s, D82). El
10.º pide 1.250.000 y no 850.000 (D117): ver [Balance final](#balance-final-r001-t089).

### Qué abre el `Speed` en `Meadow`

Indicador desde el centro de cada banda hasta la zona de entrega de la parcela 4, con
`MovementRules.indicator` (cifras de plan-s4.md): `Meadow Snoozer` y `Dandy Dozer` son `reach` desde
0; `Snorehorn` es `tight` hasta unos 141 y `reach` desde ahí (unos 28 s de caminadora en el nivel 0);
`Thundernap` es `heavy` hasta unos 657, `tight` hasta unos 1.171 y `reach` desde ahí. Con 2.000
(`SpeedHalf`) se anda al doble, y el tope sigue siendo el triple (`MaxFactor`).

### Simulación de los renacimientos (R001-T056)

`tests/balance/ProgressSim.luau` reutiliza los pasos de `BalanceSim` con `TreadmillRules`,
`RebirthRules`, `ProfileRules` y los `Config` reales; `tests/balance/Rebirths.spec.luau` comprueba
las metas. La política (D73), en cada vuelta:

1. Si cabe otra bestia en el corral, caza la especie de más monedas por segundo que es `reach` con su
   `Speed` de ese momento, y la entrega.
2. Cobra en la placa.
3. Si `RebirthRules.canRebirth` lo deja, renace con `RebirthRules.apply` y empieza otra vuelta.
4. Si no, compra la mejora más barata que puede pagar, sin las que piden carro, mientras pueda.
5. Anda a su caminadora. Si ya tiene las monedas del renacimiento siguiente y le falta `Speed`,
   entrena seguido lo que falta (en segundos enteros, `TickSeconds`), vuelve a cobrar y renace. Si
   no, entrena `trainPerTrip` segundos. El corral produce mientras entrena; no compra bebida.

Un solo `Random` sembrado tira todas las mutaciones (C17, con su prueba en `FirstUpgrade.spec`).

Resultado con la semilla 1 y la parcela 4, en segundos, frente al modelo del plan (plan-s4.md,
«Ritmo esperado»), que no tira mutaciones:

| Caminadora por viaje | Primera mejora | 1.er renacimiento | 2.º renacimiento | Bestias al 1.º / 2.º | Modelo del plan |
|---|---|---|---|---|---|
| 15 s | 97,6 | 1.079,7 | 2.680,7 | 17 / 29 | 1.080 / 2.719 |
| **30 s (la de la prueba)** | **124,4** | **918,3** | **2.399,9** | **13 / 22** | **918 / 2.433** |
| 60 s | 148,4 | 823,6 | 2.262,9 | 9 / 18 | 824 / 2.263 |

Del 1.º al 6.º con 30 s por viaje (ventanas de la prueba: el 1.º entre 720 y 1.080, el 2.º entre
2.100 y 2.700):

| Renacimiento | 1 | 2 | 3 | 4 | 5 | 6 |
|---|---|---|---|---|---|---|
| Segundo | 918,3 | 2.399,9 | 4.377,0 | 6.663,8 | 12.335,7 | 26.411,0 |
| Lo que tarda | 918,3 | 1.481,6 | 1.977,1 | 2.286,8 | 5.671,8 | 14.075,3 |
| Modelo del plan | 918 | 1.515 | 1.952 | 2.717 | 7.089 | 17.585 |

- **Las metas se cumplen con la política de la prueba:** primera mejora a los 124,4 s, 1.er
  renacimiento a los 15,3 min, 2.º a los 40,0 min, y cada uno tarda más que el anterior.
- **El 2.º renacimiento lo pone el `Speed`, no las monedas:** con 30 s por viaje las 150.000 monedas
  llegan hacia los 1.515 s con unos 1.920 de `Speed`, y el jugador entrena 885 s seguidos a 8 por
  segundo. El 1.º está casi equilibrado: las 20.000 monedas llegan con 1.800 de `Speed`.
- **Con 15 s por viaje el margen es mínimo:** el 1.º renacimiento cae a 0,3 s del límite de 1.080.
  Con las semillas 1 a 3 y las parcelas 1, 4 y 8, 30 s y 60 s quedan siempre dentro de las dos
  ventanas (1.º entre 731 y 973 s, 2.º entre 2.196 y 2.474 s); 15 s se sale desde las parcelas 1 y
  8 (1.º hacia 1.083–1.117 s, 2.º hacia 2.791–2.798 s).
- **Los precios de las mejoras de D65 no cambian (D73):** el jugador simulado compra todas las
  mejoras sin carro antes del 1.er renacimiento (`Pen` 4 a los 744,5 s) y renacer las devuelve a 0
  salvo `Pen`. Tras cada renacimiento las vuelve a comprar en dos o tres viajes; ese es el ritmo
  rápido de después de la primera mejora que vio R001-T043, y el renacimiento lo absorbe.
- **Del 3.º en adelante el corral está lleno (30)** y el ritmo lo ponen las especies de `Meadow`;
  con `Swamp`, `Canyon` y los carros cambia: ver [Biomas y carros](#biomas-y-carros). Estas cifras
  son las de un juego sin ellos, y `tests/balance/Biomes.spec.luau` las conserva.

## Biomas y carros

`src/shared/Config/BiomePrices.luau`, `Carts.luau`, `Upgrades.luau` y `Rebirth.luau` (D77, D78, D82 y
D117). El ritmo con los tamaños y la colección está en [Balance final](#balance-final-r001-t089).

| Qué | Precio en monedas |
|---|---|
| `Swamp` | 40.000 |
| `Canyon` (exige `Swamp`) | 750.000 |
| `Frost` (exige `Canyon`) | 5.500.000 (5.000.000 hasta el 2026-12-24: ver [Todo a la vez](#todo-a-la-vez-spec-007-j3)) |
| `Volcano` (exige `Frost`) | 32.000.000 |
| Reparar el carro 1 a 5 | 7.500, 60.000, 180.000, 450.000, 600.000 |

### Simulación con biomas y carros (R001-T107)

Es el juego del sprint 5, sin tamaños ni colección (`ProgressSim.SPRINT_5`), con 850.000 de `Speed` en el 10.º y sin contar
cuántas bestias de cada especie hay en el mapa.

`ProgressSim` amplía la política de D73 con la de D82:

1. Caza la especie `reach` que más da entre los biomas abiertos. Con el corral lleno solo la caza si da
   más que la peor del corral, y al entregarla vende la peor.
2. Con carro trae tantas como caben y el corral quiere, mientras la primera llega dormida, con el peso
   a la mitad. Cada captura de más cuesta 2 s.
3. Tras cobrar, renace si puede; si no, compra el bioma siguiente si le llega; después, la mejora más
   barata, también `Cage` y `Suspension` si tiene carro.

**Sin mutaciones**, para comparar con el modelo del plan (plan-s5.md, «Ritmo esperado»), que tampoco las
tira. Segundo de cada renacimiento, y entre paréntesis lo que esperaba el plan:

| Política | 1.º | 2.º | 3.º | 4.º | 5.º | 6.º | `Swamp` | `Canyon` |
|---|---|---|---|---|---|---|---|---|
| **30 s, parcela 4** | 918 (918) | 2.506 (2.506) | 4.836 (4.830) | 7.784 (7.786) | 11.062 (11.073) | 14.949 (14.982) | 1.242 (1.242) | 5.507 (5.497) |
| 30 s, parcela 1 | 973 (973) | 2.561 (2.561) | 4.953 (4.948) | 7.861 (7.859) | 11.186 (11.190) | 15.079 (15.106) | 1.315 (1.315) | 5.550 (5.544) |
| 15 s, parcela 4 | 1.080 (1.080) | 2.864 (2.864) | 5.316 (5.310) | 8.433 (8.458) | 11.885 (11.910) | 16.015 (15.999) | 1.462 (1.462) | 5.960 (6.010) |
| 60 s, parcela 4 | 824 (824) | 2.338 (2.338) | 4.512 (4.509) | 7.283 (7.211) | 10.506 (10.392) | 14.246 (14.153) | 1.256 (1.256) | 5.109 (5.156) |
| 30 s, sin `Canyon` | 918 (918) | 2.506 (2.506) | 4.836 (4.830) | 7.600 (7.635) | 11.075 (11.158) | 15.077 (15.201) | 1.242 (1.242) | — |
| Sprint 4 (solo `Meadow`) | 918 (918) | 2.433 (2.433) | 4.385 (4.385) | 7.103 (7.103) | 14.191 (14.191) | 31.776 (31.776) | — | — |

Todas quedan a menos del 1,2 % del plan.

**Con mutaciones**, semilla 1, que es lo que corren las pruebas:

| Política | 1.º | 2.º | 3.º | 4.º | 5.º | 6.º | `Swamp` | `Canyon` |
|---|---|---|---|---|---|---|---|---|
| **30 s, parcela 4** | 918 | 2.503 | 4.787 | 7.690 | 11.025 | 14.912 | 1.242 | 5.383 |
| 30 s, parcela 1 | 973 | 2.514 | 4.859 | 7.812 | 11.074 | 15.015 | 1.249 | 5.532 |
| 30 s, parcela 8 | 973 | 2.516 | 4.862 | 7.815 | 11.077 | 15.018 | 1.250 | 5.535 |
| 15 s, parcela 4 | 1.080 | **2.811** | 5.264 | 8.381 | 11.772 | 15.902 | 1.410 | 5.908 |
| 60 s, parcela 4 | 824 | 2.338 | 4.417 | 7.128 | 10.351 | 14.138 | 1.256 | 5.013 |
| 30 s, sin `Canyon` | 918 | 2.503 | 4.787 | 7.551 | 11.026 | 14.979 | 1.242 | — |

Lo que tarda cada renacimiento (30 s, parcela 4):

| Renacimiento | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |
|---|---|---|---|---|---|---|---|---|---|---|
| Plan | 918 | 1.587 | 2.324 | 2.956 | 3.287 | 3.909 | 4.597 | 5.193 | 5.318 | 6.498 |
| Sin mutaciones | 918 | 1.587 | 2.330 | 2.948 | 3.279 | 3.887 | 4.585 | 5.133 | 5.201 | 6.498 |
| Semilla 1 | 918 | 1.585 | 2.284 | 2.903 | 3.335 | 3.887 | 4.524 | 5.076 | 5.240 | **4.620** |
| Semilla 2 | 918 | 1.587 | 2.330 | 2.903 | 3.279 | 3.887 | 4.524 | 5.019 | 5.256 | 6.190 |

- **`Swamp` se compra entre el 1.º y el 2.º, y `Canyon`, entre el 3.º y el 4.º.** Con la semilla 1, la
  primera bestia de `Swamp` llega a los 1.330 s, la de `Canyon` a los 5.476 s y el primer viaje con
  dos en el carro, a los 2.633 s.
- **Las dos ventanas se cumplen con 30 s por viaje** desde las parcelas 1, 4 y 8 (semillas 1 a 3): el 1.º
  entre 918 y 973 s, el 2.º entre 2.503 y 2.570 s. Recoge el aplazado de R001-T056.
- **Con 15 s por viaje no se cumplen** (pregunta 2 de plan-s5.md, sin responder): el 2.º llega entre
  2.778 y 2.811 s, y la ventana acaba en 2.700. Lo frena el `Speed` del 2.º renacimiento (9.000).
- **El 10.º podía tardar menos que el 9.º** (D108): aquí, en las semillas 1 y 19 de 25. Lo cierra D117.
- **`Cage` y `Suspension` se compran enteras en unos 8 min** tras el 2.º renacimiento (de los 2.556 a los
  3.054 s), y cada renacimiento las devuelve a 0.
- **Lo que la simulación no cuenta,** y en el juego alarga los viajes: baches, barro, rocas, embestidas y
  la rotura del carro. Tampoco cuenta lo que los acorta: `Sprint`, la bebida y las `Legendary`. Desde
  R001-T089 no trae más bestias de una especie que las que hay en el mapa (una `Epic` por bioma): el 9.º tarda unos 100 s
  más (5.340 con la semilla 1) y lo demás no cambia.

## Tienda

`src/shared/Config/Shop.luau` y `src/shared/Rules/ShopRules.luau` (D85, D88, D105 y D139). Precios en Robux:
`docs/precios.md`. R001-T089 comprobó los paquetes con la producción simulada y no cambió ninguno.

La escalera de `Speed` es la de `Config.Treadmill.Ladder` (x2, x4, x8, x16, x32, x64, x128 y x256) y se compra
de un escalón en un escalón. `2x Coins` multiplica por 2 las monedas del corral y `VIP` suma un 10 % encima (x2,2 con los
dos).

### Lo que hace cada escalón de `Speed` (R001-T123, D139)

Minutos hasta el 10.º renacimiento, simulados con `ProgressSim` y los `Config` reales: parcela 4, media de dos partidas (semillas 1 y 2).
El jugador tiene el escalón desde el primer segundo y no compra nada más. Entrena 30 s por viaje; desde x16 se probó también con 5 s
y vale la mejor de las dos.

| Escalón | Sin comprar | x2 | x4 | x8 | x16 | x32 | x64 | x128 | x256 |
|---|---|---|---|---|---|---|---|---|---|
| Minutos | 606 | 387 | 287 | 247 | 234 | 226 | 210 | 208 | 210 |
| Con 30 s por viaje | 606 | 387 | 287 | 247 | 234 | 228 | 228 | 228 | 228 |

Desde x16 frenan las monedas, no el `Speed`: lo que se gana hasta x64 es dejar antes la caminadora, y x128 y x256 no acortan nada. Con
dos partidas por escalón, una diferencia de dos minutos no dice nada.

**Un minuto de caminadora,** sin `VIP` ni bebida, y lo que se tarda en juntar el `Speed` del siguiente renacimiento:

| Renacimientos hechos | `Speed` por minuto, x1 | x16 | x256 | `Speed` que pide el siguiente | Se junta con x1 | con x16 | con x256 |
|---|---|---|---|---|---|---|---|
| 0 | 300 | 4.800 | 76.800 | 2.000 | 6 min 40 s | 25 s | 2 s |
| 3 | 1.080 | 17.280 | 276.480 | 40.000 | 37 min | 2 min 19 s | 9 s |
| 6 | 3.600 | 57.600 | 921.600 | 220.000 | 61 min | 3 min 49 s | 14 s |
| 9 | 12.000 | 192.000 | 3.072.000 | 1.250.000 | 104 min | 6 min 31 s | 24 s |
| 10 | 18.000 | 288.000 | 4.608.000 | — | — | — | — |

- **Andar no se dispara.** El paso va de 16 a 48 studs/s y nunca pasa de ahí (`MaxFactor`): tras el primer minuto un jugador nuevo anda a 20
  con x1, a 39 con x16 y a 47 con x256.
- **Lo más que se gana** es 168.960 de `Speed` por segundo: x256, `VIP`, bebida y diez renacimientos. Diez horas seguidas son unos 6.080
  millones. El contador del HUD los enseña enteros: `Layouts.spec` comprueba
  608.256.000.000 en los cuatro tamaños, con letra de 12 px o más.

### Paquetes de monedas

Un paquete paga las monedas enteras, redondeadas hacia abajo, del mayor entre su mínimo y la producción
del corral en sus segundos, y **nunca más que su tope**: una parte de las monedas que pide el siguiente
renacimiento. Con los diez hechos no hay tope.

| Paquete | Producción | Mínimo | Tope | Jugador nuevo |
|---|---|---|---|---|
| `Bag of Coins` | 5 min | 1.000 | 10 % | 1.000 |
| `Chest of Coins` | 30 min | 8.000 | 40 % | 8.000 |
| `Vault of Coins` | 2 h | 40.000 | 100 % | 20.000 (el tope) |

| Renacimientos hechos, monedas por segundo | `Bag` | `Chest` | `Vault` |
|---|---|---|---|
| 0, 25 | 2.000 | 8.000 | 20.000 |
| 1, 25 | 7.500 | 45.000 | 150.000 |
| 1, 250 | 15.000 | 60.000 | 150.000 |

### Compensación

- **Un producto sin nada que hacer** paga la parte de una `Bag of Coins` que compra su precio, y una entera como mucho (D142). Con la
  `Bag` a 49 Robux: `Calm Refill`, un 39 %; `Instant Repair`, un 59 %. Comprar lo que no toca nunca sale mejor que comprar monedas.
- **Un escalón de `Speed` que el jugador ya tiene** paga igual: x2, un 10 % de la `Bag`; x4, un 18 %; x8, un 49 %; x16, un 80 %; x32 a
  x256, la `Bag` entera, con su mismo tope.

La simulación no compra nada: sus ritmos son los de quien no paga.

## Balance final (R001-T089)

El juego entero: biomas, carros, tamaños (D96) y premios de la colección (D95). Metas en `tests/balance/Final.spec.luau` y
`Hauls.spec.luau`.

**Las tablas de ritmo, viajes, premios y paquetes de esta sección son las del juego de tres etapas.** Las de hoy están en
[Cinco etapas](#cinco-etapas-r003-t040); el resto de la sección sigue valiendo.

### Qué cambió

| Número | Antes | Ahora | Por qué |
|---|---|---|---|
| `Rebirth.Steps[10].Speed` | 850.000 | 1.250.000 | Con todo puesto, en 55 de 100 partidas el 10.º tardaba menos que el 9.º |

Un solo número. Lo que se probó, siempre en las mismas 100 partidas (semillas 1 a 100, en las parcelas 1, 4 y 8 por turnos, 30 s de
caminadora por viaje):

| `Speed` del 10.º | Partidas con el 10.º más corto | Margen más pequeño | 10.º, mediana |
|---|---|---|---|
| 850.000 | 55 | −1.252 s | 5.589 s |
| 1.000.000 | 55 | −757 s | 5.589 s |
| 1.100.000 | 38 | −520 s | 5.645 s |
| 1.200.000 | 1 (semilla 48, parcela 1) | −20 s | 6.145 s |
| **1.250.000** | **0** | **+230 s** | **6.395 s** |

- **El 10.º dura 806 s más de mediana**, unos 13 min: de 5.589 a 6.395 s. La mediana del 9.º no cambia: 5.631 s.
- **Casi todo el 10.º es caminadora: el 98 % del tiempo** (6.250 s a 200 por segundo), de mediana. En el 9.º es el 79 % (4.445 s
  a 135 por segundo). Con 850.000 el 10.º ya era un 97 %: el corral no tiene nada que mejorar y el jugador simulado espera las
  monedas entrenando. El cambio alarga esa espera, no la crea.
- Como ahora manda la caminadora, la suerte con las mutaciones ya no acorta el 10.º.
- `Final.spec` juega la partida de la semilla 48 y falla con 1.200.000.

### Cómo juega el simulador

Sobre la política de D82 (`HuntSim`, `ProgressSim`):

- Tira el tamaño de cada bestia con el generador del servidor, aparte del de las mutaciones. Deja una grande si con ella la
  primera del viaje no llegaría dormida.
- No trae más bestias de una especie que las que hay en el mapa.
- Va primero a por la especie que le falta en la colección, en cuanto es `reach`, y cobra el premio al completar el bioma.
- `ProgressSim.SPRINT_4` y `SPRINT_5` siguen dando las cifras de esos sprints del 1.º al 6.º. Con el sprint 5 y las semillas 1 y 2 la duración
  coincide hasta el 8.º; en el 9.º se nota ya el tope del mapa (5.340 s y no 5.240 con la semilla 1).

### Ritmo

Semilla 1. Segundo de cada renacimiento:

| Caminadora por viaje, parcela | Primera mejora | 1.º | 2.º | 3.º | 4.º | 5.º | 6.º | 7.º | 8.º | 9.º | 10.º | `Swamp` | `Canyon` |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| **30 s, 4** | 124 | 892 | 2.479 | 4.762 | 7.662 | 10.990 | 14.909 | 19.491 | 24.508 | 29.955 | 36.323 | 1.217 | 5.356 |
| 30 s, 1 | 111 | 959 | 2.548 | 4.891 | 7.840 | 11.100 | 15.029 | 19.620 | 24.703 | 30.212 | 36.581 | 1.303 | 5.566 |
| 30 s, 8 | 111 | 959 | 2.549 | 4.893 | 7.842 | 11.102 | 15.031 | 19.622 | 24.705 | 30.214 | 36.583 | 1.304 | 5.568 |
| 15 s, 4 | 86 | 1.064 | **2.807** | 5.337 | 8.433 | 11.818 | 15.931 | 20.712 | 25.994 | 31.844 | 38.373 | 1.392 | 6.045 |
| 60 s, 4 | 148 | 895 | 2.355 | 4.481 | 7.194 | 10.411 | 14.194 | 18.590 | 23.410 | 28.841 | 35.174 | 1.325 | 4.975 |

Lo que tarda cada renacimiento, 30 s y parcela 4. «Antes» es el sprint 5 con el tope del mapa:

| Renacimiento | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |
|---|---|---|---|---|---|---|---|---|---|---|
| Antes, semilla 1 | 918 | 1.585 | 2.284 | 2.903 | 3.335 | 3.887 | 4.524 | 5.076 | 5.340 | **4.620** |
| Ahora, semilla 1 | 892 | 1.586 | 2.284 | 2.899 | 3.328 | 3.919 | 4.583 | 5.017 | 5.446 | 6.368 |
| Ahora, mediana de 100 | 929 | 1.587 | 2.330 | 2.901 | 3.317 | 3.923 | 4.533 | 5.075 | 5.631 | 6.395 |

En 25 semillas y las parcelas 1, 4 y 8:

| Caminadora por viaje | Primera mejora, la más tardía | 1.º (ventana 720–1.080) | 2.º (ventana 2.100–2.700) |
|---|---|---|---|
| 15 s | 100 s | 893–1.177 | 2.617–2.980 |
| **30 s** | **126 s** | **749–965** | **2.336–2.602** |
| 60 s | 160 s | 713–1.008 | 2.147–2.547 |

- **Con 30 s se cumple todo**, y cada renacimiento tarda más que el anterior, los diez, en las 100 partidas.
- **Con 15 s siguen sin cumplirse las ventanas** (pregunta 2 de plan-s5.md, sin responder). Con 60 s, alguna partida hace el
  1.º hasta 7 s antes de su ventana.
- Los tamaños y los premios casi no mueven el ritmo: con la semilla 1, menos de un 3 % en cada renacimiento hasta el 9.º.

### Volver de `Canyon` con el carro lleno

`tests/balance/HaulSim.luau` juega un viaje con el mapa, las reglas y los `Config` reales: baches, barro, embestidas, peso,
barras, `Calm` y jaula. El jugador va recto, sin `Sprint`, no esquiva más que las rocas y tarda 2 s en usar `Calm` desde que
una barra se pone roja. Una bestia que llega despierta con la jaula entera se salva en casa: la zona de entrega rellena los
`Calm`.

El tamaño de cada bestia sale del mismo generador que en el servidor, y pesa y paga con `SizeRules`. En las tablas de este
apartado el jugador elige por la marca `Easy` de R001-T089, que no contaba ni el tamaño ni el resto de la carga. La de hoy los
cuenta: ver [La marca cuenta la carga](#la-marca-cuenta-la-carga-r001-t120).

**Quien acaba de comprar `Canyon`** (750.000 monedas, tras el 3.er renacimiento) llega con el carro 1, entre 4.860 y 7.020 de
`Speed` y todas las mejoras, porque las compra antes de reunir los 750.000. Carro lleno, 180 viajes por fila y columna:

| `Speed` | Con sus mejoras | Con mejoras por 16.310 monedas | Sus mejoras, sin usar `Calm`: llega / dormidas | Sin mejoras |
|---|---|---|---|---|
| 4.860 | 100 % | 100 % | 90 % / 19 % | 3 % |
| 5.400 | 100 % | 98 % | 96 % / 44 % | 18 % |
| 5.940 | 100 % | 88 % | 55 % / 13 % | 4 % |
| 6.480 | 100 % | 91 % | 39 % / 8 % | 2 % |
| 7.020 | 100 % | 95 % | 63 % / 15 % | 5 % |

Las de 16.310 monedas son `Soft Grip` 3, `Calm Kit` 2, `Cage` 2 y `Suspension` 2: el 2,2 % de lo que cuesta `Canyon`.

- **La meta** (D117): el carro lleno de quien acaba de comprar `Canyon` llega al menos 3 de cada 4 veces, también con esas pocas
  mejoras; sin ninguna, como mucho 1 de cada 4 de media. Y trae más monedas por minuto que un carro lleno de `Swamp` o que
  una bestia sola de `Canyon`.
- **Se cumple sin cambiar un número**, también con los tamaños. Lo que se vio en R001-T070 con el carro 1 era un robot sin mejoras
  y con dos `Calm`.
- **El defecto del carro lleno queda cerrado solo para este caso.** Con los carros 3 y 5 lo cierra la marca de
  R001-T120, sin tocar un número.

**Los carros siguientes**, con las mejoras que lleva entonces, todas salvo en la fila marcada (120 viajes por casilla). Cuántas
veces llega el carro según con qué se llena:

| Carro | `Speed` | Lleno de lo mejor que sale `Easy` | Lleno, hasta `Uncommon` | Lleno de `Common` | `Common`, un hueco libre |
|---|---|---|---|---|---|
| 2 (3 huecos) | 3.600 | 100 % | 100 % | 100 % | 100 % |
| 2 | 7.200 | 87 % | 87 % | 100 % | 100 % |
| 3 (4 huecos) | 3.600 (`Cage` 4) | 44 % | 44 % | 44 % | 100 % |
| 3 | 7.200 | **22 %** | 22 % | 98 % | 100 % |
| 3 | 12.600 | **9 %** | 93 % | 100 % | 100 % |
| 3 | 18.900 | 96 % | 100 % | 100 % | 100 % |
| 4 (5 huecos) | 28.350 | 85 % | 100 % | 100 % | 100 % |
| 4 | 32.400 | 92 % | 100 % | 100 % | 100 % |
| 5 (6 huecos) | 9.000 | **0 %** | 0 % | 95 %* | 95 % |
| 5 | 18.000 | **0 %** | 70 % | 100 %* | 100 % |
| 5 | 27.000 | **37 %** | 100 % | 100 %* | 100 % |
| 5 | 36.000 | 65 % | 100 % | 100 %* | 100 % |
| 5 | 54.000 | 94 % | 100 % | 100 %* | 100 % |

\* En el mapa solo hay cinco `Common`: es el mismo viaje que el de la columna siguiente. El jugador simulado no sale de caza con el
carro 5; sus filas son `Speed` elegidos.

- **Con los carros 2 a 4 siempre hay una carga que llega:** `Common` con un hueco libre. `Hauls.spec` lo exige en los tres viajes
  más lentos a `Canyon` con cada uno, desde que hay bastantes `Easy` para esa carga. El carro 5 no se prueba.
- **Un rato tras cada renacimiento, llenar el carro de lo mejor lo rompe a menudo**, y con el carro 5 a 18.000, siempre. La marca
  `Easy` de entonces no avisaba; la de R001-T120, sí.
- **Ninguno de los tres cambios de números probados lo cura.** Con todas las mejoras y el carro lleno de lo mejor, cuántos llegan
  de media en los `Speed` probados y, entre paréntesis, en cuántos de esos 13 llega menos de la mitad:

  | En `Canyon` | Carro 3, de 4.500 a 18.900 | Carro 5, de 9.000 a 45.000 |
  |---|---|---|
  | Hoy | 52 % (7) | 32 % (9) |
  | `sleepDrain` un 20 % menor | 65 % (2) | 48 % (7) |
  | Peso un 25 % menor | 70 % (4) | 53 % (6) |
  | `cageDamage` a la mitad (5, 7, 10 y 13) | 87 % (0) | 51 % (5) |

  Los tres alivian, y con los tres el carro 5 sigue sin llegar casi nunca por debajo de 18.000. Bestias más ligeras o más dormidas
  cambian además qué sale `Easy`, y con ello el ritmo; el `cageDamage` no toca ni las marcas ni el ritmo. No se han probado cambios
  mayores ni combinados, y no se ha hecho ninguno: ninguna meta falla.

### Cómo repetir las tablas

El repo guarda el simulador, no el guion que imprime las tablas: se corrió con `lune`, fuera del repo. Con estos datos salen iguales:

| Tabla | Partidas |
|---|---|
| `Speed` del 10.º, parte de caminadora y «mediana de 100» | `ProgressSim.run`, semillas 1 a 100, 50.000 s, 30 s por viaje. Parcela 1 si la semilla es múltiplo de 3, 4 si deja resto 1 y 8 si deja resto 2 |
| Ventanas del 1.º y el 2.º | Semillas 1 a 25 en las parcelas 1, 4 y 8, con 15, 30 y 60 s por viaje |
| Primeros viajes a `Canyon` | Jugador: `ProgressSim`, semillas 1 a 3, parcela 4, hasta los 9.000 s; un viaje por `Speed`. `HaulSim`: mapas 1 a 60, parcelas 1, 4 y 8 |
| Cambios de números en `Canyon` | Todas las mejoras; `Speed` cada 1.200 con el carro 3 y cada 3.000 con el 5. `HaulSim`: mapas 1 a 20, parcelas 1, 4 y 8 |
| Carros siguientes | Jugador: semilla 2, parcela 4, hasta los 50.000 s. `HaulSim`: mapas 1 a 40, parcelas 1, 4 y 8. El carro 5, con todas las mejoras |

La parte de caminadora es la `Speed` del último entreno del renacimiento entre lo que gana por segundo. Las filas de `Common` con un
hueco libre piden una bestia menos que huecos tiene el carro.

### Tablas de precios en monedas

Las que ya están arriba: [mejoras por nivel](#mejoras), [biomas y reparación](#biomas-y-carros),
[bebida](#speed-por-segundo-y-energy-drink) y [renacimientos](#requisitos-de-los-renacimientos).

**Venta por especie y tamaño**, sin mutación. `Golden`, `Crystal` y `Shadow` multiplican por 2, 4 y 8. Una `Legendary` siempre
es normal.

| Especie | Monedas/s | `Small` (×0,8) | Normal | `Large` (×1,5) |
|---|---|---|---|---|
| Meadow Snoozer | 1 | 48 | 60 | 90 |
| Dandy Dozer | 3 | 144 | 180 | 270 |
| Snorehorn | 8 | 384 | 480 | 720 |
| Thundernap | 20 | 960 | 1.200 | 1.800 |
| Slumberstag (`Legendary`) | 250 | — | 15.000 | — |
| Mudnapper | 35 | 1.680 | 2.100 | 3.150 |
| Bogsnore | 60 | 2.880 | 3.600 | 5.400 |
| Mossy Mumbler | 100 | 4.800 | 6.000 | 9.000 |
| Gloomgator | 170 | 8.160 | 10.200 | 15.300 |
| Hushhydra (`Legendary`) | 1.500 | — | 90.000 | — |
| Dustdozer | 300 | 14.400 | 18.000 | 27.000 |
| Cragnapper | 450 | 21.600 | 27.000 | 40.500 |
| Bonesnore | 700 | 33.600 | 42.000 | 63.000 |
| Rumblerest | 1.100 | 52.800 | 66.000 | 99.000 |
| Quakenap (`Legendary`) | 6.000 | — | 360.000 | — |
| Frosty Flopper | 1.500 | 72.000 | 90.000 | 135.000 |
| Glacier Grump | 1.900 | 91.200 | 114.000 | 171.000 |
| Snowdrift Snorer | 2.600 | 124.800 | 156.000 | 234.000 |
| Blizzard Dozer | 3.600 | 172.800 | 216.000 | 324.000 |
| Aurora Slumberer (`Legendary`) | 19.000 | — | 1.140.000 | — |
| Ember Napper | 3.800 | 182.400 | 228.000 | 342.000 |
| Cinder Slumber | 4.600 | 220.800 | 276.000 | 414.000 |
| Magma Mumbler | 5.700 | 273.600 | 342.000 | 513.000 |
| Obsidian Dreamer | 7.200 | 345.600 | 432.000 | 648.000 |
| Eruption King (`Legendary`) | 40.000 | — | 2.400.000 | — |

**Premios de la colección**, una vez en la vida (semilla 1, 30 s, parcela 4):

| Bioma | Premio | El jugador simulado lo cobra | Parte de ese renacimiento |
|---|---|---|---|
| `Meadow` | 5.000 | a los 583 s, en el 1.º | 25 % de las monedas; lo acorta un 4 % |
| `Swamp` | 40.000 | a los 11.561 s, en el 6.º | 0,4 % |
| `Canyon` | 400.000 | a los 16.213 s, en el 7.º | 1,6 % |

- Con las semillas 1 a 5, ningún premio acorta un renacimiento más de un 4 % (el tope es un 10 %).
- Los de `Swamp` y `Canyon` llegan mucho más tarde de lo que supuso el plan (en el 3.º y el 5.º) y entonces son calderilla. Un
  jugador que se lo proponga puede completarlos antes; no se han tocado, porque la meta es un tope.

**Paquetes de monedas** con la producción simulada al hacer cada renacimiento, sin pases (semilla 1, 30 s, parcela 4):

| Renacimientos hechos | Monedas/s | Siguiente renacimiento | `Bag` | `Chest` | `Vault` | Un `Calm Refill` que sobra |
|---|---|---|---|---|---|---|
| 0 | 223 | 20.000 | 2.000 | 8.000 | 20.000 | 775 |
| 1 | 574 | 150.000 | 15.000 | 60.000 | 150.000 | 5.816 |
| 2 | 1.832 | 500.000 | 50.000 | 200.000 | 500.000 | 19.387 |
| 3 | 5.184 | 1.500.000 | 150.000 | 600.000 | 1.500.000 | 58.163 |
| 4 | 7.983 | 4.000.000 | 400.000 | 1.600.000 | 4.000.000 | 155.102 |
| 5 | 15.548 | 10.000.000 | 1.000.000 | 4.000.000 | 10.000.000 | 387.755 |
| 6 | 28.358 | 25.000.000 | 2.500.000 | 10.000.000 | 25.000.000 | 969.387 |
| 7 | 44.910 | 60.000.000 | 6.000.000 | 24.000.000 | 60.000.000 | 2.326.530 |
| 8 | 71.070 | 140.000.000 | 14.000.000 | 56.000.000 | 140.000.000 | 5.428.571 |
| 9 | 71.070 | 320.000.000 | 21.321.000 | 127.926.000 | 320.000.000 | 8.267.326 |

- **Ningún paquete paga más que el siguiente renacimiento, ni un producto que sobra más que la `Bag`**, tampoco con `2x Coins` y
  `VIP`.
- **El tope manda casi siempre.** Al final de cada renacimiento el corral gana lo de un `Vault` en 1,5 a 15 min hasta el 7.º: lo que
  falta entonces es `Speed`, no monedas. Hay que tenerlo en cuenta al aprobar sus precios en Robux (R001-T072).

### Lo que la simulación no dice

- **Cómo juega un niño de verdad.** El simulado nunca se para, no se pierde, no falla una captura y compra siempre lo más barato.
- **`ProgressSim` no pierde bestias.** Sus viajes no llevan baches, barro, embestidas ni jaula; `HaulSim` sí, pero no mueve el ritmo.
- **Rocas, saltos, otros jugadores,** `Second Chance`, la bebida, las `Legendary`, la tienda y lo ganado sin conexión.
- **El arrastre del carro.** En `HaulSim` el carro es un punto que va con el jugador: ni se engancha, ni se queda atrás en las curvas,
  ni pisa un bache que el jugador esquiva.
- **Si es divertido.** Las metas dicen que se puede, no que apetezca.

### La marca cuenta la carga (R001-T120)

**Las tablas de este apartado son del mapa de 400 studs.** Las del mapa vóxel, con lo que cambia, están en
[La marca en el mapa vóxel](#la-marca-en-el-mapa-vóxel-d61).

La marca es de `Rules/HaulRules` (D124): recorre el camino a casa con las reglas del servidor, con el tamaño de la bestia y todo lo que el
jugador ya lleva. Ningún número de `Config` cambia. El jugador simulado (`HaulSim.fill`) entra en `Canyon`, mira las marcas desde donde
está, coge la mejor que se fía y vuelve a mirar; cuando no queda ninguna, vuelve a casa. «Antes» llena el carro de lo mejor que decía
`Easy` en R001-T089.

Con todas las mejoras, 120 viajes por casilla. «Llegan» es el carro entero en casa; «dormidas», los viajes que además llegan con todas
dormidas. La última cifra es lo que el viaje suma al corral, en monedas por segundo, por cada minuto que dura:

| Carro | `Speed` | Antes: llegan · suma | Solo `Easy`: llegan / dormidas · bestias · suma | También `Risky`: llegan / dormidas · suma |
|---|---|---|---|---|
| 1 (2 huecos) | 3.600 | 100 % · 323 | 100 / 100 % · 2,0 · 282 | 100 / 99 % · 372 |
| 1 | 5.400 | 100 % · 450 | 100 / 100 % · 2,0 · 451 | 100 / 99 % · 490 |
| 1 | 7.020 | 100 % · 605 | 100 / 100 % · 2,0 · 590 | 98 / 55 % · 606 |
| 2 (3 huecos) | 3.600 | 100 % · 410 | 100 / 80 % · 2,9 · 361 | 95 / 33 % · 429 |
| 2 | 7.200 | 87 % · 558 | 100 / 82 % · 2,7 · 592 | 68 / 4 % · 454 |
| 3 (4 huecos) | 3.600 | 49 % · 231 | 100 / 66 % · 2,9 · 353 | 72 / 6 % · 313 |
| 3 | 7.200 | **22 %** · 172 | 100 / 75 % · 2,6 · 564 | 45 / 1 % · 285 |
| 3 | 12.600 | **9 %** · 95 | 100 / 82 % · 3,1 · 969 | 65 / 5 % · 632 |
| 3 | 18.900 | 96 % · 1.306 | 100 / 85 % · 3,9 · 1.333 | 77 / 10 % · 1.101 |
| 4 (5 huecos) | 28.350 | 85 % · 1.540 | 97 / 54 % · 4,5 · 1.683 | 85 / 25 % · 1.562 |
| 4 | 32.400 | 92 % · 1.810 | 98 / 59 % · 4,6 · 1.860 | 95 / 50 % · 1.859 |
| 5 (6 huecos) | 9.000 | **0 %** · 0 | 100 / 75 % · 3,0 · 681 | 42 / 3 % · 294 |
| 5 | 18.000 | **0 %** · 0 | 100 / 44 % · 3,8 · 1.191 | 70 / 0 % · 899 |
| 5 | 27.000 | **37 %** · 617 | 97 / 30 % · 4,4 · 1.562 | 50 / 0 % · 866 |
| 5 | 36.000 | 65 % · 1.352 | 97 / 26 % · 4,9 · 1.837 | 84 / 7 % · 1.669 |
| 5 | 54.000 | 94 % · 2.169 | 99 / 53 % · 5,5 · 2.195 | 96 / 45 % · 2.204 |

Con pocas mejoras (`Soft Grip` 3, `Calm Kit` 2, `Cage` 2, `Suspension` 2) y sin ninguna, 60 viajes por casilla, solo con `Easy`:

| Carro | `Speed` | Pocas: antes → ahora (bestias) | Ninguna: antes → ahora (bestias) |
|---|---|---|---|
| 1 | 3.600 a 7.020 | 93–100 % → 100 % (1,6 a 2) | 0–15 % → 98–100 % (1) |
| 2 | 3.600 y 7.200 | 0 % → 100 % (1,6 a 2) | 0 % → 100 % (1) |
| 3 | 3.600 a 18.900 | 0–1 % → 100 % (1,6 a 2,7) | 0 % → 100 % (1) |
| 4 | 28.350 y 32.400 | 0–6 % → 93–100 % (2,5 a 2,9) | 0 % → 100 % (1) |
| 5 | 9.000 a 54.000 | 0–11 % → 100 % (2 a 3,2) | 0 % → 100 % (1 a 1,6) |

- **`Easy`: el carro llega a casa.** Siempre o casi: del 93 al 100 % en todas las casillas de `Canyon`. No promete que todas lleguen
  dormidas: la estimación dice que sí, pero no ve las embestidas ni el barro, y con los carros grandes alguna despierta a menudo. Una
  despierta que llega con la jaula entera también entra en el corral.
- **`Risky`: puede romperse.** Con todas las mejoras, quien también las carga llega entre el 40 y el 100 % de las veces y, salvo con el carro 1, en la mitad de los
  viajes o más despierta alguna. Con todas las mejoras, arriesgar suma más con el carro 1 y con el 2 a 3.600 de `Speed`; en lo demás, lo
  mismo o menos.
- **No deja el carro medio vacío por prudencia.** Se probó exigir que ninguna se inquietara: el carro 5 a 54.000 volvía con 3,8 bestias en vez de
  5,8 y sumaba 1.979 en vez de 2.281 (24 viajes). Y se probó dejar gastar parte de la jaula: el carro 3 a 7.200 caía del 100 al 66–83 % de
  llegadas, sin sumar más.
- **El coste:** donde antes ya llegaba siempre, hasta un 13 % menos por minuto (carros 1 y 2 a 3.600).
- **La espera de la captura cuenta entera** (R001-T116): con una despierta en el carro, las demás bajan 1,5 veces más rápido y la
  jaula sufre esos 2 s. Vueltas a correr las tablas de `Canyon` con y sin ese cambio, salen iguales: solo mueve cargas al límite.
- **En `Meadow` no cambia nada.** En `Swamp` suben los dos casos que fallaban: el carro 3 a 3.600, del 71 al 100 %, y el 5 a 9.000, del 68 al 98 %.
- `tests/balance/Marks.spec.luau` exige las dos promesas, y las llegadas por carro con todas las mejoras, con pocas y sin ninguna.

## Cinco etapas (R003-T040)

`Frost` y `Volcano` siguen a `Canyon` (D33, D52 de la spec 003). Lo comprueban `tests/balance/Stages.spec.luau`,
`Final.spec` y `Hauls.spec`; ninguna ventana ni umbral de los que había ha cambiado.

### Las especies

| id | Nombre en pantalla | Rareza | `weight` | `sleepDrain` (por s) | `cageDamage` | `coinsPerSecond` |
|---|---|---|---|---|---|---|
| `frost_common` | Frosty Flopper | `Common` | 900 | 1,0 | 12 | 1.500 |
| `frost_uncommon` | Glacier Grump | `Uncommon` | 4.500 | 1,1 | 16 | 1.900 |
| `frost_rare` | Snowdrift Snorer | `Rare` | 6.700 | 1,2 | 22 | 2.600 |
| `frost_epic` | Blizzard Dozer | `Epic` | 9.500 | 1,3 | 29 | 3.600 |
| `frost_legendary` | Aurora Slumberer | `Legendary` | 9.800 | 1,4 | 48 | 19.000 |
| `volcano_common` | Ember Napper | `Common` | 3.200 | 0,7 | 14 | 3.800 |
| `volcano_uncommon` | Cinder Slumber | `Uncommon` | 22.300 | 0,9 | 18 | 4.600 |
| `volcano_rare` | Magma Mumbler | `Rare` | 31.500 | 0,95 | 25 | 5.700 |
| `volcano_epic` | Obsidian Dreamer | `Epic` | 47.200 | 1,0 | 33 | 7.200 |
| `volcano_legendary` | Eruption King | `Legendary` | 48.000 | 1,1 | 55 | 40.000 |

- Cada especie da más que la `Epic` de la etapa anterior, como en D81, y pesa más salvo la `Common`: `volcano_common` es ligera para que una etapa nueva dé algo
  nada más abrirla.
- Los pesos de `Frost` y `Volcano` son del 2026-12-25 ([Una especie nueva por tramo](#una-especie-nueva-por-tramo-spec-011-ae)). Las tablas de esta sección, las de ritmo y las de viajes con el carro lleno, se midieron con los de antes:
  quien solo va a por el renacimiento hace los diez con un 0,2 % de diferencia como mucho.
- La barra baja más despacio cuanto más lejos está la etapa: desde el centro de sus bandas hay 1.405 a 1.639 studs en `Frost`
  y 1.805 a 2.039 en `Volcano`, y nadie anda a más de 48 studs por segundo.
- Las monedas suben poco dentro de una etapa. Con más, el 9.º renacimiento tardaba menos que el 8.º en alguna partida.

### Ritmo

Semilla 1. Segundo de cada renacimiento, y cuándo se compra cada etapa:

| Caminadora por viaje, parcela | 1.º | 2.º | 3.º | 4.º | 5.º | 6.º | 7.º | 8.º | 9.º | 10.º | `Swamp` | `Canyon` | `Frost` | `Volcano` |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| **30 s, 4** | 892 | 2.478 | 4.762 | 7.661 | 10.989 | 15.097 | 19.411 | 24.504 | 30.112 | 38.054 | 1.217 | 5.356 | 11.651 | 20.264 |
| 30 s, 1 | 958 | 2.548 | 4.891 | 7.839 | 11.099 | 15.291 | 19.613 | 24.831 | 30.319 | 38.098 | 1.303 | 5.565 | 11.771 | 20.472 |
| 30 s, 8 | 958 | 2.549 | 4.893 | 7.841 | 11.101 | 15.293 | 19.615 | 24.833 | 30.321 | 38.100 | 1.304 | 5.567 | 11.773 | 20.474 |
| 15 s, 4 | 1.064 | **2.806** | 5.337 | 8.433 | 11.818 | 16.164 | 20.640 | 25.900 | 31.360 | 39.464 | 1.392 | 6.044 | 12.516 | 21.418 |
| 60 s, 4 | 894 | 2.355 | 4.481 | 7.193 | 10.410 | 14.405 | 18.660 | 23.496 | 28.895 | 36.512 | 1.325 | 4.974 | 11.128 | 19.518 |

Lo que tarda cada renacimiento, mediana de 100 partidas (semillas 1 a 100, parcelas 1, 4 y 8 por turnos, 30 s):

| Renacimiento | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |
|---|---|---|---|---|---|---|---|---|---|---|
| Tres etapas | 929 | 1.587 | 2.330 | 2.901 | 3.317 | 3.923 | 4.533 | 5.075 | 5.631 | 6.395 |
| Cinco etapas | 929 | 1.587 | 2.331 | 2.902 | 3.318 | 4.155 | 4.322 | 5.114 | 5.541 | 7.946 |

- **`Frost` se compra entre el 5.º y el 6.º, y `Volcano`, entre el 7.º y el 8.º, en las 100 partidas:** `Frost` entre los
  11.305 y los 11.868 s, `Volcano` entre los 19.974 y los 20.548.
- **Cada renacimiento tarda más que el anterior en las 100 partidas.** El margen más pequeño es de 99 s, en el 7.º: los 5 millones
  de `Frost` alargan el 6.º y lo que da acorta el 7.º.
- **Hasta el 5.º no cambia nada.** Las ventanas del 1.º y del 2.º son las de antes, también con 15 s sin cumplirse.
- **El 10.º dura unos 26 min más** (de 6.395 a 7.946 s de mediana), y la partida entera, unos 29 con la semilla 1. El corral tiene
  otra vez algo que mejorar: el jugador simulado sale de caza en lugar de esperar en la caminadora.
- **`Frost` cuesta 5,5 millones desde el 2026-12-24** ([Todo a la vez](#todo-a-la-vez-spec-007-j3)); las cifras de esta sección son con 5.
- **Los precios tienen poco sitio.** `Frost` por 4,5 millones se compraba antes del 5.º en 29 de 102 partidas, y `Volcano` por 29,
  antes del 7.º en 4 (medido con monedas por especie casi iguales a estas): el jugador cruza esas monedas mientras junta las del
  renacimiento.

### Los viajes con el carro lleno

`HaulSim`, 60 viajes por casilla (mapas 1 a 30, parcelas 4 y 8), con todas las mejoras. «Monedas» son las que trae por segundo por
cada minuto de viaje.

| Quien acaba de abrir | Carro | `Speed` | Llega lleno | Monedas | La etapa anterior, lleno | Una bestia sola | Sin mejoras |
|---|---|---|---|---|---|---|---|
| `Frost` | 2 | 10.800 | 100 % | 1.940 | 895 | 1.155 | 0 % |
| `Frost` | 2 | 12.000 | 100 % | 2.288 | 1.014 | 1.311 | 0 % |
| `Frost` | 2 | 16.800 | 100 % | 2.364 | 1.292 | 1.548 | 0 % |
| `Volcano` | 3 | 27.000 | 100 % | 5.249 | 3.527 | 1.885 | 8 % |
| `Volcano` | 3 | 35.100 | 100 % | 5.323 | 3.274 | 2.276 | 8 % |
| `Volcano` | 3 | 40.500 | 82 % | 4.852 | 3.360 | 2.472 | 2 % |

**Con los carros 2, 3 y 4** (3, 4 y 5 huecos) llega siempre el carro con `Common` y un hueco libre, en los tres viajes más lentos a cada
etapa a la que va el jugador simulado. Lleno de lo mejor, en esos mismos viajes, llega entre un 75 y un 100 % (8 viajes por
casilla).

### `Canyon` vuelve a ser difícil

El mapa de 200 studs acercó las bestias a casa, y quien iba a `Canyon` sin una sola mejora llegaba más de lo que pide la meta (menos
del 25 %, D117). No era la muestra:

| Mapas, por 2 parcelas y 4 viajes | Llega sin mejoras |
|---|---|
| 4 (la muestra de la prueba) | 37,5 % |
| 32 | 37,9 % |
| 400 | 37,1 % |

- **La causa:** sin mejoras se traen dos `Common`, que duermen antes de los baches de `Canyon`, en su mitad. Volvían sin cruzar ni uno.
- **El cambio (D50 de la spec 003):** las cuatro filas pasan a estar tras el portón, de 0,095 a 0,128 de su largo, y las cruza todo el
  que vuelve.
- **Lo que no bastó:** con el triple de `cageDamage`, un 29,7 %; con seis u ocho filas en el sitio de antes, un 34 %; con tres bestias
  salvajes, un 38 %. Subir `sleepDrain` o el peso lo hacía más fácil: el jugador elige entonces bestias más cercanas.

| `Speed` | Con sus mejoras | Con mejoras por 16.310 monedas | Sus mejoras, sin usar `Calm`: llega / dormidas | Sin mejoras |
|---|---|---|---|---|
| 5.400 | 100 % | 98 % | 89 % / 49 % | 34 % |
| 5.940 | 100 % | 91 % | 48 % / 19 % | 13 % |
| 6.480 | 100 % | 95 % | 49 % / 14 % | 9 % |
| 7.020 | 100 % | 100 % | 70 % / 28 % | 17 % |

Son 120 viajes por casilla (mapas 1 a 60). De media, sin mejoras llega un 18 %. `Hauls.spec` mide esa parte y la de quien no usa
`Calm` con 32 mapas en lugar de 4.

### Premios y paquetes

Semilla 1, 30 s, parcela 4:

| Bioma | Premio | El jugador simulado lo cobra | Parte de las monedas de ese renacimiento |
|---|---|---|---|
| `Meadow` | 5.000 | a los 582 s, en el 1.º | 25 % |
| `Swamp` | 40.000 | a los 11.561 s, en el 6.º | 0,4 % |
| `Canyon` | 400.000 | a los 20.754 s, en el 8.º | 0,7 % |
| `Frost` | 2.000.000 | a los 20.664 s, en el 8.º | 3,3 % |
| `Volcano` | 10.000.000 | a los 38.052 s, en el 10.º | 3,1 % |

Con las semillas 1 a 5 ningún premio acorta un renacimiento más de un 4 %.

Monedas por segundo del corral al hacer cada renacimiento, y lo que paga cada paquete entonces. Hasta el 5.º son las de la tabla de
tres etapas:

| Renacimientos hechos | Monedas/s | `Bag` | `Chest` | `Vault` |
|---|---|---|---|---|
| 5 | 26.070 | 1.000.000 | 4.000.000 | 10.000.000 |
| 6 | 39.030 | 2.500.000 | 10.000.000 | 25.000.000 |
| 7 | 83.775 | 6.000.000 | 24.000.000 | 60.000.000 |
| 8 | 129.195 | 14.000.000 | 56.000.000 | 140.000.000 |
| 9 | 274.080 | 32.000.000 | 128.000.000 | 320.000.000 |

El tope manda ya en todos: ningún paquete paga más que el siguiente renacimiento.

### La marca en el mapa vóxel (D61)

Medido al unir las dos ramas, con todas las mejoras y 60 viajes por casilla (mapas 1 a 30, parcelas 4 y 8). «Llegan» es el carro entero
en casa; «dormidas», los viajes que además llegan con todas dormidas; la última cifra, lo que suma al corral por minuto de viaje:

| Etapa | Carro (huecos) | `Speed` | Solo `Easy`: llegan / dormidas · bestias · suma | También `Risky`: llegan / dormidas · suma | Lo mejor de una en una: llegan |
|---|---|---|---|---|---|
| `Canyon` | 1 (2) | 5.400 | 100 / 100 % · 2,0 · 464 | 100 / 100 % · 503 | 100 % |
| `Canyon` | 2 (3) | 3.600 | 100 / 78 % · 2,4 · 334 | 92 / 50 % · 452 | 100 % |
| `Canyon` | 3 (4) | 12.600 | 100 / 97 % · 3,1 · 1.018 | 82 / 50 % · 850 | 35 % |
| `Canyon` | 4 (5) | 28.350 | 100 / 90 % · 4,9 · 1.918 | 100 / 73 % · 2.004 | 100 % |
| `Canyon` | 5 (6) | 18.000 | 100 / 80 % · 4,0 · 1.319 | 88 / 35 % · 1.239 | 0 % |
| `Frost` | 2 (3) | 10.800 | 100 / 98 % · 3,0 · 1.929 | 100 / 98 % · 1.929 | — |
| `Frost` | 4 (5) | 8.100 | 100 / 88 % · 4,5 · 2.382 | 100 / 80 % · 2.700 | — |
| `Volcano` | 3 (4) | 27.000 | 100 / 95 % · 4,0 · 4.903 | 100 / 97 % · 5.207 | — |
| `Volcano` | 5 (6) | 54.000 | 100 / 95 % · 5,0 · 6.242 | 100 / 97 % · 6.283 | — |

Las filas de `Frost` y `Volcano` son con los pesos del 2026-12-25; la última columna no se ha vuelto a medir.

- **`Easy` cumple en las cinco etapas:** el carro llega siempre o casi, y con más de una bestia.
- **`Risky` avisa de más.** De media en `Canyon`, el 62 % de esos viajes llega con todas dormidas (la prueba pedía menos del 40 %) y el
  carro se rompe un 8 % de las veces. El mapa de 200 studs tiene menos barro y menos embestidas, y el camino a casa es más corto.
- **La prueba cambia con el mapa:** `Marks.spec` pide ahora menos del 65 % y al menos 20 puntos menos que `Easy`, y juega 30 mapas en vez
  de 4. Para que `Risky` vuelva a asustar con razón habría que endurecer las etapas o contar los `Calm` en la primera bestia: cambia el
  ritmo del juego y no se ha tocado.

## Los objetivos tras el tutorial (spec 006)

`src/shared/Config/Goals.luau`. Trece, en orden; cada uno paga lo que hace el corral en 30 s, con 50 monedas como mínimo. Los seis primeros
pagan 12 s, igual que los 16 que van entre ellos hasta el primer renacimiento (spec 013, más abajo).

- **El orden sigue lo que el jugador puede hacer.** La `Epic` de `Meadow` es `heavy` hasta unos 657 de `Speed`, así que va después de los
  1.000: pedirla antes manda al jugador a perderla (`Goals.spec` lo comprueba con `MovementRules.indicator`).
- **Tras el primer renacimiento la `Speed` vuelve a 0,** y `swamp_common` es `heavy` por debajo de unos 600 a 700 según dónde duerma. Por eso
  hay un objetivo de 800 antes de pedir una bestia de `Swamp` (también en `Goals.spec`).
- **Los corrales que pide caben sin mejoras:** 5 y 8 bestias, con 10 huecos de partida.
- **Casi no mueve el ritmo.** Simulado con 30 s de caminadora por viaje, sin objetivos y con ellos, en segundos:

| Semilla, parcela | 1.er renacimiento | 2.º renacimiento |
|---|---|---|
| 1, 1 | 959 → 922 | 2.548 → 2.509 |
| 1, 4 | 892 → 858 | 2.479 → 2.349 |
| 2, 1 | 930 → 892 | 2.518 → 2.482 |
| 2, 4 | 898 → 862 | 2.484 → 2.404 |
| 3, 1 | 929 → 889 | 2.518 → 2.481 |
| 3, 4 | 901 → 863 | 2.443 → 2.406 |

  Las dos ventanas se cumplen (720–1.080 y 2.100–2.700), y `Rebirths.spec` no deja que un renacimiento se adelante más de un 7 % de media, ni un 15 en una partida.
- **Cuándo caen** (semilla 1, parcela 4): los tres primeros hacia los 250 s, 1.000 de `Speed` a los 511, la `Epic` y las 8 bestias a los
  583, renacer a los 858, `Swamp` a los 1.269 y el segundo renacimiento a los 2.349. El jugador simulado va directo; uno de verdad tarda más.

  La tabla y estas horas son de antes de la spec 013.

### Un viaje entre cada dos (spec 013)

Tras la bestia dorada, quien obedecía las metas pasaba cuatro minutos sin traer ninguna: siesta, 300 de `Speed`, tres mejoras y 1.000 de `Speed`. Ahora
va un viaje entre cada dos hasta el primer renacimiento, con una bestia puesta cerca solo para él (`After` y `Lay` en `Goals.luau`).

- **Por qué cerca:** ir a por una `Rare` salvaje cuesta 63 s con 170 de `Speed`; puesta al 20 % del prado, 33. Con 20 s de cinta delante, solo cabe así en
  75 s. `GoalsOrder.spec` no deja ni dos metas seguidas sin viaje ni un trozo de cinta de más de 40 s hasta los 1.000 de `Speed`.
- **Por qué 12 s de premio:** con ese premio el jugador de `ProgressSim` renace cuando antes. Diez semillas y dos parcelas, de media: el primero, 848 → 827 s; el
  segundo, 2.408 → 2.356. Con 14 s o más, una de las veinte partidas se adelanta a la ventana.
- **Los ocho últimos viajes** van a por bestias distintas (spec 015). `ProgressSim` trae la de cada meta. Una `Crystal` es una `Snorehorn` a propósito: da 32 por segundo; una `Thundernap Crystal`
  daría 80, y el corral con el que se renace pasaría de unos 570 a 640. `Trips.spec` recorre los ocho: `ProgressSim`, por su cuenta, renace antes de casi todos.
- **Quien obedece** renace a los 966 s de media, antes 989; quien va lento, a los 1.287, antes 1.181. Son cinco viajes entre los 1.000 y los 2.000 de `Speed`, para que nadie pase
  de unos 90 s sin traer una. Medido con un simulador de fuera del repo, que anda, lee y calma
  a su ritmo; el método está en `specs/013-septima/primeros-minutos.md`.
- **Los ocho últimos duermen cada vez más al fondo,** del 15 al 45 % del prado, con el quinto cerca (`specs/017-undecima/metas-lejos.md`). Quien obedece renace en `Trips.spec` a los 998 s de media,
  a 2 del tope: alargar un viaje pide acortar otro. Más allá del 45 % habría que bajar la `Speed` del primer renacimiento, y una de veinte partidas de quien va por libre se saldría de su ventana.

### Los que no se acaban (spec 009, A)

Tras los trece hay 24 metas grandes, que pagan 30 s de corral una vez (la de probar una bebida, la mitad de lo que cuesta; la de la primera siesta sale ya tras `beasts5`), y ocho encargos por turnos que vuelven (`ErrandSeconds = 10`, con 50 monedas
como mínimo). Qué pide cada uno está en `specs/009-primer-ciclo/a-objetivos.md`.

- **Medido por arriba.** El jugador simulado cobra cada encargo a los 180 s si es de traer, 60 si es de entrenar o de visita y 30 si es una mejora (`ErrandSim`), sin gastar un segundo en él. Uno de
  verdad deja de entrenar para hacerlo.
- **El ritmo casi no se mueve.** Seis semillas, parcela 4, cambio de cada renacimiento con los premios y sin ellos: del 1.º al 3.º, un 1 % como mucho;
  del 4.º al 10.º, entre un 0,1 % y un 2,2 % antes. `Errands.spec` no deja pasar del 5 %.
- **Se llega a todas:** en una partida entera cobra las 24 menos `giant` y `legendary`, que no busca, `drink`, que no compra, `nap`, porque no acuesta a nadie, y `help`, porque juega solo.

## El premio de cada especie nueva (spec 007, J3-T4)

`FindSeconds = 60` en `src/shared/Config/Collection.luau`: cada especie y cada mutación que el jugador entrega por primera vez deja en su
tarjeta de `Index` lo que una como ella hace en 60 s, sin `Feeder` ni pases. Una `Snorehorn`, 480; la misma en `Golden`, 960 más.

- **El jugador simulado cobra al momento,** que es el caso que más adelanta un renacimiento.
- **Apenas mueve el ritmo.** Con 30 s de caminadora por viaje, sin este premio y con él, en segundos:

| Semilla, parcela | 1.er renacimiento | 2.º renacimiento |
|---|---|---|
| 1, 1 | 921 → 921 | 2.508 → 2.508 |
| 1, 4 | 857 → 857 | 2.348 → 2.348 |
| 2, 1 | 891 → 850 | 2.481 → 2.441 |
| 2, 4 | 861 → 861 | 2.404 → 2.404 |
| 3, 1 | 889 → 889 | 2.481 → 2.481 |
| 3, 4 | 863 → 863 | 2.406 → 2.406 |

  Lo que marca los dos primeros renacimientos es la `Speed`, no las monedas. El que más se adelanta, un 4,6 %. `Finds.spec` no deja
  pasar del 5 % en cinco semillas y dos parcelas, y comprueba las dos ventanas (720–1.080 y 2.100–2.700).
- **Es un empujón al principio, no una fuente.** Las cuatro de `Meadow` en su forma normal suman 1.920; las 5.000 del bioma siguen siendo
  el premio grande.

## La noche (spec 007, J1)

`Config/Night.luau`: una noche cada 300 s; una de cada dos es `Golden Moon` (hasta la spec 017, una de cada cuatro: la tabla de abajo es de entonces), que multiplica por 3 la probabilidad de mutación de lo que nace hasta la
noche siguiente, y tras una de cada dos duerme al fondo de cada bioma una cría del siguiente (`StrayEvery`).

- **El jugador simulado se lleva siempre la bestia perdida** de su bioma más lejano, si puede con ella y rinde más que lo que iba a cazar. Es el
  máximo: en un servidor lleno hay una para ocho.
- **La barra parada durante la noche no se simula:** protege unos 20 s de cada 300 a quien ya va cargado, y este jugador nunca pierde una bestia.
- **Media de diez semillas y dos parcelas,** en segundos, con los premios de J3 ya dentro:

| | 1.er renacimiento | 2.º renacimiento |
|---|---|---|
| Sin noches | 873 | 2.435 |
| Solo `Golden Moon` | 862 | 2.422 |
| Solo la perdida | 859 | 2.428 |
| Las dos | 848 (−2,9 %) | 2.408 (−1,1 %) |

- **Con la perdida tras cada noche** el primero se adelantaba un 5,9 % (seis semillas): también paga por ser una especie nueva. Por eso viene una de
  cada dos.
- **Partida a partida varía mucho más que la media,** en los dos sentidos: el primero, entre un 10,6 % antes (893 → 798) y un 12,2 % después (735 → 825).
  `Rebirths.spec` comprueba la media de seis semillas y dos parcelas, que no pasa del 5 %, y las dos ventanas en cada partida.

- **Desde la spec 017 la `Golden Moon` vuelve doradas a varias de las que duermen,** hasta la noche siguiente: 3 en `Meadow`, 2 en `Swamp` y 1 en los demás. Quien coge siempre la mejor a la vista
  renace a los 818 y 2.343 s de media (eran 841 y 2.362) y en tres horas lleva a casa un 24 % de doradas (era un 10). `GoldenMoon.spec` no deja pasar del 30. Cifras y motivos, en
  `specs/017-undecima/luna-dorada.md`.

## Todo a la vez (spec 007, J3)

Medido el 2026-12-24 con el simulador de `tests/balance`, 30 s de caminadora por viaje. Cada línea de la tanda midió su premio por separado;
aquí van juntos.

**Los dos primeros renacimientos,** media de 20 partidas (10 semillas, parcelas 1 y 4), en segundos:

| | 1.er renacimiento | 2.º renacimiento |
|---|---|---|
| Sin premio por especie ni noches | 881 | 2.438 |
| El juego de hoy (las dos cosas) | 848 | 2.408 |
| Además, cada estrella, todo viaje por los pelos y el primer Gigante a los 60 s | 843 | 2.396 |
| Lo mismo, con el Gigante a los 600 s | 846 | 2.339 |
| Lo mismo, con el Gigante a los 1.200 s | 817 | 2.303 |

- **La semilla 9 en la parcela 4 se sale por abajo:** entre 689 y 717 s, con la ventana en 720. Ya daba 707 antes de estos premios.
  `Together.spec` pide 19 de 20 dentro y la que falte, a menos de un 5 % del borde. La ventana no se ha movido.
- **`Frost` pasó de 5 a 5,5 millones.** El quinto renacimiento pide 4. Con el premio por especie y las noches juntos, algunas partidas
  compraban `Frost` antes de renacer y el sexto les salía más corto que el quinto. En 200 partidas:

| | `Frost` antes de tiempo | Un renacimiento más corto que el anterior |
|---|---|---|
| Sin las dos piezas | 0 | 0 |
| Las dos, `Frost` a 5.000.000 | 8 | 2 |
| Las dos, premio por especie a 30 s | 2 | 0 |
| **Las dos, `Frost` a 5.500.000** | **0** | **0** |

  La media de los diez renacimientos cambia 31 s como mucho. No se tocó el premio por especie porque es el que se disfruta desde la
  primera bestia.
- **`Swamp` y `Canyon` también se adelantan,** en 6 y 4 de 200 partidas del juego de hoy (ninguna sin las dos piezas): se abren un
  renacimiento antes. Ahí ningún renacimiento sale más corto que el anterior, y sus precios no se tocan.
- **Lo que se acepta:** con todo al máximo a la vez, el séptimo renacimiento sale más corto que el sexto en 17 de 200 partidas (10 con
  `Frost` a 5 millones), un 4 % como mucho. Ninguna prueba lo exige.
- **El consuelo por perder una bestia** adelanta los dos primeros un 3,5 % y un 2,5 % de media en 200 partidas. Una suelta puede
  adelantarse un 13 %, según la noche que le toque: por eso `TripEnds.spec` mira la media de 20, con el mismo tope del 5 %.
- **Llegar por los pelos en todos los viajes** los adelanta un 1,3 % y un 0,4 % de media en 200 partidas; en 5, algo más del 5 %. Lo mira la
  misma prueba, también en la media.

## El mercader de la noche (spec 009, K)

`src/shared/Config/Peddler.luau`. Viene una de cada tres noches (15 min) y trae una cosa por estante; cada estante da la vuelta a su lista.
Se redondean hacia arriba a dos cifras y se fijan al empezar la visita.

| Qué | Precio | Lo que da |
|---|---|---|
| `Speed` | 90 s de lo que gana el corral; 300 como poco | 60 s de caminadora de golpe |
| `Energy Drink` | La mitad del suyo | 5 min de entreno doble |
| `Second Chance` | 600 s de lo que gana el corral; 5.000 como poco | Una, guardada |
| Bestias | 400, 450 o 900 s de lo que produce esa bestia sola | La bestia, en el corral |

Una bestia tarda en devolver su precio esos mismos segundos, entre 7 y 15 minutos (algo menos con `Feeder`), si había sitio libre en el corral.

Nunca trae `Crystal` ni `Shadow`: encontrar una es cosa de los viajes (K-D10).

Desde el 2026-12-25 **solo vende especies que el jugador ya trajo:** la de esa rareza del bioma más lejano donde la tenga y, si no tiene ninguna, la mejor de las suyas entre los
biomas que tiene abiertos. La primera de cada especie es para un viaje. Si no ha traído ninguna, enseña la `Common` de `Meadow`: solo pasa con un perfil raro, porque hasta acabar el tutorial no vende. La tabla vale para quien ya las trajo todas.

| Bioma más lejano | Común `Golden` | Poco común grande | Poco común `Golden` | Rara grande | Épica `Golden` | Rara `Golden` grande | Épica grande |
|---|---|---|---|---|---|---|---|
| Meadow | 800 | 1.800 | 2.700 | 11.000 | 36.000 | 22.000 | 27.000 |
| Swamp | 28.000 | 36.000 | 54.000 | 140.000 | 310.000 | 270.000 | 230.000 |
| Canyon | 240.000 | 270.000 | 410.000 | 950.000 | 2.000.000 | 1.900.000 | 1.500.000 |
| Frost | 1.200.000 | 1.200.000 | 1.800.000 | 3.600.000 | 6.500.000 | 7.100.000 | 4.900.000 |
| Volcano | 3.100.000 | 2.800.000 | 4.200.000 | 7.700.000 | 13.000.000 | 16.000.000 | 9.800.000 |

**Simulado** (`tests/balance/PeddlerSim`): quien le compra en cada visita todo lo que puede pagar, además de reventar todas las burbujas, hacer los encargos, ayudar y no dejar vacía la
`Dream Bed`, renace de media entre un 10 % y un 17 % antes, según el renacimiento. Tope: 20 %. En 60 partidas lo pasan 7 renacimientos de 600 (8 con los pesos de antes); el peor, un primer renacimiento un 31 % antes, sale igual con los dos. `Extras.spec` lo exige de media
en tres semillas y deja a una sola partida un 5 % más de ese tope. Las
cifras de los dos primeros están en `specs/009-primer-ciclo/x-juntas.md`.

## Una especie nueva por tramo (spec 011, AE)

Decidido por el orquestador el 2026-12-25. Antes, las ocho especies de `Frost` y `Volcano` se gastaban en poco más de una hora y después no quedaba nada nuevo. Ahora la `Common` de cada etapa sale al abrirla y las
otras tres esperan: para la marca `Easy`, cada una pide un poco más de `Speed` del que pidió el renacimiento anterior, y así se estrena hacia la mitad del tramo siguiente.

| Especie | Tramo | `Speed` para `Risky` | `Speed` para `Easy` | Lo que pidió el renacimiento anterior |
|---|---|---|---|---|
| Glacier Grump | 4.º al 5.º | 34.700 | 44.100 | 40.000 |
| Snowdrift Snorer | 5.º al 6.º | 56.700 | 76.600 | 75.000 |
| Blizzard Dozer | 6.º al 7.º | 88.900 | 131.100 | 130.000 |
| Cinder Slumber | 7.º al 8.º | 176.800 | 225.600 | 220.000 |
| Magma Mumbler | 8.º al 9.º | 265.600 | 355.100 | 350.000 |
| Obsidian Dreamer | 9.º al 10.º | 425.100 | 601.300 | 600.000 |

Con la carreta fuera, desde el centro de la banda de cada una y en línea recta; en brazos hace falta casi el doble. El peso es el mando: subirlo un 10 % sube esa `Speed` un 10 %. Cinder Slumber y Magma Mumbler
bajan la barra algo más deprisa (0,9 y 0,95): con 0,8, la primera era `Risky` desde 20.000.

**Si se toca un `Speed` de `Config/Rebirth`, hay que mover el peso de la especie de ese tramo.** `tests/balance/News.spec.luau` lo vigila: el rato más largo sin nada nuevo y que cada especie caiga en su tramo.

| Jugador simulado, 90 partidas | Peor rato sin nada nuevo, horas 3 a 6 | Después | 10.º renacimiento |
|---|---|---|---|
| Sale a por lo nuevo y mira su dinero cada 5 minutos | 69 → **40** min | 90 → **59** | 5,3 % más tarde |
| Además, burbujas, encargos y ayuda | 63 → **40** | 80 → **54** | 4,8 % más tarde |
| Solo va a por el renacimiento | 72 → 72 | 109 → 106 | igual |

- **La marca frena a quien le hace caso.** Con pocas mejoras y `Calm`, una bestia sola marcada `Too heavy` llega a casa entre el 82 y el 100 % de las veces desde 5.000 de `Speed`, en unos tres minutos. Ya pasaba con los
  pesos de antes. Quien lo descubra puede traerlas todas en cuanto abra la etapa. Desde la spec 012 (AY), esas dicen `Risky` mientras queden `Calm` para llegar.
- **`Easy` cumple igual que antes:** con pocas mejoras llega siempre; sin ninguna, entre el 73 y el 100 %, y antes entre el 77 y el 100 %.
