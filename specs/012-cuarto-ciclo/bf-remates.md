# 012 · BF Cuatro remates para entender sin leer

Rama `bf-remates`, línea de J3. Sale de lo que vio Q1 jugando en el teléfono más pequeño.

## Qué se ve

| Momento | Antes | Ahora |
|---|---|---|
| En la cinta del tutorial, ya con la `Speed` pedida | Solo cambiaba el texto | `Stop` late desde que sale `Fast enough! Press Stop!` |
| Junto a la primera bestia | Solo el texto decía que se mantiene | Un dedo aprieta `Capture` y la barra se llena, una y otra vez |
| Toque corto en `Capture` | `Hold it a little longer!` en rojo, con el sonido de error | En azul, sin ese sonido, y vuelve el dedo |
| Mejora que acaba el tutorial | `You're ready! Fill that pen!` tapaba el título de `Upgrades` | Sale al cerrar la ventana |
| De espaldas a Sam, en su círculo | La cámara dentro del carro | El carro se vuelve casi transparente y se ve al jugador |
| `Need … more coins!` en español y portugués | Sin comprobar | Cabe entero y no toca el contador |

## Decisiones

- **BF-D01.** `Stop` late solo en el tutorial. Después llama `Go get it!`, que ya late: dos botones latiendo a la vez no dicen cuál.
- **BF-D02.** El latido y el texto salen de la misma cuenta (`Hud/Trained`). `Stop` espera, como el texto, a que el servidor dé el paso por hecho. `TutorialRules` y el orden de los pasos no se tocan.
- **BF-D03.** El dedo sale mientras el tutorial pide la primera bestia, hasta capturarla, y a quien da un toque corto, hasta que captura una. No se guarda nada en el perfil.
- **BF-D04.** El dedo usa la barra de verdad, para que se reconozca al apretar. En cuanto el jugador aprieta, el dedo se va y la barra empieza de cero.
- **BF-D05.** El dibujo es la mano que Roblox trae en el propio cliente (`TouchTapIcon`), con borde oscuro como las pegatinas. No hay que subir nada. Viene de la izquierda, porque el pulgar está a la derecha. Con teclado o mando aprieta la tecla dibujada.
- **BF-D06.** Con menos movimiento, el dedo se queda apretando y la barra, al 60 %.
- **BF-D07.** Tono nuevo de aviso, `tip`: dice cómo se hace. Lo usan `Hold it a little longer!` y `Almost! Hold it again.`. Como los rojos, responde a un botón y no se dice tarde. Una bestia de un bioma cerrado sigue en rojo y con su sonido: ahí mantener no sirve.
- **BF-D08.** La despedida espera a que no quede ninguna ventana abierta. Los demás avisos siguen saliendo encima, porque casi todos responden a un botón de esa ventana.
- **BF-D09.** Sam y su carro se apartan por separado: 95 % transparentes con la cámara dentro y 75 % si están en medio, como la mamá (`GuardLook`). No se hacen sólidos porque empujarían a quien pasa. Solo lo ve ese jugador.

## Jugado en Studio (2026-12-25, 23:12 a 23:27)

iPhone 7 simulado y PC, con clics del simulador.

| Qué | Resultado |
|---|---|
| Toque de 0,25 s | El dedo se va al apretar, sale el aviso azul y vuelve |
| Mantener 3 s | Captura, y el dedo no vuelve |
| Cinta de 147 a 150 de `Speed` | `Stop` quieto con `Speed to go!`; late 0,1 s después de `Fast enough!` |
| Comprar `Feeder` como último paso | Nada sobre la ventana; al cerrarla sale la despedida |
| Cámara del juego de espaldas a Sam | Antes, dentro del carro; ahora se ve al jugador. De frente, Sam entero |
| `¡Te faltan 2,000 monedas!` | Cabe y queda a 40 px del contador |

Lámina: `D:\desa-studio-trabajo\autonomo\galeria\bf-remates.png`.

## Comprobado

- Cada cambio, con su prueba vista en rojo antes del arreglo. El latido y la despedida: `TreadmillPrompt.spec` y `TutorialGoodbye.spec`. El dedo y el sonido: `CaptureGesture.spec` y `Audio/Refusals.spec`. Sam: `PeddlerVeil.spec`; la regla `coverOf` tiene además la suya, escrita con el código.
- En la nube, con el código final y en diez grupos: 3.146 en verde, 0 en rojo, 34 saltadas que ya se saltaban. Van dentro `CleanScreen`, `Layouts` y todos los controladores e interfaz. Tipos, formato y arquitectura limpios.
- `Layouts` gana tres estados: `Hud.HoldFinger`, `Hud.HoldLonger` y `Hud.DrinkPoor`. Este último mide la cifra más larga con el más ancho del español y el portugués.
- Revisión con contexto limpio: un punto importante, arreglado (el toque corto a una bestia de un bioma cerrado se había quedado sin sonido). De los menores se arreglaron dos: el dedo ya no sale más tarde en el tutorial, y cambia de sitio si se pasa de tocar a teclado.
- Se queda como está: a quien mantuvo entero y el servidor no se lo contó también le sale el dedo. El aviso que lee le pide justo eso.

## Sin comprobar

- La puerta completa, que corre en `tanda-1`.
- Un teléfono y un dedo de verdad, y un mando.
- Jugados en Studio, los arreglos que salieron de la revisión, el dedo 6 px más a la izquierda en el teléfono y el 75 % de Sam visto de lejos (se fotografió con el 65 %).
- El portugués, que está medido en la nube pero no fotografiado.
