# 007 · J1 La noche de cada 5 minutos y los eventos con hora

Hallazgos H01, H06, H07, H11 y H08 de `docs/referencias-juegos-2026-12-24/hallazgos.md`.

## Qué verá el jugador

Cada 5 minutos, a las y 0, y 5, y 10…, cae la noche para todos los servidores a la vez. Un contador con luna dice
cuánto falta. Durante 20 s ninguna bestia se despierta sola y todas brillan. Al amanecer un rayo de sol cruza el mapa,
aparecen a la vez las bestias nuevas y empieza la carrera. A veces la noche es dorada o dura el doble, algunas traen
una `Legendary` anunciada, y tras cada una duerme en tu bioma una bestia perdida del siguiente.

| Momento | Cuándo | Qué pasa |
|---|---|---|
| Aviso | −15 a 0 s | La luna crece y late, en rojo; cielo violeta y luciérnagas |
| Cae la noche | 0 a 3 s | La oscuridad barre el mapa desde la plaza al fondo; estrellas; los gigantes respiran hondo |
| Sueño profundo | 0 a 20 s | Las barras no bajan solas; cada bestia dormida brilla |
| Amanece | 20 a 23 s | El rayo de sol cruza el mapa; bestias nuevas, todas a la vez |

## Criterios

**T1 · Noche de reloj fijo**
1. Dos servidores con la misma hora están en el mismo momento de la misma noche; empieza en cada múltiplo de 300 s.
2. Una bestia con la barra en 60 al caer la noche sigue en 60 al acabar; con un bache en medio, en 52.
3. Tras la noche la barra vuelve a bajar a su ritmo. Quien captura o entra a mitad de noche también está protegido.
4. Un hueco vaciado antes o durante la noche tiene bestia nueva al amanecer, y ninguno se llena durante la noche.
5. El contador se ve siempre, con carga también; rojo los últimos 15 s. No tapa las barras de sueño en 667 × 375.
6. No se mueve a nadie de sitio. Con `Beast effects` en `Low` o menos movimiento quedan la luz y el texto.

**T2 · La `Legendary` con hora**
1. Entre `Legendary` seguidas pasan 600, 900, 600, 900 s, siempre en un amanecer.
2. El último minuto el contador dice `Legendary in 0:45`; también para quien acaba de entrar.

**T3 · Lo que trae es sorpresa**
1. En 1.000 noches, 25 % `Golden Moon`, 20 % `Long Nap` y 55 % normales, con 3 puntos de margen.
2. Lo que nace con `Golden Moon` sale con 15 %, 3 % y 0,6 % de mutación. Lo que ya dormía no cambia.
3. `Long Nap` dura 40 s y la barra se para los 40.

**T4 · La historia de la `Legendary`**
1. Todo el servidor lee, en orden, quién la capturó, si se escapó y si llegó a casa. No tapa la barra de quien carga.
2. Una `Legendary` suelta dura 30 s; las demás, 10.

**T5 · La bestia perdida**
1. Tras cada noche duerme en el último 10 % de cada bioma, menos `Volcano`, una `Common` del siguiente. Nunca hay dos.
2. Se captura con su bioma cerrado; ninguna otra de ese bioma se puede. Si nadie la coge, se va con la noche siguiente.

**Ritmo:** el primer renacimiento sigue entre 720 y 1.080 s, el segundo entre 2.100 y 2.700, y ninguno se adelanta más de un 5 %.

## Decisiones

- **J1-D01 · Las bestias nuevas aparecen al amanecer,** no al caer la noche como decía la ficha: el encargo pide que salgan todas a
  la vez cuando hay luz y empieza la carrera. Un hueco vaciado durante la noche espera también. Deshacerla: una línea de `Population`.
- **J1-D02 · Los 3 s de caer están dentro de los 20 y los 3 de amanecer, fuera.** Así la protección dura justo lo que se anuncia.
- **J1-D03 · Lo que trae cada noche sale de su número,** igual en todos los servidores, sin guardar ni mandar nada. Quien lea el código
  puede saberlo de antemano; no se compra ni da ventaja a nadie. Deshacerla: sortear en `Services/Night` y mandarlo.
- **J1-D04 · Una noche con `Legendary` nunca es `Long Nap`:** su hora se movería 20 s. Las otras tres de cada cinco lo son una de cada
  tres veces, así que en total siguen siendo el 20 %.
