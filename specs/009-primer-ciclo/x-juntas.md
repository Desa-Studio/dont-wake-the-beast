# 009 · X A, B y E juntas: qué hacen al ritmo

> **Suelo de los dos primeros renacimientos (X-D04, decisión del orquestador, 2026-12-25).** Quien juega activo sin extras: 720 y 2.100 s, como siempre. Quien lo hace todo:
> 650 y 1.900 s. Las burbujas dan el 15 % desde la primera caminadora.

Rama `x1-rojo`, 2026-12-25. Objetivos (A), ayudar (B) y burbujas (E) medidos a la vez. El mercader (K), la mamá (L) y la cama (P) se midieron después. La primera entrega no cambiaba nada
del juego.

## Respuesta

- **Quien no usa nada, jugando solo, queda igual, al segundo:** ocho partidas de 4 h 35 min con el código de antes de A, B y E y con el de después dan los
  mismos seis renacimientos.
- **Quien no usa nada y juega con siete que lo usan todo** tarda de media un 2,6 % más en su primer renacimiento (±2,1 %, 128 partidas). El tope es el 5 %.
- **Quien lo hace todo renace entre un 7 % y un 12 % antes,** según el renacimiento y el simulador. Casi todo es de las burbujas. Entrenar va como mucho un 15 % más rápido, el tope de E.
- **Nada se desordena:** los biomas se abren en su sitio y los dos primeros renacimientos caen en su plazo (12–18 y 35–45 min).

## Cuánto se adelanta quien usa cada cosa

Jugadores falsos contra el servidor entero, solos, ocho semillas. Mediana del cambio de cada renacimiento frente a quien no usa nada:

| | 1.º | 2.º | 3.º | 4.º | 5.º | 6.º |
|---|---|---|---|---|---|---|
| Todo, con los encargos nuevos | −9,2 % | −9,1 % | −10,4 % | −11,4 % | −11,2 % | −10,9 % |
| Solo burbujas | −3,3 % | −7,9 % | −9,7 % | −9,4 % | −9,8 % | −10,1 % |
| Solo metas y encargos (los de antes) | 0 | 0 | −0,1 % | −0,8 % | −0,2 % | −0,4 % |
| Solo ayudar | 0 | −0,1 % | −1,0 % | −1,3 % | −1,2 % | −1,4 % |

En tiempo, quien lo hace todo pasa de 957 a 858 s en el 1.º, de 2.575 a 2.332 en el 2.º y de 15.963 a 14.262 en el 6.º. En esas 4 h 35 min hace unos 34 encargos y
revienta unas 1.500 burbujas.

La partida entera, con el simulador de `tests/balance` (ocho semillas): el 10.º renacimiento llega a las 9 h 15 min en vez de a las 10 h 32 min, un 12,0 % antes. El
mayor adelanto de una partida es un 13,5 %, en el 1.º.

## En el mismo servidor

Uno que no usa nada y siete que sí, frente a ocho que no usan nada. Primer renacimiento, la misma semilla y el mismo sitio en los dos casos:

| Partidas | Cambio de quien no usa nada |
|---|---|
| Las 32 primeras | +6,0 % (±4,1) |
| Otras 96, para salir de dudas | +1,5 % (±2,5) |
| Las 128 | +2,6 % (±2,1) |
| Las 96, si los siete solo usan burbujas | +1,9 % (±2,6) |

- El efecto es pequeño, pero puede ser real. Trae las mismas bestias (22,7 y 22,5); que sean peores, porque los otros llegan antes a las buenas, es una hipótesis.
- Los siete van un 5,1 % antes, y no un 9 %, porque se quitan bestias entre ellos.
- **Con ocho en el servidor el primer renacimiento ya iba justo:** cae en plazo el 68 % de las veces, y el 57 % si los otros siete lo usan todo.
- El segundo, en las 32 primeras y contando solo a los que llegaron en 47 min: +1,5 % (±2,1).

