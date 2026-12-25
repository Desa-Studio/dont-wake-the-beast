# 007 · J1 La noche de cada 5 minutos y los eventos con hora

Hallazgos H01, H06, H07, H11 y H08 de `docs/referencias-juegos-2026-12-24/hallazgos.md`.

## Qué verá el jugador

Cada 5 minutos, a las y 0, y 5, y 10…, cae la noche para todos los servidores a la vez. Un contador con luna dice
cuánto falta. Durante 20 s ninguna bestia se despierta sola y todas brillan. Al amanecer un rayo de sol cruza el mapa,
aparecen a la vez las bestias nuevas y empieza la carrera. A veces la noche es dorada o dura el doble, algunas traen
una `Legendary` anunciada, y tras una de cada dos duerme en tu bioma una bestia perdida del siguiente.

| Momento | Cuándo | Qué pasa |
|---|---|---|
| Aviso | −15 a 0 s | La luna crece y late, en rojo; cielo violeta y luciérnagas |
| Cae la noche | 0 a 3 s | La oscuridad barre el mapa desde la plaza al fondo; estrellas; los gigantes respiran hondo |
| Sueño profundo | 0 a 20 s | Las barras no bajan solas; cada bestia dormida brilla |
| Amanece | 20 a 23 s | El rayo de sol cruza el mapa; bestias nuevas, todas a la vez |

## Criterios

**T1 · Noche de reloj fijo**
1. Dos servidores con la misma hora están en el mismo momento de la misma noche; empieza en cada múltiplo de 300 s.
2. Una bestia con la barra en 60 al caer la noche sigue en 60 al acabar; con un bache en medio, en 52. Ningún golpe la
   despierta hasta el amanecer: la barra no baja de 15, y la que ya estaba más baja se queda como estaba.
3. Tras la noche la barra vuelve a bajar a su ritmo. Quien captura o entra a mitad de noche también está protegido.
4. Un hueco vaciado antes o durante la noche tiene bestia nueva al amanecer, y ninguno se llena durante la noche.
5. El contador se ve siempre, con carga también; rojo los últimos 15 s. No tapa las barras de sueño en 667 × 375.
6. No se mueve a nadie de sitio. Con `Beast effects` en `Low` quedan la luz, el reloj y el texto; con menos movimiento se van además solo el
   borde y las luciérnagas, que son lo que cruza la pantalla.

**T2 · La `Legendary` con hora**
1. Entre `Legendary` seguidas pasan 600, 900, 600, 900 s, siempre en un amanecer.
2. El último minuto el contador dice `0:45` y `Legendary` debajo, en dorado; también para quien acaba de entrar.

**T3 · Lo que trae es sorpresa**
1. En 1.000 noches, 25 % `Golden Moon`, 20 % `Long Nap` y 55 % normales, con 3 puntos de margen.
2. Lo que nace con `Golden Moon` sale con 15 %, 3 % y 0,6 % de mutación. Lo que ya dormía no cambia.
3. `Long Nap` dura 40 s y la barra se para los 40.

**T4 · La historia de la `Legendary`**
1. Todo el servidor lee, en orden, quién la capturó, si se escapó y si llegó a casa. No tapa la barra de quien carga.
2. Una `Legendary` suelta dura 30 s; las demás, 10.
3. Al llegar a casa llueve oro sobre el corral de quien la trajo, 4 s, con una columna de luz que se ve desde la plaza.

**T5 · La bestia perdida**
1. Tras una noche de cada dos duerme en el último 10 % de cada bioma, menos `Volcano`, una `Common` del siguiente. Nunca hay dos.
2. Se captura con su bioma cerrado; ninguna otra de ese bioma se puede. Si nadie la coge, se va con la noche siguiente.

3. Llega tras una noche de cada dos, las impares; tras las pares cae la estrella de J4. Es una cría, `Small` y sin mutación, y la rodean niebla y chispas turquesa, de día y de noche.

**Ritmo:** el primer renacimiento sigue entre 720 y 1.080 s, el segundo entre 2.100 y 2.700, y ninguno se adelanta más de un 5 %.

## Decisiones

- **J1-D01 · Las bestias nuevas aparecen al amanecer,** no al caer la noche como decía la ficha: el encargo pide que salgan todas a
  la vez cuando hay luz y empieza la carrera. Un hueco vaciado durante la noche espera también. Deshacerla: una línea de `Population`.
- **J1-D02 · Los 3 s de caer están dentro de los 20 y los 3 de amanecer, fuera.** Así la protección dura justo lo que se anuncia.
- **J1-D03 · Lo que trae cada noche sale de su número,** igual en todos los servidores, sin guardar ni mandar nada. Quien lea el código
  puede saberlo de antemano; no se compra ni da ventaja a nadie. Deshacerla: sortear en `Services/Night` y mandarlo.
- **J1-D04 · Una noche con `Legendary` nunca es `Long Nap`:** su hora se movería 20 s. Las otras tres de cada cinco lo son una de cada
  tres veces, así que en total siguen siendo el 20 %.
- **J1-D05 · La noche sale con luna, no con el sol apagado.** `ClockTime` pasa a 0 de un salto, cuando la oscuridad ya tapa la mitad: así brillan los
  faroles y las puertas y las sombras no giran. El aviso es otra luz, violeta, que deja el sol y el cielo de cada bioma donde están (`KeepsSky`).
  Deshacerla: los números de `Config/Ambience.Night`.
