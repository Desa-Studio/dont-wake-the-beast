# 008 · T10 El sonido, para quien lo hace

Preparar el encargo, sin cambiar ningún sonido ni una línea del juego. Lo que se entrega es [docs/sonidos.md](../../docs/sonidos.md).

## Qué se quería

1. Lo que suena hoy: qué lo dispara, cuánto dura, lo fuerte que suena de verdad y con qué se pisa.
2. Lo que falta por sonar, en todo lo nuevo de la tanda 1.
3. Qué se pierde quien juega sin sonido.

## Qué se hizo

- **22 sonidos medidos en Studio** al volumen del juego (`Volume` por `Gain`), y 12 mezclas de los que coinciden.
- **Una tabla de 50 filas por prioridad:** 22 cambian lo que suena hoy y 28 son nuevas.
- **Un repaso de la partida en silencio,** leyendo el código de cada momento.

## Decisiones

- **T10-D01 · Cinco niveles de volumen en vez de un número por sonido** (−13, −16, −19, −22 y −27). Quien hace los sonidos elige por lo que significan y nosotros igualamos con
  `Gain`. Son una propuesta sin escuchar. Deshacerla: la tabla de niveles.
- **T10-D02 · Se compara la sonoridad de 0,4 s con filtro K,** no el pico: el pico pone las monedas (−0,6) por encima de renacer (−2,2), y se oyen mucho menos.
- **T10-D03 · Un viento vale para la arena y la ventisca, y una lluvia para la pradera y el pantano.** Tres archivos en vez de cinco. Deshacerla: dos filas más.
- **T10-D04 · Lo pequeño comparte sonido** (especie nueva, código, amigo y venta): cuatro premios parecidos no piden cuatro sonidos.

## Medidas crudas

En dB. `m400` y `m100`, la sonoridad más alta en 0,4 y 0,1 s con filtro K; `tel`, `m400` tras quitar lo de debajo de 300 Hz; `todo`, la media de la grabación entera.
Las grabaciones se leyeron con `AudioPlayer:GetWaveformAsync` a 48.000 muestras por segundo, de 8.000 en 8.000 (da 8.192 como mucho por llamada).

| Nombre | Volumen × ganancia | Pico | m400 | m100 | tel | todo |
|---|---|---|---|---|---|---|
| `Snore` | 0,75 | −8,0 | −21,2 | −20,2 | −23,5 | −28,1 |
| `Restless` | 1,60 | −6,1 | −14,2 | −12,5 | −14,2 | −17,2 |
| `Bump` | 0,80 | −5,0 | −17,4 | −13,1 | −19,2 | −20,0 |
| `Tantrum` | 5,00 | −3,2 | −11,9 | −11,3 | −11,9 | −14,7 |
| `Capture` | 1,12 | −5,0 | −20,8 | −14,8 | −25,6 | −29,1 |
| `Deliver` | 1,26 | −3,3 | −17,0 | −13,1 | −19,5 | −24,5 |
| `Coins` | 1,05 | −0,6 | −23,0 | −17,2 | −23,1 | −29,1 |
| `CartOut` | 1,38 | −6,2 | −18,2 | −17,3 | −19,1 | −23,8 |
| `CartPark` | 1,44 | −1,0 | −22,2 | −16,5 | −25,3 | −27,3 |
| `CageLow` | 0,42 | −10,7 | −15,9 | −13,5 | −16,0 | −20,0 |
| `CartBreak` | 0,70 | −4,9 | −13,5 | −9,8 | −13,7 | −17,1 |
| `Treadmill` | 1,05 | −2,5 | −21,0 | −17,9 | −21,0 | −22,4 |
| `Upgrade` | 0,84 | −8,2 | −19,5 | −14,6 | −20,9 | −25,2 |
| `Rebirth` | 0,80 | −2,2 | −13,8 | −12,3 | −15,2 | −18,6 |
| `Purchase` | 2,25 | −0,4 | −15,7 | −10,9 | −16,0 | −19,0 |
| `Rescue` | 1,40 | −2,0 | −12,9 | −11,0 | −12,9 | −23,3 |
| `Reward` | 0,70 | −4,2 | −17,3 | −14,2 | −21,3 | −25,4 |
| `Legendary` | 1,10 | −3,5 | −13,4 | −12,9 | −13,4 | −19,5 |
| `Unlock` | 0,80 | −3,3 | −15,0 | −13,4 | −17,4 | −21,9 |
| `Click` | 0,30 | −16,4 | −47,6 | −41,5 | −47,7 | −42,7 |
| `Refused` | 0,50 | −11,9 | −23,6 | −18,3 | −23,9 | −22,8 |
| `Music` | 0,40 | −9,6 | −20,1 | −17,6 | −23,8 | −31,5 |

