# 009 · H Portada desde el primer instante

Rama `j3-casa`. Cuatro commits: dos arreglos del teléfono más bajo, la portada y lo que encontró la revisión.

## Qué se quería

Que quien entra vea desde el principio a la bestia dormida con «Shh…», y no la pantalla de carga de Roblox. Hasta ahora la portada salía cuando
arrancaba el programa del cliente (`specs/008-tanda-2/t6-primer-minuto.md`).

## Criterios

1. La portada sale desde `ReplicatedFirst` y quita la pantalla de carga de Roblox cuando ya hay algo que ver en su lugar.
2. No usa paquetes, imágenes ni ningún módulo de fuera de su carpeta.
3. Pasa al juego sin parpadeo ni salto.
4. Si el cliente no arranca, se quita sola.
5. En el teléfono pequeño, `Capture` no pisa el reloj de la noche.

## Decisiones

| Id | Regla | Motivo | Deshacerla |
|---|---|---|---|
| H-D01 | Hay una sola portada. El cliente no dibuja otra: se queda con la que hay y dice cuándo se levanta | Dos dibujos, por iguales que sean, dan un salto al cambiar uno por otro, y se separan con el tiempo | `UI/Hud/LoadingCover` |
| H-D02 | Todo lo suyo vive en `src/first`, que solo importa lo de esa carpeta; `tools/arch` lo comprueba | Lo de fuera puede no haber llegado. Un descuido ahí dejaría al jugador sin portada, y solo con mala conexión | Reglas en `tools/lib/Checks` |
| H-D03 | La luna es la misma que la del reloj de la noche, que ahora la toma de `src/first/MoonBall` | Una sola copia. En la portada va sin los rayos, que son una imagen, y con un halo de dos círculos | — |
| H-D04 | Sin cliente, se va 20 s después de que el juego haya llegado entero | Antes de eso el teléfono puede estar aún descargando: quitarla enseñaría un mundo a medias. Con el cliente, 10 s como mucho, igual que antes | `Alone` y `Most` en `src/first/CoverLook` |
| H-D05 | «Shh…» sale de la tabla de traducciones | Es igual en los tres idiomas y se escribe antes de que la tabla llegue | — |
| H-D06 | En el teléfono, `Capture` mide 55 px de alto en vez de 65, y el reloj sube lo justo si la pantalla es tan baja que se tocarían | Con el dedo siguen siendo 44 px reales. Esconder el reloj junto a cada bestia lo haría parpadear al pasear | `CaptureTall` en `UI/ThemeHud`, `placeOnPhone` en `Hud/NightClock` |
| H-D07 | El teléfono pequeño de las pruebas tiene ahora la franja de gestos de Android | Quita alto útil, y por no tenerla ninguna prueba veía el solape | `GESTURES` en `tests/client/DeviceScreens` |
| H-D08 | «Shh…» entra con un fundido de 0,3 s cuando la letra ya está cargada; si llega cuando la portada se va, no sale | El motor escribe con otra letra mientras no tiene la buena, y el texto daba un salto en el primer fotograma. Se vio jugando | `hasFont` en `src/first/Main.client` |
| H-D09 | En el teléfono, las tarjetas del Índice miden 4 px menos de alto, y el botón de la meta deja sitio para su latido | Al medir con la franja de gestos salieron dos fallos más: el botón del premio se salía 5 px de la ventana y la meta rozaba el botón del Índice | `Compact` y `Dense` en `UI/ThemeCollection`, `fit` en `Hud/GoalLine` |

## Evidencia

- Jugado en Studio el 2026-12-25 con un perfil nuevo, fotografiando la ventana varias veces por segundo. Teléfono (Galaxy A06 simulado), con el dibujo final: la bestia en el primer
  fotograma, «Shh…» antes de 1 s, 3,6 s de portada y sube; sin cambio de dibujo ni destello. En PC, igual, con la versión anterior a la doble precarga de la letra.
- La portada está puesta cuando `game:IsLoaded()` aún es falso; el juego terminó de llegar entre 1,5 y 3,5 s después.
- Con el `Main` del cliente apagado a propósito: se quitó sola a los 20 s de verse.
- Teléfono: medido, 280 px de alto útil y el botón de saltar en 190. `Capture` y el reloj no se tocan.
- Nube: 401 y 531 pruebas en verde de toda la interfaz y `tests/first`; la única roja era una prueba nueva mal medida, corregida y repetida (19 en verde). Sin su arreglo, falla.
- Tipos limpios, `tools/arch` sin errores y sus 102 pruebas en verde.
- Revisión con contexto limpio: ningún fallo grave. Arreglados tres: una vigilancia que quedaba viva si el mapa no llegaba, el telón que podía volver a bajar y el
  laboratorio de efectos, que no montaba `src/first`.
- Lámina: `D:\desa-studio-trabajo\autonomo\galeria\h-portada.png`.

## Qué falta

- **Verlo entrando de verdad.** Studio no enseña la pantalla de carga de Roblox, así que quitarla está hecho como manda la documentación, pero no visto. Hay que mirarlo en el
  universo de pruebas, mejor con un móvil. Antes de nuestra portada sigue saliendo la de la aplicación al unirse, que ningún juego puede quitar.
- Los dos arreglos de la revisión solo están probados en la nube, no jugados. El de menos movimiento, igual.
- La plaza sigue terminando de dibujarse unos segundos después de subir el telón, como antes: con el PC cargado, los puestos aparecen entre 1 y 3 s más tarde.
