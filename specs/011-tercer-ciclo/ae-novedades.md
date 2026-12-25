# 011 · AE Dónde se acaban las novedades

Rama `ae-novedades`, 2026-12-25. Solo medido: **el juego no cambia**. La propuesta espera decisión.

![Línea de tiempo de los diez renacimientos](ae-novedades.png)

## Respuesta

- **A las 5 h 24 min, quien juega activo ya lo ha visto casi todo.** Le quedan más de cuatro horas en las que lo único nuevo son tres renacimientos y lo que dé la suerte.
- **Todo llega a puñados.** En las dos primeras horas hay 38 estrenos, contando rarezas y metas y sin contar renacimientos. En la tercera, la cuarta y la quinta, cerca de uno por hora, y casi siempre por suerte.
- **Los dos peores huecos son los dos últimos renacimientos.** Se pueden bajar de 120 a 78 min y de 84 a 61 retrasando dos bestias de `Volcano`.

## Los cinco huecos más largos

Mediana de 60 partidas. Entre paréntesis, de la partida 6 a la 54, ordenadas.

| | Cuándo | Minutos sin nada nuevo |
|---|---|---|
| 1 | Del 9.º renacimiento al 10.º (7 h 36 min a 9 h 38 min) | **120** (117–126) |
| 2 | Del 8.º al 9.º (6 h 12 min a 7 h 36 min) | **84** (82–85) |
| 3 | Del 6.º al 7.º (3 h 46 min a 4 h 53 min) | 68 (63–69) |
| 4 | Del 5.º al 6.º (2 h 48 min a 3 h 46 min) | 56 (44–58) |
| 5 | Del 4.º al 5.º (2 h a 2 h 48 min) | 48 (46–49) |

- **Son tiempo de caminadora.** El 10.º renacimiento pide 1.250.000 de `Speed` a 200 por segundo: 104 minutos sin bebida ni burbujas. Las monedas no son lo que falta.
- **El 5.º es el primero que se encuentra un niño.** Es el que más jugadores verán, aunque sea el más corto.

## A qué minuto se ve cada cosa

| Minuto | Qué |
|---|---|
| 1–3 | Las tres primeras especies y rarezas: `Uncommon`, `Common`, `Rare` |
| 4 | Primera mamá |
| 6 | Sam abre su puesto |
| 9 | Primera `Golden`; primera especie de `Swamp`, una bestia perdida |
| 11 | Primera `Epic`; la primera bestia que duerme en la cama despierta más grande |
| 14 | **1.er renacimiento** |
| 16 | Primer Gigante (el segundo, a los 46). Con alguien nuevo en el servidor solo despiertan esos dos |
| 19 | `Swamp` |
| 39 | **2.º renacimiento**, primer carro |
| 45 | Corral lleno (insignia) |
| 59 | `Canyon`, y cinco metas grandes de golpe a los 60 |
| 75 | **3.º** |
| 105–115 | Última de `Canyon`, `Frost` y sus cuatro especies: todo en diez minutos |
| 120 | **4.º**, segundo carro |
| 168 · 226 · 293 | **5.º · 6.º** (tercer carro) **· 7.º** |
| 300 | `Volcano` |
| 307–321 | Sus cuatro especies: todas en un cuarto de hora |
| 324 | `Beast Expert`, la última insignia que no depende de la suerte, y la última meta grande sin renacimiento |
| 372 | **8.º**, cuarto carro |
| 456 | **9.º**, último aspecto del corral |
| 578 | **10.º**, quinto carro |

**Los otros cuatro Gigantes** despiertan cuando todos los del servidor pueden llegar hasta ellos: para quien juega solo o con veteranos ya son estrenos de hoy. En esa partida el
cocodrilo sale hacia el minuto 58, el dragón hacia el 172 y el oso hacia el 305; la salamandra, hacia el 469, en 41 de 60. Los cinco huecos casi no se mueven (118, 83, 66, 56 y 48 min) y con la propuesta los
dos peores quedan igual de bien (77 y 61).

**Por suerte:** `Crystal` llega en 39 de las 60 partidas y `Shadow` en 12. Quien además cazara siempre la bestia de la estrella vería `Crystal` hacia el minuto 38 y `Shadow`, en 36
de 60. Las `Legendary` acortan el 3.º, el 4.º y el 5.º (a 55, 47 y 39 min) a quien juega solo y las coge todas; los dos peores se quedan en 119 y 82.

## Propuesta para los dos peores

**Que las dos mejores bestias de `Volcano` sean el premio de la mitad de cada tramo.** Hoy la `Rare` y la `Epic` se estrenan con cinco minutos de diferencia. Pesando más, piden más
`Speed`: la `Rare` llega a mitad del 8.º al 9.º, y la `Epic`, con la insignia y el premio de `Volcano`, a mitad del 9.º al 10.º.