**En vivo, con `AudioAnalyzer`** (pico): `Tantrum` −3,2, `Snore` −8,0, `CageLow` −10,7, `Rebirth` −1,9, `Click` −22,7. Sin conectar la salida, para no sonar en el PC.

**Mezclas,** pico de tres intentos, todas con `Music`:

| Mezcla | Pico | Mezcla | Pico |
|---|---|---|---|
| `Deliver` + `Coins` | **+3,1** | `Legendary` + `Treadmill` | **+0,6** |
| `Legendary` + `Deliver` | −0,4 | `Purchase` + `Click` | −0,4 |
| `Bump` + `Tantrum` + `CartBreak` | −1,4 | `Bump` + `CartBreak` | −1,8 |
| `Snore` + `Treadmill` | −1,9 | `Unlock` + `Click` | −2,0 |
| `Bump` + `CageLow` + `Restless` | −2,3 | `Bump` + `Tantrum` | −3,1 |
| `Upgrade` + `Click` | −6,7 | `Music` sola | −13,0 |

## Dónde se ve cada fallo en el código

| Fallo | Dónde |
|---|---|
| `Calm` no suena; los 6 s finales, tampoco | No hay nada en `Cues`; la orden sale de `UI/Hud/Danger.luau` |
| La jaula baja solo cambia de color | `UI/Hud/CartHud.luau`, `showBars` |
| El tropiezo no dice cuánto quita | `UI/Hud/TripNews.luau`, `newsOf` no devuelve nada con `bump` |
| La oferta caducada suena y no dice nada | `UI/Panels/ShopPanel.luau`, `SILENT` |

## Los arreglos nuestros (2026-12-25)

| Qué | Cómo queda |
|---|---|
| El «no» en el Gigante, los códigos, las metas y la mascota | Suena, el mismo de siempre |
| La mascota que no te puede seguir | Lo dice: `That beast is gone. Try again.` |
| Los carteles de la noche y de la Legendaria, tapados por otro aviso | Su tiempo se para. Tapados más de 8 s por otra voz, ya no son noticia; detrás de una escena esperan lo que haga falta |
| El aviso de una rara que otro corta | Sigue por donde iba, en su orden, si le quedaba más de un segundo |
| El `!` de una bestia suelta | No hay fallo: se ve en el juego. Mentían los comentarios de `DeliveryTag` y `SpeedNumbers`, ya corregidos |

- **T10-D05 · Un cartel tapado espera, pero envejece a los 8 s,** los mismos que las noticias de un viaje. Se cuenta solo lo que tapan otras voces. Coste: el `20s` de
  `Deep Sleep` puede leerse hasta 8 s tarde, como ya pasaba detrás de una escena (J1-D13). Deshacerla: el segundo dato de `turn` en `Hud/NewsReel`.
- **T10-D06 · Lo cortado no se repite entero:** dice lo que le quedaba. Con varios cortes seguidos se leía lo mismo una y otra vez.
- **T10-D07 · `AlwaysOnTop` sí se dibuja.** La captura de Studio no saca esos carteles; una foto de la ventana, sí. Visto con dos carteles iguales, uno con la propiedad y
  otro sin ella, y con el `!` de verdad. J4 llegó a lo mismo el día antes.

## Lo que tiembla (por aprobar)

Va aparte, en el último commit, porque cambia lo que se ve. Usa el temblor que ya tenía la barra de una bestia inquieta. Antes y después:
`D:\desa-studio-trabajo\tanda1\galeria\temblores.gif`, visto en Studio en PC; en un teléfono no se ha mirado.

| Qué | Cómo queda |
|---|---|
| Te ha oído | La marca de esa bestia tiembla los 10 s que lo sabe |
| Jaula a menos de un tercio | Su barra, además de roja, tiembla |
| Tropiezo | Las barras de sueño dan una sacudida de 0,6 s, más fuerte cuanto más quita: una embestida, dos veces y media un bache. Nunca más de 6 grados: corriendo llegaba a 12 y tapaba la fila de debajo |

**Pedían un diseño nuevo.** Los tres primeros están hechos en [009 · C](../009-primer-ciclo/c-avisos.md); el cuarto es otra línea de esa spec:

1. **La marca de quien te ha oído sigue diciendo `Easy`** en verde, cuando el juego no te dejaría cogerla. Que diga `Shh!` en otro color mientras lo sabe.
2. **Una orden grande para la jaula,** como la de la bestia que va a despertarse. Necesita un texto y su sitio entre los avisos.
3. **Cuánto quita un tropiezo, en número:** un `-8` que salte de la barra.
4. **Una flecha en el borde de la pantalla** hacia la dormida más cercana que no se ve.

## Qué falta

- Que una persona los escuche. Nadie los ha oído, tampoco quien los midió.
- Medir en un teléfono de verdad y durante una partida.
- Jugar la partida en silencio: aquí solo se ha leído.
- Enganchar los nuevos, con sus pruebas, cuando lleguen los archivos.
