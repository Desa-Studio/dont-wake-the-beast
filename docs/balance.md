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

`src/shared/Config/Shop.luau` y `src/shared/Rules/ShopRules.luau` (D85, D88 y D105). Precios en Robux:
`docs/precios.md`. R001-T089 comprobó los paquetes con la producción simulada y no cambió ninguno.

La escalera de `Speed` es la de `Config.Treadmill.Ladder` (x2, x4, x8 y x16) y se compra de un escalón en
un escalón. `2x Coins` multiplica por 2 las monedas del corral y `VIP` suma un 10 % encima (x2,2 con los
dos).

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

- **Un producto sin nada que hacer** paga 2 min de producción, mínimo 400, y nunca más que la
  `Bag of Coins` de ese jugador: comprar lo que no toca no sale mejor que comprar monedas.
- **Un escalón de `Speed` que el jugador ya tiene** paga un paquete, con su mismo tope: x2 y x4, el
  `Chest of Coins`; x8 y x16, el `Vault of Coins`.

La simulación no compra nada: sus ritmos son los de quien no paga.

## Balance final (R001-T089)

El juego entero: biomas, carros, tamaños (D96) y premios de la colección (D95). Metas en `tests/balance/Final.spec.luau` y
`Hauls.spec.luau`.

### Qué cambió

| Número | Antes | Ahora | Por qué |
|---|---|---|---|
| `Rebirth.Steps[10].Speed` | 850.000 | 1.250.000 | Con todo puesto, en 55 de 100 partidas el 10.º tardaba menos que el 9.º |

Un solo número. Lo que se probó, en 25 partidas (parcela 4) salvo donde se dice:

| `Speed` del 10.º | Partidas con el 10.º más corto | Margen más pequeño | 10.º, mediana |
|---|---|---|---|
| 850.000 | 10 | −1.095 s | 5.666 s |
| 1.000.000 | 10 | −715 s | 5.666 s |
| 1.100.000 | 3 | −215 s | 5.666 s |
| 1.200.000 | 0; 1 de 100 | −19 s (en 100) | 6.145 s (en 100) |
| **1.250.000** | **0 de 100** | **+230 s** | **6.395 s** |

Las de 100 reparten las parcelas 1, 4 y 8. Con 1.250.000 el 10.º lo pone siempre la caminadora (6.250 s a 200 por segundo),
así que la suerte con las mutaciones ya no lo acorta.

### Cómo juega el simulador

Sobre la política de D82 (`HuntSim`, `ProgressSim`):

- Tira el tamaño de cada bestia con el generador del servidor, aparte del de las mutaciones. Deja una grande si con ella la
  primera del viaje no llegaría dormida.
- No trae más bestias de una especie que las que hay en el mapa.
- Va primero a por la especie que le falta en la colección, en cuanto es `reach`, y cobra el premio al completar el bioma.
- `ProgressSim.SPRINT_4` y `SPRINT_5` siguen dando las cifras de esos sprints.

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
| Ahora, mediana de 100 | 929 | 1.587 | 2.330 | 2.901 | 3.317 | 3.923 | 4.533 | 5.075 | 5.630 | 6.395 |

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

**Quien acaba de comprar `Canyon`** (750.000 monedas, tras el 3.er renacimiento) llega con el carro 1, entre 4.860 y 7.020 de
`Speed` y todas las mejoras, porque las compra antes de reunir los 750.000. Carro lleno, 36 viajes por fila y columna:

| `Speed` | Con sus mejoras | Con mejoras por 16.310 monedas | Sus mejoras, sin usar `Calm`: llega / dormidas | Sin mejoras |
|---|---|---|---|---|
| 4.860 | 100 % | 100 % | 100 % / 47 % | 8 % |
| 5.400 | 100 % | 97 % | 94 % / 79 % | 44 % |
| 5.940 | 100 % | 97 % | 50 % / 23 % | 13 % |
| 6.480 | 100 % | 97 % | 25 % / 0 % | 0 % |
| 7.020 | 100 % | 100 % | 50 % / 1 % | 0 % |

Las de 16.310 monedas son `Soft Grip` 3, `Calm Kit` 2, `Cage` 2 y `Suspension` 2: el 2,2 % de lo que cuesta `Canyon`.

- **La meta** (D117): el carro lleno de quien acaba de comprar `Canyon` llega al menos 3 de cada 4 veces, también con esas pocas
  mejoras; sin ninguna, como mucho 1 de cada 4 de media. Y trae más monedas por minuto que un carro lleno de `Swamp` o que
  una bestia sola de `Canyon`.
- **Se cumple sin cambiar un número.** Lo que se vio en R001-T070 era un robot sin mejoras y con dos `Calm`.

**Los carros siguientes**, con todas las mejoras (24 viajes por casilla). Cuántas veces llega el carro según con qué se llena:

