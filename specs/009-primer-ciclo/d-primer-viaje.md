# 009 · D El primer viaje, sin estorbos

Rama `j3-casa`. Cinco cambios pequeños, cada uno en su commit para poder quitarlo.

## Qué se quería

Que un jugador nuevo, en su primer viaje, solo vea lo que necesita: sin un botón que asusta a la bestia, sin frases que hablan de algo que no
está en pantalla y sin avisos encima de la instrucción.

## Criterios

1. Hasta la primera entrega no sale `Sprint`.
2. En el teléfono, la frase habla del botón que se ve.
3. Ningún aviso del mundo tapa `Step on the gold plate!`.
4. Tocar `Energy Drink` sin monedas dice cuántas faltan.
5. Cada paso cumplido del tutorial suena, con un sonido que ya hay.

## Decisiones

| Id | Regla | Motivo | Deshacerla |
|---|---|---|---|
| D-D01 | `Sprint` sale tras la primera entrega. La tecla funciona siempre | Correr despierta a quien vas a buscar y nadie lo ha explicado. Quien ya sabe pulsar Shift no pierde nada. Excepción: con una bestia en brazos y sin Calma sí sale, porque el juego dice `Run home!` | `followMoment` en `Hud/SprintButton` |
| D-D02 | Con el dedo, junto a la bestia: `Hold the Capture button!`. Hasta que el botón sale, `Follow the arrows to a beast!` o, si no hay ninguna a la que ir, `Find a sleeping beast!` | «Hold Capture by the beast!» se leía raro, y a menos de 30 studs mandaba a un botón que aún no estaba. Con teclas y mando, `Hold E by the beast!` a 30 studs, como antes | `CaptureTouch` en `Copy/Hud` |
| D-D03 | Desde la entrega hasta la placa callan las noticias (`Legendary`, noche, mutadas, estrella) y el Gigante | Es la segunda instrucción más importante y está a unos pasos. El Gigante conserva su aviso en el resto del tutorial (T6-D02) | `ASIDE` en `Hud/Speech` |
| D-D04 | Siguen hablando ahí el peligro de una bestia en brazos, cómo acabó el viaje y los mensajes a lo que el jugador pulsa | Responden a lo que acaba de hacer. La bestia protegida de la primera entrega no los provoca; otra especie, sí | — |
| D-D05 | `Energy Drink` sin monedas sigue gris, pero responde: `Need 1,964 more coins!` | Un botón que no contesta parece roto. El precio sigue a la vista. Si ya hay un mensaje en pantalla no añade otro: las monedas suben y cada toque sería un texto distinto en la cola | `buy` en `Hud/EnergyDrinkButton` |
| D-D06 | Solo suena de nuevo el paso de entrenar, con el sonido de una mejora. Los otros cinco ya suenan con lo que el jugador hace | Dos sonidos a la vez se tapan. Una mejora dice lo que pasó: ya eres más rápido | `endsUnheard` en `Rules/TutorialRules` |
| D-D07 | Al coger la primera bestia la frase no vuelve a `Follow the arrows…` | La bestia llega un instante antes que el paso siguiente y la frase parpadeaba 0,3 s. Se vio jugando | `isFar` en `Hud/TutorialHint` |

## Evidencia

- Jugado en Studio el 2026-12-25 con un perfil nuevo, dos veces en el Galaxy A06 simulado y una en PC, yendo de un sitio a otro con un atajo de pruebas.
- PC: con `Step on the gold plate!` en pantalla se llamó a una `Legendary`, a una mutada y al Gigante, y la frase siguió ahí. En el teléfono, igual con
  el Gigante.
- PC: a los 31 s de subir a la caminadora sonó `Upgrade`, junto a `Fast enough! Press Stop!`.
- Teléfono, código final, mirando cada fotograma: `Follow the arrows…`, `Hold the Capture button!`, `Carry it home…`, `Step on the gold plate!`, sin nada en
  medio salvo el nombre del bioma; `Sprint` sale después de la entrega. Sin errores en la consola.
- Nube: 437 pruebas en verde del HUD, el sonido, el tutorial y los textos, con el código final. Las 124 de ventanas (`Layouts`), antes de los tres arreglos de la
  revisión. Tipos y arquitectura limpios.
- Revisión con contexto limpio: ningún fallo grave; los tres hallazgos, arreglados con su prueba: la frase sin bestia a la que ir, `Sprint` sin Calma y los mensajes en cola.
- Lámina: `D:\desa-studio-trabajo\autonomo\galeria\d-primer-viaje.png`.

## Qué falta

- Sin ver en Studio, solo con pruebas: `Find a sleeping beast!`, `Sprint` en el primer viaje sin Calma, y nada de esto con mando.
- En el teléfono pequeño, `Capture` pisa un poco el reloj de la noche. Ya pasaba.
- Quien coge en su primer viaje una bestia que no es la protegida puede leer cómo acabó el viaje encima de `Step on the gold plate!`, unos segundos.