## Qué se supone

- Ayudar se paga siempre al máximo, tres veces cada 10 min y sin gastar tiempo. De verdad da menos.
- Las burbujas se revientan todas. Una persona falla algunas.
- Los encargos se hacen de verdad: elige las bestias que piden, camina hasta el gigante, entrena y compra.
- No compra nada con Robux.

## Decisión

| Id | Decisión | Por qué | Deshacerla |
|---|---|---|---|
| X-D01 | No se toca ningún número de A, B ni E | Todo cabe en los topes del encargo | `Config/Treadmill.Bubbles`: `Share` es lo que más mueve |
| X-D02 | Una prueba no deja que las tres juntas adelanten un renacimiento más del 15 % | Con burbujas del 20 % falla | `SHARE` en `tests/balance/Extras.spec` |

## El suelo de los dos primeros renacimientos

| Id | Decisión | Por qué | Deshacerla |
|---|---|---|---|
| X-D03 (retirada, nunca llegó a `tanda-1`) | Las burbujas de las dos primeras caminadoras daban `+1` y `+3`, para que nadie hiciera el segundo renacimiento antes de 2.100 s | — | — |
| X-D04 (del orquestador) | La burbuja da el 15 % desde el primer nivel, `+5` y `+8`. Quien lo hace todo puede llegar antes: 650 s en el primero y 1.900 en el segundo | Los primeros 40 minutos son cuando un niño decide si se queda, y una burbuja que da `+1` le dice que no vale la pena tocarla | `FLOORS` en `tests/balance/Extras.spec`; `Config/Treadmill.Bubbles` |

Cien semillas en las parcelas 1, 4 y 8, con todas las burbujas, los encargos y la ayuda al máximo:

- **Primer renacimiento:** mediana 801 s. Solo una partida de 300 baja de 650: la semilla 9 en la parcela 4, 630 s. Es la de más suerte, y `Together.spec` ya la acepta. La
  prueba la nombra; cualquier otra que baje falla.
- **Segundo:** mediana 2.191 s y la más rápida, 1.952.

## El mercader (K), la mamá (L) y la cama (P)

Simulador de `tests/balance`: ocho semillas la partida entera, y cien en las parcelas 1, 4 y 8 para los suelos. El código de K es el de `tanda-1`; L y P se simulan con sus números
(`g1-gigante` y `j3-casa`). Los tres ya se vigilan en `tests/balance` (`PeddlerSim`, `MotherSim` y `DreamSim`, de J3); la tabla salió de un modelo anterior. Cambio de cada renacimiento frente a quien no usa nada:

| | 1.º | 2.º | 4.º | 10.º | 1.º antes de 650 s | 2.º antes de 1.900 s |
|---|---|---|---|---|---|---|
| A, B y E | −7,0 % | −9,4 % | −11,3 % | −12,0 % | 1 de 300 | ninguna |
| K solo, compra todo lo que puede | −3,0 % | −4,8 % | −5,7 % | −4,8 % | 2 (608) | ninguna |
| L sola, escapando siempre limpio | 0 | 0 | 0 | 0 | ninguna | ninguna |
| P sola, una hora de juego al día | 0 | 0 | 0 | −0,5 % | ninguna | ninguna |
| A, B, E y K | −9,5 % | −13,8 % | −17,5 % | −16,7 % | 11 (525) | 2 (1.840) |
| A, B, E y K, sin la bebida hasta el 2.º renacimiento | −6,1 % | −9,8 % | −15,9 % | −16,0 % | ninguna (655) | ninguna (1.932) |
| A, B, E, K, L y P, sin bebida ni `Speed` hasta el 2.º | −6,1 % | −9,8 % | −15,8 % | −16,7 % | ninguna (655) | ninguna (1.977) |