- **J1-D06 · El aviso es igual antes de cualquier noche.** Con los tonos dorados desde el aviso, la `Golden Moon` se adivinaba 15 s antes.
- **J1-D07 · La bestia perdida es una cría** (`Small`: 0,8 de peso y de monedas). Adulta, adelantaba el primer renacimiento un 4,9 % de media; así, un
  4,3 %. Deshacerla: `STRAY_SIZE` en `Services/Beasts`.
- **J1-D11 · La perdida llega una noche de cada dos,** no tras cada noche como pedía el encargo. Con los premios de J3 también paga por ser especie
  nueva, y cada noche adelantaba el primer renacimiento un 5,9 %. Se alterna con la estrella, que así nunca le cae encima. Deshacerla: `StrayEvery`.
- **J1-D12 · De noche un golpe quita sueño, pero no despierta.** El cartel lo promete, y con la barra baja no era verdad. El mínimo es
  `ProtectedSleep` (15), el mismo del tutorial. El sueño del Gigante calmado no cambia (G1-D03). Deshacerla: `leastOf` en `Trip/Meters`.
- **J1-D13 · Una noticia espera a que acabe la escena.** Las escenas esconden el HUD, y el cartel, los avisos de un viaje y los de una bestia rara
  gastaban su tiempo sin verse. La `Legendary` que ya contó su escena es la única que no espera. Una noticia puede salir unos 6 s tarde: el
  `20s` de `Deep Sleep` cuenta desde que cayó la noche. Deshacerla: `Film.isPlaying` en los tres.
- **J1-D14 · La `Golden Moon` baña todo en oro.** Valen los colores de la captura de las 17:05. Un minuto después los enfrié y no volví a mirarla:
  el cielo quedó casi negro y la luz neutra. Una prueba exige ahora que la sombra, el aire y el fondo sean cálidos. Deshacerla: `GOLDEN_NIGHT`.
- **J1-D08 · Estrellas propias.** Las de Roblox miden un píxel. Un emisor sobre el jugador pone unas 56, de 12 studs. En `Low` quedan solo las del cielo.
- **J1-D09 · El anuncio de una `Legendary` nueva no se corta.** La historia de otra espera a que acabe y va antes que
  las demás noticias. `Good morning!` cede el sitio a la `Legendary` y no vuelve: es solo un saludo.
- **J1-D10 · Se rellenan los huecos, no se cambia el mapa entero.** Una bestia que nadie cogió sigue ahí tras la noche.

## Ficha de los efectos

| Pieza | Qué es | Tope |
|---|---|---|
| Borde de la noche y del alba (`NightView/Edge`) | Una franja en el suelo y un velo que cruzan el mapa en 2 s | Velo de 0,38 y 0,30 de opacidad; el destello del juego llega a 0,40 |
| Estrellas | Emisor a 190 studs de alto | 56 a la vez |
| Luciérnagas | Emisor alrededor del jugador, en el aviso y de noche | 28 a la vez |
| Brillo de cada bestia dormida (`Glows`) | Una partícula que respira, atada a su bestia | Las 12 más cercanas |
| Marca de la perdida (`StrayMarks`) | Niebla y chispas turquesa | Dos a la vez |
| Oro de la `Legendary` (`Shower`) | Papeles, destellos y una columna de luz, 4 s | 200 a la vez |

La noche más llena, con doce bestias que brillan y dos perdidas cerca, pone unas 143 partículas; la meta es menos de 150
(`docs/research/05-rendimiento.md`) y una prueba lo ata. El oro de una `Legendary` va aparte.

Todo sale de reservas hechas al entrar. Con `Beast effects` en `Low` no hay ninguna; quedan la luz, el contador y los rótulos. Con menos
movimiento se van el borde y las luciérnagas.

## Evidencia

Capturas en `D:\desa-studio-trabajo\tanda1\capturas\j1\`. Ritmo, en `docs/balance.md` («La noche»).

- **Visto en Studio, PC en `High`:** aviso, caída, noche y amanecer; `Golden Moon` y `Long Nap`; la cuenta atrás y la `Legendary` al amanecer; los
  rótulos de quién la cazó y de que se escapó; la bestia perdida en `Meadow` y en `Canyon`; la noche en los cinco biomas.
- **En un iPhone 7 simulado** (667 × 375): el aviso, la noche, y el reloj con `Mystery`, `Deep Sleep` y `Legendary` sin que la luna los pise. En PC, a
  1.218 px, el reloj calla su rótulo mientras el cartel lo tapa.
- **El borde de la noche y del alba** estuvo girado 90° y corría a lo largo del camino; lo vieron G1 y V1. Corregido, con prueba vista en rojo y en
  verde. En Studio, con una copia parada, cruza de lado a lado, y al pasar por la cámara deja ver el juego y los textos. En un teléfono no se ha mirado.
- **Visto solo encendido a mano:** el oro sobre el corral. Que salga al entregar, y el rótulo `… got it home!`, lo comprueban las pruebas: en tres
  intentos de llevarla a casa con el teclado simulado se despertó antes.
- **Sin ver:** varios jugadores a la vez, y nada en un teléfono de verdad.
