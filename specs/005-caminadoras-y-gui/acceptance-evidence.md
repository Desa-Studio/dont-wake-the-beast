# Evidencia de aceptación · 005

## Los ocho criterios (madrugada del 2026-12-24)

«Jugado» es en Roblox Studio, con un jugador y casi siempre con un guion que mueve el personaje; los teléfonos y la tableta son el
simulador de Studio. «Prueba» es automática y no cuenta como jugado. Capturas en [jugado/criterios/](jugado/criterios/).

| Criterio | Estado | Qué se vio | Qué falta |
|---|---|---|---|
| **C01** Las once caminadoras | Cumplido en PC y en iPhone 7 simulado | Las once, montadas y entrenando en el juego (02). Las tres más flojas, la 5, la 9 y la 10, rehechas, subidas y vistas otra vez en marcha (09). Al renacer, la cámara gira hacia la nueva (01) y la ventana enseña el antes y el después (08) | La hoja de miniaturas es un render; en el juego, la miniatura se ha visto en la ventana de `Rebirth` y no en las once |
| **C02** Subir, bajar y pasar con el carro | Cumplido con un jugador | Niveles 4 a 10 por los tres lados: 21 de 21 sin engancharse; 0 a 3, vistos antes. Las cinco carretas pegadas a la del nivel 10, vacías: 20 de 20 | Carretas cargadas, joystick o dedo, y otro jugador entrenando encima |
| **C03** La postura de otro jugador | Cumplido con dos clientes en un PC | Un servidor y dos clientes de Studio, el 24 a mediodía: B ve a A entrenar, tirar, capturar, cargar y entregar, en R15 y R6, con las teclas de A (10 y 11). B se para en los cuatro círculos de A y no se abre nada; los carteles de A no existen para B | Dos cuentas en un servidor publicado, con latencia. `Calm` sobre otro jugador. Las carretas 2 a 5 vistas por otro. A más de 170 studs no se dibujan, a propósito |
| **C04** Las cinco carretas a `Volcano` | En parte | Las cinco fueron; la 1, 2, 3 y 4 entregaron su carga. La parada de 17 s con la 3 tenía causa, el morro enganchado en una junta del suelo, y está arreglada (`753a9900`): despacio y con bestias, 3 paradas de 8 cruces antes y 0 de 20 después | La 5 llena perdió sus tres viajes: balance. En la media vuelta y al girar en seco el jugador atraviesa la carreta (D31). |
| **C05** La pantalla en cuatro tamaños | Cumplido en el simulador | Doce casos medidos: en casa, en viaje y entrenando (05 y 06). De tres a seis bestias en teléfono, la jaula ya no llega a la cabeza (07) | Un teléfono y una tableta de verdad. Los viajes de tres a seis se midieron con el jugador quieto y las bestias fingidas |
| **C06** El tutorial desde las ocho parcelas | En parte | Las ocho, siguiendo las flechas hasta la primera entrega, sin atascos: de 30,7 a 46,6 s | De la entrega al final, solo desde la 1. Una persona que no conozca el juego |
| **C07** Los puestos | Cumplido en PC e iPhone 7 simulado | Abren al pararse con las manos vacías. Con carreta o con una bestia en brazos, parado en los cuatro, no se abre nada; entrenando tampoco (solo en PC) | Tableta y mando real |
| **C08** La puerta y la CI | En parte | Puerta completa en verde en la nube sobre `09abccbc`: 3.475 pruebas, 32 saltadas. Esas 32 pasan en Studio sobre `7caa483e`; desde entonces, en `src/` solo cambian los identificadores de la `Neon Cruiser` | La CI de GitHub no ha corrido sobre esta versión: el push está parado a la espera del usuario |

