# 010 · Q Ayudar siempre se puede, y se cuenta

Sale de las fichas H27 y H28 de jugar a 99 Nights in the Forest. Sigue a `009-primer-ciclo/b-ayudar.md`.

## Qué se quería

Que quien gastó sus `Calm` en su viaje pueda ayudar igual, y que un rescate de verdad lo sepa todo el servidor.

## Criterios

| Id | Criterio |
|---|---|
| Q-C01 | Una vez por minuto, calmar la bestia de otro no gasta carga, aunque se tengan. Con 0 cargas también se puede, y se sigue con 0 |
| Q-C02 | Dentro de ese minuto, ayudar gasta una carga; sin cargas, el servidor lo niega con `no_charges` |
| Q-C03 | La propia bestia gasta carga siempre |
| Q-C04 | El botón dice `Help FREE` con la gratis lista; `Help x2` con cargas; sin nada, `Help in 34s`, apagado. En teléfono, `FREE!` y `0:34`: no cabe más con letra legible |
| Q-C05 | La marca `Help!` sale también a quien solo tiene la gratis |
| Q-C06 | Salir y volver a entrar en el mismo servidor no adelanta la gratis. Una ayuda que se corta no la gasta |
| Q-C07 | Si la ayuda llega con 6 s o menos, los demás jugadores leen `Maya saved Leo's Snorehorn!`. Los dos de la historia no: ya leen lo suyo |
| Q-C08 | Una línea por minuto en todo el servidor, y la misma pareja, en cualquier sentido, una cada 10 minutos |
| Q-C09 | No sale en el primer viaje de un jugador nuevo, ni encima de una orden, de un aviso del viaje o de una noticia que ya se está diciendo |

## Decisiones

Provisionales, tomadas el 2026-12-25 con la autonomía que el usuario dio al orquestador. Los números, en `Config/Help`.

- **Q-D01 · La gratis se gasta antes que las cargas.** Así nadie pierde su `Calm` por ser amable. Cambia D23, B-C01 y B-C02. *Deshacerla:* `FreeSeconds`.
- **Q-D02 · El premio y sus topes no cambian.** Una ayuda gratis paga lo mismo que una con carga, y siguen contando 3 cada 10 minutos.
- **Q-D03 · La gratis vive en el servidor, por jugador, y no en el perfil.** Como los topes del premio (B-D07).
- **Q-D04 · El rescate se cuenta solo si había peligro.** Con la barra parada por la noche, por el Gigante o por estar ya en casa, la bestia no se iba a despertar.
- **Q-D05 · La línea del rescate es la última de las noticias.** Una bestia rara que aparece importa más a quien lee, y si espera más de 6 s ya no se dice.
- **Q-D06 · Junto al Gigante, a quien no le quedan cargas el botón le sirve para calmarlo.** La gratis no se lo quita: esa ayuda es de un minuto y el Gigante es de todos.
- **Q-D07 · `Stand still!` sale cada vez que empieza una ayuda.** Con un límite de tiempo, una ayuda cortada y repetida dejaba a quien lleva la bestia sin ninguna orden, porque el aviso de peligro calla mientras alguien ayuda. Cambia lo que decía `SayAgainSeconds`, que ya no existe.
- **Q-D08 · Una sola marca `Help!`, sobre el más cercano.** Cambia a otro solo si está 5 studs más cerca (`SwapStuds`), para que no salte entre dos.
- **Q-D09 · La ayuda se pide a 8 studs y empieza y sigue a lo que el otro corre en 2,5 s, con 20 de mínimo.** Quien ayuda tarda en pararse y el otro sigue corriendo: con 8 también al empezar, muchas pulsaciones no hacían nada; y a 35 studs por segundo, 20 se cruzan en medio segundo (visto por Q1 con dos clientes). El alcance se fija al pedir la ayuda y no pasa de los 150 studs a que se ve la marca. *Deshacerla:* `KeepSeconds`.
- **Q-D10 · El servidor acepta la petición a 8 studs más lo que el otro corre en 0,75 s (`LagSeconds`).** Cada pantalla dibuja a los demás un poco atrasados: con el botón a la vista, el servidor ya veía 10 u 11 studs a paso de nuevo y 15 a 17 a 35 studs por segundo, y contestaba `Get closer to help!` (visto por Q1 con tres clientes). El botón sigue saliendo a 8.
- **Q-D11 · Quien pulsa durante la espera de la ayuda gratis la lee.** `Help in 34s`, lo mismo que dice su botón, y no `Out of Calm!`: no hace falta volver a casa.
- **Q-D12 · Una marca `Help!` que pasó bajo un panel vuelve tras tres miradas despejada, unos 0,75 s.** Así no parpadea con el amigo justo en el borde.

## Límite conocido

- Quien pide la ayuda corriendo deja de ver el botón hasta que se para, 1,8 s como mucho, si soltó el botón y el otro ya pasó de 8 studs. La ayuda empieza igual.
