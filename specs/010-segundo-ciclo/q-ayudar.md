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
- **Q-D06 · Junto al Gigante, a quien no le quedan cargas el botón le sirve para calmarlo.** La gratis no se lo quita: esa ayuda es de un minuto y el
  Gigante es de todos.
- **Q-D02 · El premio y sus topes no cambian.** Una ayuda gratis paga lo mismo que una con carga, y siguen contando 3 cada 10 minutos.
- **Q-D03 · La gratis vive en el servidor, por jugador, y no en el perfil.** Como los topes del premio (B-D07).
- **Q-D04 · El rescate se cuenta solo si había peligro.** Con la barra parada por la noche, por el Gigante o por estar ya en casa, la bestia no se iba a despertar.
- **Q-D05 · La línea del rescate es la última de las noticias.** Una bestia rara que aparece importa más a quien lee, y si espera más de 6 s ya no se dice.