**Coste.** Nuestro código de caminadoras tarda 0,14 ms de media con ocho parcelas en nivel 10, pero uno de cada cien fotogramas pasa del límite
de 0,3 ms, y en esa medida se dibujaban seis de las ocho. Las posturas de ocho cuerpos, unos 0,26 ms. Todo en PC ([rendimiento](../../docs/rendimiento.md)).

## Arreglos de C6 (2026-12-24)

Jugado en Studio en seis turnos: sobre `e43bd88`, `e400db6`, `2098135` (solo la flecha grande), `6f0e5d7`, `a3c76f5` y `753a9900` (solo carretas). Un jugador, PC. Un guion de prueba, fuera de git, empuja la acción de mover de Roblox, aprieta las acciones
del juego y gira la cámara; nunca escribe la posición. En los tramos del tutorial va hacia la flecha del suelo más cercana y, al acabarse, hacia la flecha grande. La compra se hizo con un clic del ratón
simulado. Capturas en [jugado/arreglos/](jugado/arreglos/).

### T007 · La línea del tutorial

| Parcela | Primera captura | Entrega | Andando | Baches | Atascos |
|---|---|---|---|---|---|
| 1 (dos veces) | 26,6 y 22,7 s | 45,8 y 40,5 s | 36,0 y 32,9 s | 5 y 5 | ninguno |
| 2 | 23,2 s | 40,7 s | 32,6 s | 5 | ninguno |
| 3 | 22,2 s | 39,7 s | 31,6 s | 6 | ninguno |
| 4 | 19,0 s | 30,7 s | 23,0 s | 4 | ninguno |
| 5 | 19,6 s | 32,1 s | 24,8 s | 4 | ninguno |
| 6 | 21,1 s | 36,6 s | 27,6 s | 5 | ninguno |
| 7 | 25,1 s | 44,0 s | 34,3 s | 6 | ninguno |
| 8 | 25,5 s | 46,6 s | 38,6 s | 4 | ninguno |

Captura y entrega, desde que arranca el cliente. «Andando», desde que el guion empieza a seguir las flechas hasta la entrega, con un `Calm` en cada viaje, menos en la 4 y la 5, que no lo necesitaron.

- **Las ocho parcelas, jugadas** siguiendo las flechas hasta la primera entrega. De la entrega al último paso solo se jugó desde la 1. Las reglas cubren las ocho, con 20 semillas (`PathRules.spec`).
- **Las flechas rodean** la fuente y el pilar en la ida desde la 8, y pasan por detrás de la caminadora de camino al círculo de `Upgrades` (01 a 04).
- **Último paso:** siguiendo las flechas se llega al círculo, se abre `Upgrades` y el clic compra: de 158 a 58 monedas y tutorial 6 de 6 (05).
- **Círculos:** cruzar andando el centro de `Upgrades` (a 0,2 studs) y el de `Rebirth` (a 0,4), a 18,4 studs por segundo, no abre ninguna ventana.
- **`Swamp`:** entre `x = -8` y `4`, a `z = -685`, todo es sólido: ya no se entra al hueco. **A la vista sigue habiendo una rendija** junto al colmillo (06): cerrarla pide cambiar la malla.

**La flecha grande tapaba la pantalla de cerca** (hallazgo de C3, jugando). No encogía por debajo de su tamaño base. Visto en el juego después del arreglo:

| Dónde | Qué se ve |
|---|---|
| PC, cámara a 46 y a 31 studs | La flecha mide unos 75 píxeles de alto de 823 y deja libre el texto (16 y 17) |
| iPhone 7 simulado, jugador a 13 studs | Pequeña; su punta asoma por debajo del texto, que se lee entero (18) |
| iPhone 7 simulado, junto a la placa, en «Hop on your treadmill!» | Pequeña, sobre la caminadora; es el sitio donde a C3 le tapaba media pantalla (21) |
| A 6,8 studs del destino | Se quita, con el botón `Capture` ya puesto (19) |
| Parado en el círculo de `Rebirth`, en el último paso | Sin flecha con la ventana abierta (20) |

