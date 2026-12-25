# 010 · R Metas que te descubren algo

## Qué se quería

Que la línea de objetivos enseñe lo que el jugador no usaba. Sale de Chop a Tree (ficha H26 de los hallazgos): la misión que mandaba a un puesto
desconocido fue de las más rápidas de la sesión y descubrió algo que doblaba la fuerza.

## Qué hay

Dos metas de una sola vez, entre las grandes (`Big`, spec 009, A). No bloquean a las demás.

| Texto | Se pide | Se cumple | Paga |
|---|---|---|---|
| `Try an Energy Drink` | Con el doble de lo que cuesta, si no hay un renacimiento ni un bioma a punto. La flecha lleva a la caminadora | Al comprar una | La mitad de lo que costó |
| `Calm a friend's beast` | Mientras se ve `Help!` sobre alguien a quien el jugador puede ayudar | Al calmar la bestia inquieta de otro | 30 s de corral, como las demás |

## Criterios

| Id | Criterio |
|---|---|
| R-C01 | Con uno solo en el servidor nunca sale la de ayudar |
| R-C02 | A quien ya bebió una no se le pide |
| R-C03 | Tocar `Try an Energy Drink` saca la flecha hasta la caminadora |
| R-C04 | Cada una se paga una vez, y beber nunca da más monedas de las que cuesta |

## Decisiones

Provisionales, tomadas el 2026-12-25 con la autonomía que el usuario dio al orquestador. Los números, en `Config/Goals`.

- **R-D01 · La bebida devuelve la mitad y no 30 s de corral.** Es la excepción a A-D04 que pedía la ficha. Se
  guarda con cuántos renacimientos se compró: quien esperara a renacer para cobrar recibiría más de lo que gastó. *Deshacerla:* `DrinkShare`.
- **R-D01b · La bebida de Sam también cumple la meta, y devuelve la mitad de lo que él cobró.** La marca guarda las monedas pagadas
  (`drankFor1000`), no los renacimientos: Sam cobra la mitad y fija su precio al llegar, así que con la marca de antes su bebida salía gratis, o daba
  monedas a quien renacía con él delante. Las marcas anteriores (`drank2`) se siguen leyendo.
- **R-D02 · La bebida no se pide con un renacimiento o un bioma al 80 %.** La ficha no lo decía. Ahí el jugador guarda para su meta grande, y las dos
  metas se pisarían. *Deshacerla:* `isSaving` en `GoalRules`.
- **R-D03 · Quien bebió antes de llegar a las metas grandes la tiene por hecha, sin cobrarla.** Ya conoce la bebida. Pagarle la mitad del precio de
  ahora sería darle monedas: bebió por 2.000 y hoy cuesta 50.000.
- **R-D04 · Ayudar cuenta aunque fuera antes, y se cobra al llegar.** Como el Gigante de la línea A: son 30 s de corral.
- **R-D05 · La de ayudar no saca flecha.** La marca azul ya lleva hasta allí, y dos guías a la vez confunden. Tocar la línea dice `Look for the blue Help! sign`,
  que vale también si esa persona está a la espalda.
- **R-D06 · Lo que pasó se guarda como una marca más en `goalTally.big` (`drank2`, `helped`) y no en campos nuevos.** Las líneas M1 y J3 están subiendo la
  versión del perfil a la 10 y la 11; así esta no necesita otra. `ValidateGoals` impide que una meta se llame igual que una marca.
- **R-D07 · Salen después de `Canyon`, con las demás grandes.** Antes manda la lista, que va en orden.

- **R-D08 · Tocar `Try an Energy Drink` dice además `Get on your treadmill to buy it!`.** En teléfono el botón de la bebida solo sale entrenando.
- **R-D09 · El jugador simulado no cobra la de ayudar: juega solo.** Al principio la cobraba nada más llegar. En la semilla 4 eso adelantaba 59 s el 4.º
  renacimiento, la partida seguía por otro lado y el 7.º salía más corto que el 6.º (4.051 s y 4.103); no se buscó de dónde salen esos segundos. En las semillas 1,
  2 y 3 no cambiaba nada. Sin cobrarla, el 7.º dura entre 160 y 282 s más que el 6.º en las siete partidas de `Final.spec`: es el escalón más justo.

## Para después

- `Buy from the merchant`, solo mientras el mercader está en la plaza, cuando exista.

## Comprobado

- **Nube:** 757 de 757 en objetivos, ayuda, ataques, configuración, perfil y ritmo; tras unir `tanda-1`, 700 de 700, y la partida simulada, 9 de 9.
  Tipos limpios; arquitectura, 0 errores.
- **Studio, en PC:** `Try an Energy Drink` con su lata, el aviso y la flecha hasta la caminadora; y `Calm a friend's beast` al encenderse la llamada.
- **Studio, a 640 × 360:** la bebida comprada desde la caminadora (50.000) y `Claim 25K!` cobrado. Con la carreta fuera, la línea queda arriba y
  `Train`, libre.
- **Revisión con contexto limpio:** encontró que esperar a renacer devolvía más de lo gastado (R-D01, corregido) y los dos textos (R-D05 y R-D08).

## Sin comprobar

- Dos jugadores de verdad. En Studio la llamada se encendió a mano, y ayudar y cobrar está solo en las pruebas del servidor.
- Un teléfono de verdad, y el español y el portugués en pantalla.
