# 010 · Decisiones

La numeración sigue la de [001](../001-lanzamiento/decisions.md).

## D156 · Dejar algo tuyo a medias no es una recompensa diaria

Precisa D26 («las recompensas diarias quedan fuera del lanzamiento»), que sigue como está. La encargó el orquestador el 2026-12-25 al abrir el ciclo 2,
con la autonomía que le dio el usuario ese día.

- **Regla:** algo del jugador que se queda a medias y termina solo, como la bestia de la `Dream Bed`, cabe en el lanzamiento si no paga por entrar, no tiene
  racha, no castiga por faltar y no caduca. Tampoco se acelera con Robux.
- **Motivo:** una recompensa diaria paga por abrir el juego. Aquí el niño vuelve a ver algo que él eligió, y da igual que vuelva mañana o en una semana.
- **Coste si es un error:** quitar la cama. Quien tenga una bestia dormida la conserva como se acostó.

## D157 · La `Dream Bed`: una cama, y un tamaño más

- **Regla:** cada corral tiene una cama y duerme en ella una bestia. Una `Small` despierta normal y una normal despierta `BIG`. No entran las `BIG`, que ya no
  crecen, ni las `Legendary`, que siempre son normales (D96). La primera siesta dura 10 minutos, la segunda 1 hora y las demás 8 horas, también con el juego
  cerrado (`Config/Dreams`).
- **Mientras duerme** da sus monedas de siempre, no se vende y no sigue al jugador: lo hace la mejor de las despiertas, y al levantarse vuelve la elegida. Un
  renacer no la despierta. Se la puede sacar antes de tiempo, con dos pulsaciones: sale como entró y esa siesta no cuenta.
- **Motivo:** las dos primeras terminan con el jugador aún delante y enseñan que la espera trae algo. Con una sola cama se elige a la preferida, y siempre queda
  otra para mañana.
- **Ritmo:** no puede moverse más de un 5 %, y se mueve un 1 % como mucho. Un jugador simulado que juega 45 minutos al día y nunca deja la cama vacía llega a
  cada renacer entre un 0 y un 1 % antes: lo que manda es el `Speed`, no las monedas (`tests/balance/Dreams.spec`).
- **Coste si es un error:** los tiempos son una línea de configuración. Subir de tamaño ya existía: no hay moneda ni objeto nuevos.

## D158 · La bienvenida, solo a quien se fue

- **Regla:** `Welcome back!` sale a partir de 15 minutos fuera (`WelcomeSeconds`), y con `(2h max)` si el corral llegó a su tope. Las monedas se dan siempre.
- **Motivo:** a quien se le cae la conexión medio minuto no hay que darle la bienvenida, y quien ve un tope sin explicar cree que le faltan monedas.
- **Coste si es un error:** una constante.

## De las líneas

Numeradas en cada nota, con su motivo. Provisionales, sin el usuario.

| Ids | Nota |
|---|---|
| P-D01 a P-D12 (la cama en el corral) | [p-cama.md](p-cama.md#decisiones) |
| P-D07 a P-D12 (reglas y ventana) | [p-reglas.md](p-reglas.md#decisiones) |
| Q-D01 a Q-D12 | [q-ayudar.md](q-ayudar.md#decisiones) |
| R-D01 a R-D09 y R-D01b | [r-descubrir.md](r-descubrir.md#decisiones) |
| S-D01 a S-D07 | [s-promesa.md](s-promesa.md) |
| T-D01 y T-D02 | [t-telefono.md](t-telefono.md#decisiones) |
| U-D01 a U-D08 | [u-llegadas.md](u-llegadas.md#decisiones) |

**Números repetidos:** `P-D07` a `P-D12` existen en las dos notas de la cama y dicen cosas distintas. Al citarlos, nombra el archivo.
Cambian algo anterior: Q-D01 cambia D23; T-D01 cambia D98.