En la primera prueba se quitaba a 10 studs, antes de que saliera el botón de capturar, que sale a 8: por eso ahora es a 7.

### T014 · `Calm` y el corral

| Pedido yendo a | Resbala | Quieto | Empieza | Gasta la carga |
|---|---|---|---|---|
| 20,0 studs/s, con el carro 1 y dos bestias | 2,0 studs | 0,21 s | 0,38 s | 2,56 s |
| 37,9 studs/s, con una bestia | 4,8 | 0,30 s | 0,48 s | 2,69 s |
| 38,3 studs/s, con una bestia | 6,7 | 0,36 s | 0,54 s | 2,70 s |

Los tres se pidieron en el momento de soltar el mando, y ninguno se canceló. En la captura 11, `Calm` en marcha con el jugador quieto.

Corral con 10, 20 y 30 bestias de varias etapas, con una o dos `Large` en los dos últimos: en las capturas, ninguna encima de otra, quietas ni paseando (07 a 10 y 15). Con 30, el paseo dura unos 9 s
y el descanso otros tantos.

### T021 · Recorridos

**Primera partida (E01)**, perfil nuevo, parcela 1. Segundos desde que arranca el cliente:

| Paso | Segundo |
|---|---|
| Primera captura | 22,7 |
| **La entrega** (5 baches y 1 `Calm`) | **40,5** (antes 42,0) |
| Cobra | 41,8 |
| Termina en la caminadora | 122,1, con unos 48 s perdidos por el guion |
| Captura la segunda | 145,9 |
| La entrega (2 `Calm`) | 181,5 |
| Compra la mejora; tutorial 6 de 6 | 191,7; unos 144 sin esos 48 s |

El guion pulsó `E` antes de llegar a la caminadora y esperó 45 s de más. No es un fallo del juego.

**Viaje a pie (E02)**, `Speed` 0, sin `Calm` ni esquivar, desde la parcela 2: tres viajes de unos 19 s de vuelta. Barra al llegar: 50,4 · 35,4 · 19,0, con 2, 4 y 6 baches. Las tres, dormidas.

**Carros.** Sembrado como en la noche anterior: renacimientos, etapas, `Speed` y mejoras al máximo (5 `Calm`). Parcela 1, sin esquivar baches.

| Carro | Renacimientos y `Speed` | Etapa | Carga | Ida y vuelta (antes) | Vuelta (antes) | Baches | Barras al entregar | Resultado |
|---|---|---|---|---|---|---|---|---|
| 1 | 2, 5.400 | `Canyon` | 2 | 100 s (102) | 65 s (63) | 11 | 53,4 · 58,4 | 2 entregadas |
| 1 | igual | `Volcano` | 2 | 212 s | 158 s | 12 y 1 embestida | 35,1 · 68,6 | 2 entregadas |
| 2 | 4, 10.800 | `Frost` | 3 | 167 s (171) | 120 s (120) | 11 | de 8,7 a 38,9 | 3 entregadas |
| 2 | igual | `Volcano` | 3 | 204 s | 149 s | 11 y 1 embestida | de 8,9 a 41,7 | 3 entregadas |
| 3 | 6, 27.000 | `Volcano` | 4 | 199 s (207) | 140 s (145) | 14 | de 6,3 a 39,3 | 4 entregadas |
| 3 | igual | `Volcano` | 4 | — | — | 11 y 2 embestidas | — | **rota en la plaza, tras 17 s parada** |
| 3 | igual | `Volcano` | 4 | 211 s | 141 s | 17 | de 4,9 a 11,3 | 4 entregadas |
| 4 | 8, 40.500 | `Volcano` | 5 | 208 s (207) | 144 s (144) | 14 y 1 embestida | tres en 0 · 0,5 · 2,7 | 5 entregadas |
| 4 | igual | `Volcano` | 5 | 193 s | 135 s | 10 | de 22,3 a 29,4 | 5 entregadas |
| 4 | igual | `Volcano` | 5 | 193 s | 134 s | 11 | de 18,1 a 25,8 | 5 entregadas |
| 5 | 10, 54.000 | `Canyon` | 6 | 93 s (115) | 45 s (59) | 9 | de 22,9 a 53,7 | 6 entregadas |
| 5 | igual | `Frost` | 6 | 142 s (164) | 80 s (94) | 9 y 1 embestida | de 10,9 a 31,5 | 6 entregadas |
| 5 | igual | `Volcano` | 6 | 220 s | 138 s | 17 | — | **rota unos 5 s antes de llegar a casa** |

