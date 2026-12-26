# 012 · AM La ayuda callada

Sigue a `009-primer-ciclo/b-ayudar.md` y `010-segundo-ciclo/q-ayudar.md`.

## Qué se quería

Que ayudar a un amigo que corre se pueda intentar las veces que haga falta, sin que los intentos que no llegan a nada interrumpan a quien lleva la bestia.

## Criterios

| Id | Criterio |
|---|---|
| AM-C01 | Las tres primeras ayudas de una persona a otra avisan como siempre: `Stand still!`, y la orden de peligro se calla mientras duran |
| AM-C02 | Si esas tres quedan sin completar en 30 s, sea quien sea el que se movió, las siguientes son calladas: quien lleva la bestia no lee `Stand still!`, ve caer su barra y le sigue saliendo su orden de peligro |
| AM-C03 | Una ayuda callada vale igual: el servidor para la barra, también si la bestia estaba a punto de despertar, y la sube al completarse; da las gracias a los dos y paga lo mismo |
| AM-C04 | Vuelven a avisar cuando una se completa, o a los 30 s de la última sin completar |
| AM-C05 | Es por pareja: los demás amigos avisan igual, también a la vez. Salir y volver a entrar no lo borra |
| AM-C06 | A quien ayuda no se le hace esperar, y su pantalla no cambia |

## Decisiones

Provisionales, tomadas el 2026-12-25 con la autonomía que el usuario dio al orquestador. Los números, en `Config/Help`.

- **AM-D01 · Se quita la espera de 30 s por pareja (B-D10).** Con los avisos callados ya no hace falta, y castigaba a quien de verdad quería ayudar. Con ella se van la cuenta atrás por persona del botón, el estado `helpPauses` y la distinción entre quién cortó la ayuda (`RanStuds`).
- **AM-D02 · Lo decide el servidor al empezar cada ayuda.** Una que empezó avisando no se calla a medias. *Deshacerla:* `MissesAllowed` y `MissesSeconds`.
- **AM-D04 · En una ayuda callada, la barra se le ve caer a quien la lleva.** El servidor la tiene parada, pero si la ayuda se corta se cobra lo que no cayó (D59), así que lo que ve es lo que tendrá. Con la barra parada en pantalla, la orden de peligro se callaba igual. Si se completa, la barra sube de golpe.
- **AM-D03 · Cuenta toda ayuda que no se completa.** También si la bestia se entrega o quien ayuda se va: tres en 30 s son raras, y callar no quita nada a nadie.
- **AM-D05 · El segundo después de una calma que acaba bien, el botón se ve apagado y la orden de pulsarlo espera.** Pulsar no pide nada, para no
  gastar otra carga sin querer. El botón vuelve en el mismo fotograma en que pulsar hace algo, así que `Stop! Press Calm!` nunca sale con él apagado.
- **AM-D06 · Una calma acabó bien si se pagó,** con una carga o con la ayuda gratis. Sin pagarse, acabó bien si llegó a su hora y ya no hacía falta:
  las barras propias llenas o, al ayudar, la bestia del otro dormida (`Mood`). El reloj solo no la distingue de una cortada justo al final.
- **AM-D07 · El segundo de espera no vale para otro jugador en peligro.** Para el que se acaba de ayudar sí, aunque su bestia parezca aún inquieta: el
  servidor pone el `Mood` unas veces por segundo, y otra pulsación gastaría otra carga.

## Medido (2026-12-25)

Con los módulos reales del servidor y jugadores simulados:

| | Antes | Ahora |
|---|---|---|
| 40 s de ayudas que no llegan a nada, a quien corre a 14, 16 o 24 studs por segundo | 20 a 22 avisos, 16 a 18 s sin su orden de peligro | 2 o 3 avisos, menos de 3 s sin ella (contando también la barra parada en pantalla) |
| Lo mismo a quien está parado | 3 avisos, y esperar 30 s | 3 avisos, sin esperar |
| 16 persecuciones de buena fe, a 16, 24 y 35 studs por segundo | 7 completan alguna ayuda, la primera entre 2,5 y 3,0 s | Las mismas 7, con las mismas ayudas y al mismo tiempo |