| Carro | `Speed` | Lleno de lo mejor que sale `Easy` | Lleno, hasta `Uncommon` | Lleno de `Common` | `Common`, un hueco libre |
|---|---|---|---|---|---|
| 2 (3 huecos) | 3.600 | 100 % | 100 % | 100 % | 100 % |
| 2 | 7.200 | 75 % | 75 % | 100 % | 100 % |
| 3 (4 huecos) | 3.600 | 54 % | 54 % | 54 % | 100 % |
| 3 | 7.200 | 20 % | 20 % | 100 % | 100 % |
| 3 | 12.600 | **4 %** | 100 % | 100 % | 100 % |
| 3 | 18.900 | 100 % | 100 % | 100 % | 100 % |
| 4 (5 huecos) | 28.350 | 66 % | 100 % | 100 % | 100 % |
| 4 | 32.400 | 100 % | 100 % | 100 % | 100 % |
| 5 (6 huecos) | 18.000 | **0 %** | 95 % | 100 %* | 100 % |
| 5 | 36.000 | 54 % | 100 % | 100 %* | 100 % |
| 5 | 54.000 | 100 % | 100 % | 100 %* | 100 % |

\* En el mapa solo hay cinco `Common`. El jugador simulado no sale de caza con el carro 5; sus filas son `Speed` elegidos.

- **Siempre hay una carga que llega**, y la prueba lo exige desde el primer viaje con cada carro.
- **Un rato tras cada renacimiento, llenar el carro de lo mejor lo rompe casi siempre.** La marca `Easy` mira cada bestia sola,
  no la carga, así que el juego no avisa. No se arregla con números: si las bestias de `Canyon` pesan o se despiertan menos, se
  vuelven `Easy` antes y el tramo malo se mueve con ellas.
- **Lo que más lo alivia es bajar el `cageDamage` de `Canyon`**, que no toca el ritmo ni las marcas. A la mitad (5, 7, 10 y 13),
  el carro 3 lleno de lo mejor llega el 83 % de las veces con 7.200 de `Speed` (antes el 20 %), pero solo el 37 % con 12.600
  (antes el 4 %). No se ha hecho: ninguna meta falla y no lo cura.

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
| Dawnmane (`Legendary`) | 250 | — | 15.000 | — |
| Mudnapper | 35 | 1.680 | 2.100 | 3.150 |
| Bogsnore | 60 | 2.880 | 3.600 | 5.400 |
| Mossy Mumbler | 100 | 4.800 | 6.000 | 9.000 |
| Gloomgator | 170 | 8.160 | 10.200 | 15.300 |
| Mire Monarch (`Legendary`) | 1.500 | — | 90.000 | — |
| Pebble Puff | 300 | 14.400 | 18.000 | 27.000 |
| Dusty Drowse | 450 | 21.600 | 27.000 | 40.500 |
| Cliffsnorer | 700 | 33.600 | 42.000 | 63.000 |
| Boulderdream | 1.100 | 52.800 | 66.000 | 99.000 |
| Snoozelord (`Legendary`) | 6.000 | — | 360.000 | — |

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

| Renacimientos hechos | Monedas/s | Siguiente renacimiento | `Bag` | `Chest` | `Vault` | Un producto que sobra |
|---|---|---|---|---|---|---|
| 0 | 223 | 20.000 | 2.000 | 8.000 | 20.000 | 2.000 |
| 1 | 574 | 150.000 | 15.000 | 60.000 | 150.000 | 15.000 |
| 2 | 1.832 | 500.000 | 50.000 | 200.000 | 500.000 | 50.000 |
| 3 | 5.184 | 1.500.000 | 150.000 | 600.000 | 1.500.000 | 150.000 |
| 4 | 7.983 | 4.000.000 | 400.000 | 1.600.000 | 4.000.000 | 400.000 |
| 5 | 15.548 | 10.000.000 | 1.000.000 | 4.000.000 | 10.000.000 | 1.000.000 |
| 6 | 28.358 | 25.000.000 | 2.500.000 | 10.000.000 | 25.000.000 | 2.500.000 |
| 7 | 44.910 | 60.000.000 | 6.000.000 | 24.000.000 | 60.000.000 | 5.389.200 |
| 8 | 71.070 | 140.000.000 | 14.000.000 | 56.000.000 | 140.000.000 | 8.528.400 |
| 9 | 71.070 | 320.000.000 | 21.321.000 | 127.926.000 | 320.000.000 | 8.528.400 |

- **Ningún paquete paga más que el siguiente renacimiento, ni un producto que sobra más que la `Bag`**, tampoco con `2x Coins` y
  `VIP`.
- **El tope manda casi siempre.** Al final de cada renacimiento el corral gana lo de un `Vault` en 1,5 a 15 min hasta el 7.º: lo que
  falta entonces es `Speed`, no monedas. Hay que tenerlo en cuenta al aprobar sus precios en Robux (R001-T072).

### Lo que la simulación no dice

- **Cómo juega un niño de verdad.** El simulado nunca se para, no se pierde, no falla una captura y compra siempre lo más barato.
- **`ProgressSim` no pierde bestias.** Sus viajes no llevan baches, barro, embestidas ni jaula; `HaulSim` sí, pero no mueve el ritmo.
- **Rocas, saltos, otros jugadores,** `Second Chance`, la bebida, las `Legendary`, la tienda y lo ganado sin conexión.
- `HaulSim` lleva bestias de tamaño normal: una `Large` pesa un 25 % más.
- **Si es divertido.** Las metas dicen que se puede, no que apetezca.