- **Carro 4 lleno en `Volcano`, tres viajes:** despiertas al llegar, 3 de 5, 0 de 5 y 0 de 5. En el primero, tres de las cinco despertaron antes de entrar. Dentro de la zona hubo que calmarlas de una en una, 13 s más, y contaron las cinco. La vez anterior llegaron dormidas,
  de 4,6 a 12,8; en ese viaje hubo una embestida y una `Uncommon`; en los otros dos, cinco `Common` y ninguna embestida.
- **Carretas 1 y 2 en `Volcano`:** sembradas. En una partida normal esa etapa se compra entre el 7.º y el 8.º renacimiento.
- **Carro 5 lleno en `Volcano`:** un viaje, perdido. Llevaba dos `Rare`, dos `Uncommon` y dos `Common`, gastó los cinco `Calm` en los primeros 72 s de vuelta y pisó 17 baches sin esquivar ninguno. En `docs/balance.md`, cargando
  también `Risky`, ese carro llega entero el 72 % de las veces. Un viaje no lo confirma ni lo desmiente.
- **La parada de 17 s del carro 3:** en el primer viaje sobre `a3c76f5`, el jugador quedó quieto en (-71, -55) hasta que la jaula se rompió. C4 encontró la causa: el morro de la carreta se engancha en la junta del suelo,
  en `z = -60`. Arreglado en `753a9900`; la comprobación, abajo.
- **Los demás atascos con carro:** ninguno. Los avisos de 1 s fueron paradas del guion para usar `Calm`.
- **Nada atraviesa al jugador ni tapa la cámara (C04):** con la cámara del juego girada hacia donde anda, cuatro veces por segundo en la vuelta, se mira si la caja de alguna pieza de la carreta o de la carga contiene la cabeza o el pecho,
  o queda entre la cabeza y la cámara. Las cajas abultan más que la pieza.

  | Carro | Miradas | Atraviesa | Tapa |
  |---|---|---|---|
  | 1 (25) | 604 | 0 | 0 |
  | 2 (26) | 568 | 0 | 0 |
  | 3, dos viajes (27) | 585 y 529 | 0 y 3 | 0 y 0 |
  | 4 lleno, tramo corto (28) | 103 | 0 | 0 |
  | 5 (29 y 30) | 520 | 0 | 152 |

  Las 152 del carro 5 son de la caja de su cuerpo; en un tramo corto repetido, la línea entraba unos 0,2 studs bajo el techo de esa caja. En las capturas, con las seis dormidas y con las seis despiertas, el jugador se ve por delante, pero ninguna es de un instante marcado.
  Las 3 del carro 3 tampoco se vieron.
