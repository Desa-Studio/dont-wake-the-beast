# 009 · X A, B y E juntas: qué hacen al ritmo

> **Recorte del 2026-12-25 (X-D03).** Con más partidas, quien lo hacía todo bajaba de los 2.100 s del segundo renacimiento en 14 de 300, y con las burbujas solas en 10 de
> 320. Desde entonces las burbujas de las dos primeras caminadoras dan menos. Lo que sigue se midió antes del recorte, salvo «Después del recorte».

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
| X-D01 (sustituida por X-D03) | No se toca ningún número de A, B ni E | Todo cabe en los topes del encargo | `Config/Treadmill.Bubbles`: `Share` es lo que más mueve |
| X-D02 | Una prueba no deja que las tres juntas adelanten un renacimiento más del 15 % | Con burbujas del 20 % falla | `SHARE` en `tests/balance/Extras.spec` |

## Después del recorte

| Id | Decisión | Por qué | Deshacerla |
|---|---|---|---|
| X-D03 | En las dos primeras caminadoras cada burbuja da el 5,5 % de lo entrenado, `+1` y `+3`. Desde el segundo renacimiento, el 15 % de siempre (`+12`, `+18`…) | Es el recorte más pequeño de los probados que deja el segundo renacimiento en 2.100 s o más en todas las partidas. Los encargos no influyen: empiezan después | `FirstShare` y `FirstLevels` en `Config/Treadmill.Bubbles` |

Cien semillas en las parcelas 1, 4 y 8, con todas las burbujas, los encargos y la ayuda al máximo:

| Burbujas | 2.º renacimiento, el más rápido | Por debajo de 2.100 s |
|---|---|---|
| 15 % en todas (antes) | 1.952 s | 14 de 300 |
| 14 % en todas | 1.979 s | 5 de 300 |
| 5,5 % en las dos primeras | 2.104 s | ninguna |
| Lo mismo, más estrellas, gigantes y llegar por los pelos (spec 007) | 2.117 s | ninguna |

- **Quien lo hace todo se adelanta ahora** un 2 % en el 1.º, un 3 % en el 2.º, un 7 % en el 3.º y entre un 9 % y un 12 % del 4.º al 10.º (medianas, ocho semillas).
- **Lo que se pierde:** en los primeros 40 minutos la burbuja es más un gesto que un premio.
- **Queda una excepción en el primer renacimiento:** la semilla 9, la de más suerte de las cien, baja de 720 s (676). Con la ayuda sola y sin burbujas ya bajaba a 689, y
  `Together.spec` ya la acepta.
- `tests/balance/Extras.spec` vigila el suelo con las siete semillas más rápidas, en tres parcelas.

## El mercader (K), la mamá (L) y la cama (P)

Simulador de `tests/balance`: ocho semillas la partida entera, y cien en las parcelas 1 y 4 para el suelo de 2.100 s. El código de K es el de `tanda-1`; L y P se simulan con
sus números (`g1-gigante` y `j3-casa`). Este modelo no está en el repositorio. Cambio de cada renacimiento frente a quien no usa nada:

| | 1.º | 2.º | 4.º | 10.º | 2.º por debajo de 2.100 s |
|---|---|---|---|---|---|
| K, compra todo lo que puede | −3,0 % | −4,8 % | −5,7 % | −4,8 % | 3 de 200 (2.077) |
| K, solo la bebida | −3,0 % | −4,8 % | −4,6 % | −2,5 % | 1 de 200 (2.081) |
| K, solo el `Speed` | +1,1 % | +0,4 % | −0,9 % | −0,7 % | ninguna |
| L, escapa limpio siempre que viene | 0 | 0 | 0 | 0 | ninguna |
| P, una hora de juego al día | 0 | 0 | 0 | −0,5 % | ninguna |
| A, B y E con K entero | −6,5 % | −9,1 % | −15,8 % | −16,3 % | 20 de 200 (2.004) |
| Lo mismo, con el estante barato desde el 2.º renacimiento | −0,6 % | −2,9 % | −12,8 % | −15,7 % | ninguna (2.126) |
| Eso más L y P | −0,6 % | −2,9 % | −13,6 % | −16,0 % | ninguna (2.126) |

- **K necesita un recorte si se quiere respetar el suelo:** que el estante barato (bebida y `Speed`) no venda hasta el segundo renacimiento. Desde el primero no basta: 8 de 200.
  Las bestias que vende no son el problema.
- **La bebida de la tienda ya se salta el suelo desde antes:** quien la compra siempre que puede, a su precio, hace el segundo a los 1.759 s de mediana. `docs/balance.md` fija
  los plazos sin contarla. Es una decisión aparte.
- **P no mueve el ritmo:** lo más en una partida es un 2,2 %.
- **L no hace perder bestias a un jugador nuevo.** Veinte partidas de 40 minutos contra el servidor, con y sin ella, de quien va andando, esquiva los baches y usa `Calm`: 34 mamás en
  diez partidas y ninguna bestia perdida. Uno avanzado, 34 mamás y 5 perdidas en vez de 4. Dos bocados se quedan. El premio de 15 s no acelera a nadie más de un 0,6 % desde
  el segundo renacimiento.

## Pruebas

- `tests/balance/Extras.spec`: el tope de X-D02, y que nadie que lo haga todo llegue más tarde.
- `tests/playtest`: un jugador que revienta burbujas, hace encargos, cobra metas y ayuda, contra el servidor entero. Los falsos ya sacan la carreta.
- La revisión con contexto limpio encontró un fallo que invalidaba las primeras cifras: los jugadores creían que toda bestia pesaba la mitad, como en una carreta. Todo lo de
  esta nota se midió después de arreglarlo.

## Qué falta

- Repetir el «igual, al segundo» con los encargos nuevos: esa comparación es de antes de que cambiaran. Después también cambió el mercado, y solo por eso ya no saldría idéntico.
- La mamá con un jugador que pise baches o no use `Calm`, y en `Frost` y `Volcano`.
- El segundo renacimiento en el servidor mezclado con más partidas.
- Personas: si ocho burbujas por minuto cansan.
