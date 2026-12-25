# AR · Pruebas que no miran el reloj

Línea de P1, rama `p1-reloj`. Solo toca `tests/` y `jest.config.luau`: el juego no cambia.

## Por qué fallaban

Una prueba decía «espera 0,45 s, que la ventana tarda 0,32» y luego medía. Con el PC cargado hay pocos fotogramas y muy largos, y pasan dos cosas:

- Las animaciones del motor se quedan por detrás del reloj: pasados los 0,45 s, la ventana sigue a medio abrir.
- Lo que avanza fotograma a fotograma ha tenido uno cuando necesitaba cinco.

Se vio en la nube con una carga puesta a propósito (uno de cada cinco fotogramas tarda de 0,1 a 0,4 s): `Motion/Windows` falla con el código de antes.

## Qué se usa ahora

Todo está en `tests/client/UI/Stage.luau`:

| Necesitas | Usa |
|---|---|
| Que algo llegue | `waitFor`, o `settle` si es un número que se queda quieto |
| Que acaben las animaciones, acaben como acaben | `playOut(segundos)`: cuenta en el tiempo de las animaciones |
| Que algo llegue antes de un plazo | `comesWithin(…, segundos)`, en ese mismo tiempo |
| Pillar un movimiento a medias | `startsToMove` |
| Medir un sitio o un tamaño | `still(raíz)` justo antes: espera a que nada se mueva |
| Ver que algo no pasa | `playOut` si depende de una animación; `pass(fotogramas)` si no |
| Lo que el juego mide con `task.delay` | `jest.useFakeTimers()`, como `Primitives/Toast` y `ShopControls/Prices` |

Para mirar cómo **acaba** algo se usa `playOut` y no `waitFor`: esperar al final bueno escondería el malo.

## Medir algo que aún está entrando

Una pieza que entra crece desde el 60 %. Medida a medias es pequeña, no tapa nada y la prueba sale verde: así se escondió el botón de la barrera
sobre el pulgar (ee14ae4b). Había tres formas de caer en ello:

- Pruebas sin ninguna espera antes de medir: las de la lista del encargo.
- Pruebas que esperan en un caso y en otro no: `SecondChanceButton`, `TutorialHint`, `CollectionPanel`, `CollectionUse`, `TopToasts`, `BeastArrow`.
- `LayoutRun`, que mide 60 pantallas en cuatro aparatos y esperaba solo en el primero. Lo que una tableta tiene y un teléfono no, se medía entrando.

Ahora todas miden en reposo. **No salió ningún fallo más del juego.** Las que miden piezas quietas o de la propia prueba se quedaron como estaban
(`KeyHint`, `Contract`, `PlotLabels`, `WeightUnderHud`, `BiomesPanel`, `SettingsPanel`, `CaptureRefusals`).

Sin tocar: los planos de `Layouts` no ven el fallo de la barrera si se deshace su arreglo; lo ve `HudLayout`, que mira más sitios.

## Decisiones

| Id | Regla | Motivo | Deshacerla |
|---|---|---|---|
| AR-D01 | `waitFor` y `settle` se rinden a los 10 s, no a los 2 | Solo los gasta una prueba que ya va a fallar | `SETTLE_TIMEOUT` en `Stage` |
| AR-D02 | Cada prueba tiene 30 s, no 5 | Con 5 s, Jest cortaba antes que `Stage`, que es quien dice qué faltó | `testTimeout` en `jest.config.luau` |
| AR-D03 | El tiempo de las animaciones se mide con otra animación | Es el único reloj que se retrasa lo mismo que ellas | `tweenClock` en `Stage` |
| AR-D04 | Quedan dos esperas por reloj, en `BeastView/Stills`, con su motivo escrito | Miran que una cara **no** sale antes de que el motor enseñe el cuerpo, y el juego lo mide con el reloj. Un PC lento solo espera más | — |
| AR-D05 | En `LayoutRun` las animaciones acaban al momento | Solo mira cómo queda la pantalla. Esperarlas en cada aparato subía de 90 a 133 s; así son 71 | `AT_ONCE` en `LayoutRun` |

## Evidencia

- **Mismo PC lento, código de antes y de ahora** (Studio local, uno de cada cinco fotogramas tarda de 0,1 a 0,4 s): con las pruebas de antes, tres
  rojas (`Speech` dos, `Switch` una; en la nube, también `Motion/Windows`). Con las de ahora, 1394 de 1394 en todo lo tocado.
- **Studio local sin carga puesta**, dos veces seguidas, con una a tres ventanas de otras líneas abiertas: 2498 de 2498 las dos.
- **Siguen vigilando.** En una copia fuera del repo se metieron a propósito los fallos que miran: animaciones que se pelean, avisos que no reinician
  su tiempo, precios que llegan tarde, caras que salen antes que el cuerpo. Salieron 22 rojas en ocho archivos. Y sin ee14ae4b, `HudLayout` se pone roja.
- **Nube**, sobre la unión con `tanda-1` (e641759d): `tests/client` entero, 2550 en verde y las 34 que la nube siempre salta. Tipos y arquitectura, limpios.
- Dos revisiones con contexto limpio. La primera vio que dos esperas de `Stills` se habían quedado cortas; la segunda, un caso sin reposo en
  `CollectionUse`. Los dos, arreglados.

## Lo que hay que saber

- Jest anota cada llamada a `os.clock`: un bucle que la llame sin parar llena la memoria y cuelga la suite. Para ocupar un fotograma, `Workspace:GetServerTimeNow()`.
- `tests/shared/Infra/HumanoidEvents` tiene un tope de 2 s por reloj. Subirlo exige soltar el cuerpo desde más alto. No se ha tocado.
