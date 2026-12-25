# 011 · AI Avisos que llegan a tiempo

Rama `j1-noche`. Salen de los problemas 2 y 4 de la [hora de J4](af-una-hora.md): la orden de calmar llegaba tarde, y la luna llevaba dos cuentas en el mismo sitio.

## Qué se ve

| Momento | Antes | Ahora |
|---|---|---|
| Llevas una bestia, tienes calmas y quedan hoyos delante | `Stop! Use Calm!` 6 s antes de cero, sin contar los hoyos | `Stop! Hold Calm!` con lo que quitan los hoyos que alcanzas en 2 s ya contado |
| Sin hoyos delante | 6 s antes de cero | Igual |
| Tutorial, con la barra baja | `Bar low? Stop, press Calm!` | `Bar low? Stop, hold Calm!` |
| Tutorial, cargado y con `Calm x0` | Seguía pidiendo Calma | `Out of Calm! Go home!` |
| Último minuto antes de una noche con `Legendary` | `0:59 Mystery` y luego `0:58 Legendary` | `0:59 Night` con la medalla al lado; la cuenta nunca sube |
| De noche | `Deep Sleep` | `Safe to carry!` |

## Por qué no 9 segundos

Simulé la vuelta por los hoyos de `Meadow` con las reglas del juego: cuatro ritmos de caída, varias velocidades y dos calmas. El jugador tarda 2 s en parar y mientras tanto sigue andando.

| Cuándo sale | Bestias perdidas con calmas, a 14–24 studs/s | A 30–48 studs/s | Avisos en viajes que llegaban solos (lento / rápido) |
|---|---|---|---|
| 6 s antes, como estaba | 87 % | 99,7 % | 49 % / 32 % |
| 9 s antes | 58 % | 95 % | 68 % / 49 % |
| Contando los hoyos que alcanza, con tope en media barra | **0,3 %** | **7 %** | **44 % / 42 %** |

Los porcentajes de pérdida son sobre las bestias que sin calmar se perdían. En 2 s no se pisa un hoyo: se pisan dos o tres, porque el prado tiene una fila cada 9 studs.

**Corriendo con `Sprint` no basta.** Cada hoyo quita el doble, y se siguen perdiendo entre el 72 % y el 94 % (antes, casi todas). Avisar antes de media barra sería pedirlo en todos los viajes.

## Decisiones

- **AI-D01 · El aviso cuenta los hoyos que el jugador alcanza en 2 s a su paso de ahora,** con su carga y con `Sprint`, y lo que tarda en frenar. La regla está en `Rules/DangerRules` y los números en `Config/Danger`.
- **AI-D02 · Nunca con más de media barra, ni más tarde que antes.** Sin tope, un jugador rápido lo vería casi con la barra llena.
- **AI-D03 · Solo se adelanta para quien tiene una calma.** Sin ninguna, `Run home!` sale como antes: verlo antes no cambia lo que se puede hacer.
- **AI-D04 · Con la mamá detrás, los hoyos cuentan lo que quitan entonces,** el 30 %. Pararse a calmar con ella encima sería mal consejo.
- **AI-D08 · Una vez dicho, el aviso aguanta los 3,4 s que se tarda en obedecer,** o hasta que empieza la calma. Sin esto se apagaba al soltar `Sprint` para parar. Lo vio el revisor.
- **AI-D09 · En el primer viaje del tutorial no se adelanta:** esa bestia no puede despertar.
- **AI-D10 · `Hold Calm!` en la barra de la que despertó, solo con calmas.** En la parcela, fuera de la zona de entrega, no se recargan.
- **AI-D05 · «Hold», aunque la calma no se mantiene.** En el código basta una pulsación y quedarse quieto; soltar no la corta. La cortan moverse o **volver a pulsar**. «Hold» sigue siendo buen consejo: quien mantiene el dedo no pulsa dos veces.
  Por eso no hay `Keep holding!`: al soltar no se pierde nada, y el texto mentiría.
- **AI-D06 · `Safe to carry!` es verdad.** De noche ninguna barra baja sola, y un golpe la deja como poco en 15, o donde estuviera si ya era menos. Con una que ya iba despierta en la carreta, que sigue golpeando la jaula, dice `Night`.
- **AI-D07 · `Night` y la medalla, sin la palabra `Legendary`.** La cuenta va a la noche y la `Legendary` llega 20 s después, al amanecer: con su nombre debajo, el número mentiría. `Legendary night` no cabe en un teléfono pequeño (10 px).