| Qué cambiaría | Hoy | Propuesta |
|---|---|---|
| Peso de Magma Mumbler (`Rare`), `Config/Beasts` | 5.600 | 36.000 |
| Peso de Obsidian Dreamer (`Epic`), `Config/Beasts` | 7.600 | 55.000 |
| Peso de Eruption King (`Legendary`), `Config/Legendary`: tiene que pesar más que la `Epic` (D81) | 14.000 | 60.000 |
| Sam solo vende bestias de una especie que ya trajiste. Si no, la de esa rareza del bioma anterior | — | Un cambio pequeño en `PeddlerRules.offers`, que hoy no sabe qué has traído: hay que pasárselo. Si no has traído esa rareza de ningún bioma, el estante sale vacío |

| Lo que sale en la simulación | Hoy | Con la propuesta |
|---|---|---|
| Hueco del 9.º al 10.º | 120 min | **78** |
| Hueco del 8.º al 9.º | 84 min | **61** |
| El peor de toda la partida | 120 min | **78** |
| Se completa `Volcano` | 5 h 24 min | 9 h 1 min |
| 10.º renacimiento | 9 h 38 min | 9 h 46 min |

**Las dos partes van juntas.** Solo con los pesos, Sam vende la `Epic` y el peor hueco se queda en 113 min. Solo con la regla de Sam no mejora nada.

**Lo que cuesta:**
- **La `Legendary` de `Volcano` se aleja.** Alguien solo la caza antes del 10.º renacimiento en 31 de 60 partidas, y hoy en 59.
- **Quien no sale a buscar especies nuevas no gana nada.** El jugador que solo va a por el renacimiento pasa de 110 a 131 min en el peor hueco, porque ya no se cruza con la `Rare`.
- **Del 7.º al 8.º** el hueco sube de 48 a 57 min.
- **Quien se arriesga la trae antes.** La simulación espera a la marca `Easy`. Con `Risky`, la `Rare` ya se puede traer al final del 7.º al 8.º y la `Epic` al final del 8.º al 9.º, cerca de una hora
  antes: a ese niño los dos huecos se le parten peor. Con 43.500 y 67.000 no podría, pero la marca `Easy` tardaría más en salir. No se ha simulado.

**Lo que no sirve:**
- **Abrir `Volcano` más tarde:** llena uno de los dos y vacía el tramo del 7.º al 8.º, que dura 79 min. No se ha simulado.
- **Adelantar el quinto carro al 9.º:** llega a la vez que el renacimiento y no parte nada. Aun así, hoy se gana cuando ya no queda nada que hacer con él.
- **Los Gigantes lejanos:** en un servidor con gente nueva no despiertan, y cambiarlo es construir. Quien juega solo ya los ve, y sus dos peores huecos son casi los mismos.

## Cómo se midió

- **El jugador** es el de `tests/balance`, con una diferencia: cuando ya tiene las monedas y solo entrena, sale en cuanto puede traer dormida una especie que le falta. El de siempre se queda en la
  caminadora hasta renacer, y eso no lo hace un niño activo. Usa además Gigantes, Sam, la cama y las mamás, en un servidor donde siempre hay alguien nuevo. No revienta burbujas ni ayuda.
- **Los dos peores huecos no dependen de eso:** salen también con quien solo va a por el renacimiento (110 y 71–72 min) y con quien además revienta burbujas y ayuda (105 y 73, sin contar lo que se estrena
  comprándole a Sam). El 3.º, el 4.º y el 5.º sí cambian de sitio, sobre todo por cuándo se abre `Frost`: a los 106 min aquí y a los 191 con el otro.
- **Cuenta como nuevo:** bioma, especie, rareza, mutación, caminadora, carro, meta grande, Gigante, Sam, cama, mamá e insignia. No cuentan los encargos, los tamaños, el aspecto del corral ni una especie
  repetida con otra mutación.
- **La estrella y las `Legendary`** se calculan aparte, para alguien solo en el servidor. Con ocho jugadores tocan a menos.
- **Con los tres pesos cambiados**, las 1.461 pruebas de `tests/balance` y `tests/shared` siguen en verde. La regla de Sam solo se probó en la simulación.

## No comprobado

- Nadie ha jugado diez horas. Una persona para, se pierde y tarda más: los huecos de verdad serán más largos.
- Cómo se siente una bestia que hay que esperar una hora viendo su marca `Too heavy`. Puede dar ganas o puede cansar.
- Los pesos son un primer valor: se eligieron para que la marca verde salga hacia la mitad del tramo, no se afinaron.

Los guiones y las partidas están en `D:\desa-studio-trabajo\tanda1\x1\ae`; la lámina, también en `D:\desa-studio-trabajo\autonomo\galeria\ae-novedades.png`.