- **El decorado sí tapa:** al pasar junto a una farola de `Meadow`, en (-21, -142), queda entre la cámara y el jugador y lo esconde (31). La cámara no la esquiva porque los sólidos del mapa llevan `CanQuery = false`.
- **Con el arreglo de C4 (`753a9900`),** todos cruzan las dos juntas del suelo, `z = -60` y `z = 0`, sin pararse:

  | Carro y etapa | Ida y vuelta (antes) | Vuelta (antes) | Baches (antes) | Embestidas (antes) | Velocidad en las juntas | Resultado |
  |---|---|---|---|---|---|---|
  | 3 lleno, `Volcano` | 203 s (211 y 199) | 139 s (141 y 140) | 14 (17 y 14) | 0 (0 y 0) | 13 y 14 studs/s | 4 entregadas, de 7,1 a 26,6 |
  | 5 lleno, `Volcano`, recto, `Calm` tarde | 219 s (220) | 149 s (138) | 14 (17) | 0 (0) | 12 y 15 | **rota unos 3 s después de llegar**, con las seis despiertas y sin `Calm` |
  | 5 lleno, `Volcano`, esquivando | 253 s | 184 s | 9 | 1 | 43 y 43, ya sin carreta | **rota por el camino**, antes de la plaza |
  | 1 lleno, `Meadow` | 22 s | 9 s | 5 | 0 | 40 y 35 | 2 entregadas, 64,8 · 70,1 |

  El 3 cruzó por el mismo sitio de la parada, `x = -71,8`, y con la partida pasada antes por los niveles 1 y 2.
- **Control del arreglo:** carro 3 con cuatro bestias, a unos 5 studs por segundo, cruzando `z = -60`. Quitando los patines en la copia de prueba, 3 paradas en 8 cruces, con el morro en `z = -60,0` a `-59,7`; con ellos, 0 en 20.
  A paso normal, 13,6 a 16, no se paró ni con patines ni sin ellos (18 cruces cada uno), así que los viajes limpios, solos, no probarían el arreglo.
- **Aspecto con los patines:** en las capturas de C4, con los carros 1 y 5 vacíos, las ruedas tocan el suelo y los patines no se ven (32 y 33).
- **Carro 5 lleno en `Volcano`, tres viajes perdidos de tres:** `Calm` pronto, `Calm` tarde y esquivando. Esquivar no compensó con este guion: 9 baches en vez de 14, pero 35 s más de vuelta. Un jugador puede rodearlos mejor. Es balance; no se tocó.
- **Al girar en seco, la carreta pasa por encima del jugador:** en el viaje en zigzag, 205 de 697 miradas la marcaron atravesándolo. En los viajes rectos con el arreglo, 3 de 527 (carro 3), 0 de 563 (carro 5) y 2 de 21 (carro 1).
  Las carretas no chocan con los personajes a propósito. No se vio en captura, ni se midió el mismo zigzag sin el arreglo.
- **Romper:** carro 1, dos bestias de `Swamp` sin `Calm`. Despiertas las dos, la jaula aguantó 13 s más; saltan las piezas, salen `Your cart broke!` y `Go home to fix it`, y se pierden las dos (22).
- **Arreglo gratis:** en casa, `Free fix in 20s`; la carreta vuelve enganchada, con la jaula llena y sin cobrar (23).
- **Arreglo de pago:** carro 4, `Fix now (450,000)` con un clic: de 1.000.000 a 550.000 monedas, y vuelve al momento con la jaula a 375 de 375 (24).
- **A la vista de C7:** `Fix now` solo sale junto al sitio donde se aparca la carreta. Quien espera en otro punto de su parcela ve la cuenta atrás, pero no sabe que puede pagar.

### Sin probar

- El carro 5 en `Volcano` con carga más ligera, o esquivando como lo haría una persona.
- El carro 4 a `Volcano` entero con la medida de la cámara: solo un tramo corto, lleno.
- Uno, dos o tres viajes por carro y etapa: son muestras, no porcentajes.
- Móvil, mando, teclas reales y más de un jugador.
- La captura de `Swamp` antes del cambio.

### Fallos encontrados

La parada de 17 s del carro 3 (arriba, en T021), arreglada por C4 en `753a9900`. En el primer turno, cuatro texturas de las caminadoras 2 y 3 dieron «No asset content representation found»: según C1, a C2 le salió la misma línea con las 22 texturas y todas se
ven bien en sus capturas.