| Id | Decisión del orquestador | Por qué | Deshacerla |
|---|---|---|---|
| X-D05 | Con todo junto, ningún renacimiento se adelanta más de un 20 % | Quien lo usa todo merece ir por delante, no jugar otro juego | `TOP_SHARE` en `tests/balance/Extras.spec` |
| X-D06 | El mercader se queda como está | Un puesto que no te vende nada durante 40 minutos sería peor. **Se decidió con 2.004 s como partida más rápida, medida con las burbujas recortadas; con las enteras son 1.840** | `Config/Peddler` |
| X-D07 | La `Energy Drink` por monedas se queda | Es en qué gastar lo que sobra, y los plazos se fijaron sin contarla | `docs/balance.md` |
| X-D08 | La mamá y la cama, sin cambios | No mueven el ritmo | — |

- **Con el modelo del repositorio y la cama puesta,** 12 de 300 partidas quedan por debajo del primer suelo (525 s la más rápida) y 2 del segundo (1.840). El adelanto medio va
  del 10 % al 17 %. En veinte partidas enteras, un renacimiento de 200 pasa del tope de X-D05: un 20,02 %.
- **K se salta los suelos por la bebida a mitad de precio.** El recorte más pequeño que los respeta es que no la venda hasta el segundo renacimiento; el `Speed` y las bestias pueden
  seguir desde el principio. No se ha hecho (X-D06).
- **La bebida de la tienda ya se los salta desde antes:** quien la compra siempre que puede, a su precio, hace el segundo a los 1.759 s de mediana. `docs/balance.md` fija los
  plazos sin contarla (X-D07).
- **Con K, algún bioma se abre un renacimiento antes o después de su sitio** en dos a cinco de las ocho partidas enteras. No bloquea nada.
- **P no mueve el ritmo:** lo más en una partida es un 2,2 %.
- **L, con el modelo del repositorio** (`MotherSim`: escapa siempre limpio, unas 27 mamás en diez renacimientos): en veinte partidas enteras adelanta de media un 1,2 % el primer
  renacimiento y nada los demás. En la partida que más, un 9,7 % el primero: cobra 15 s de su primera `Rare` cuando aún no tiene casi nada. Con todo junto, el adelanto medio sigue entre
  el 10 % y el 17 %, y pasan del tope de X-D05 2 renacimientos de 200 en vez de 1 (el mayor, un 20,1 %).
- **L no hace perder bestias a un jugador nuevo.** Partidas de 40 minutos contra el servidor, con y sin ella, de quien va andando, esquiva los baches y usa `Calm`: 34 mamás en diez
  partidas y ninguna bestia perdida. Uno avanzado, otras 34 mamás y 5 perdidas en vez de 4. Dos bocados se quedan.

## Pruebas

- `tests/balance/Extras.spec`: el tope de X-D02, y que nadie que lo haga todo llegue más tarde.
- `tests/balance/Extras.spec`, con `PeddlerSim`, `DreamSim` y `MotherSim`: el tope de X-D05, que las mamás salen (la primera, en `Meadow`) y que el mercader vende de todo, cada cosa una vez por visita. Los suelos con el mercader no se vigilan: hoy no se cumplen.
- `tests/playtest`: un jugador que revienta burbujas, hace encargos, cobra metas y ayuda, contra el servidor entero. Los falsos ya sacan la carreta.
- La revisión con contexto limpio encontró un fallo que invalidaba las primeras cifras: los jugadores creían que toda bestia pesaba la mitad, como en una carreta. Todo lo de
  esta nota se midió después de arreglarlo.

## Qué falta

- Repetir el «igual, al segundo» con los encargos nuevos: esa comparación es de antes de que cambiaran. Después también cambió el mercado, y solo por eso ya no saldría idéntico.
- La mamá con un jugador que pise baches o no use `Calm`, y en `Frost` y `Volcano`.
- El segundo renacimiento en el servidor mezclado con más partidas.
- Personas: si ocho burbujas por minuto cansan.
