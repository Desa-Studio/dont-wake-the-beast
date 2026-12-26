# El primer día: diez preguntas y dónde está cada respuesta

Todo sale en el panel → el juego → **Analytics**. Los eventos nuestros aparecen al momento en **View Events**; las gráficas, unas 24 horas después. El
primer día, con pocos jugadores, mira los eventos y no los porcentajes. En Studio no se manda nada: salen en la consola con la marca `[Analytics]`.

«Marca» es desde dónde preocuparse. **Son nuestras, para empezar: ningún dato las respalda aún.** Cámbialas cuando haya una semana de verdad. Lo que cuentan otros juegos está [más abajo](#con-qué-compararnos).

| # | Pregunta | Dónde | Marca | Qué hacer |
| --- | --- | --- | --- | --- |
| 1 | ¿En qué paso se van los nuevos? | **Funnel → Onboarding**: `Start`, `Capture`, `Deliver`, `Collect`, `Train`, `Rare`, `Upgrade` | Un paso pierde más de 1 de cada 4 | Mirar ese paso en un teléfono |
| 2 | ¿Tardan demasiado? | **Custom → `StepSeconds`**, media por `CustomField01` (el paso). Son segundos desde que ven el juego | `Deliver` pasa de 120 | Lo mismo. Es la meta de la spec (E01) |
| 3 | ¿Qué hacían al irse? | **Custom → `Left`**: `CustomField01` es qué hacían y `CustomField02` hasta dónde llegaron. El valor son los segundos que jugaron | `Mother` o `Escape` ganan a `Walking` | La 4 o la 5 |
| 4 | ¿La mamá asusta y echa? | **Custom → `Mother`**: `Caught`, `Outran` o `Gone`; bioma; `First` o `Later`. Y en `Left`, los `Mother` | De cada 10 que la ven, más de 1 se va con ella | `mother_percent` a `15`; si sigue, `mother_enabled` a `false` |
| 5 | ¿Se les escapan las bestias? | **Custom → `TripEnd`** (`delivered`, `lost`, `cancelled`; bioma; y en `CustomField03`, los golpes del viaje: `0` a `4`, `5+`) y `Breakout` (bioma) | `lost` pasa a `delivered` en `Meadow` | Decírnoslo: se arregla publicando |
| 6 | ¿Usan la cama y vuelven? | **Custom → `Bed`**: `Tucked` la acuestan; `Woke` despierta con ellos dentro; `Returned` vuelven y ya creció; `Early` vuelven antes; `Roused` la sacan. `CustomField02` es qué sueño: 10 min, 1 h, 8 h | Nadie acuesta una segunda, o casi todo es `Roused` | Si pierde o duplica bestias, `bed_enabled` a `false` |
| 7 | ¿Sam vende? | **Custom → `Sam`**: `Near` se acercan, una vez por visita; `Bought`, y qué. Las monedas, en **Economy**, `Peddler` | Muchos `Near` y casi ningún `Bought`: es caro. Ningún `Near`: no lo ven | Decírnoslo. Si falla, `sam_enabled` a `false` |
| 8 | ¿Dónde se atascan después del tutorial? | **Funnel → `Goals`**, las 13 metas en orden. Las demás, en **Custom → `Goal`**: `Errand` o `Big`, y cuál | Una meta pierde más de 1 de cada 3 | Decírnoslo |
| 9 | ¿Se ayudan entre ellos? | **Economy**, `Help`, por usuarios. Al lado, los `Breakout` de la 5 | Nadie, con servidores de 4 o más | Nada el primer día: hace falta gente a la vez |
| 10 | ¿Entrenan de verdad y tocan las burbujas? | **Custom → `Training`**: el valor son segundos; `None`, `Some` o `Most` (la mitad o más) | Casi todo `None` | No se ven o no se entienden |

Los cuatro interruptores y cómo se usan: [interruptores.md](interruptores.md).

## Con qué compararnos

**Orientan, no prueban.** Roblox no publica ninguna cifra buena o mala. Casi todo lo de aquí es la palabra de una persona, con pocos jugadores y otro juego. Y nuestros primeros jugadores
serán mayores de 16, no niños.

**Lo que mira la portada, según Roblox** \[[1]\]: cuántos juegan después de vernos en ella, que es lo que más pesa; cuántos se van en su primera partida antes de 60 segundos y entre 61 y 180; cuántos días vuelven, hasta el 28; y cuántos
minutos juegan, con tope de 60 al día. Solo cuenta quien llega de la propia portada.

| Qué | Dónde está | Cifra de otros | Quién lo dice y cuánto vale |
| --- | --- | --- | --- |
| Vuelven al día siguiente (D1) | **Retention** | 10 % justo, 20 % bueno, 30 % o más, muy bueno | [Un desarrollador, en vídeo][2], juntando lo de varios. Habla de quien llega de la portada |
| Lo mismo, en un juego abierto **solo a mayores de 16**, como saldrá el nuestro | **Retention** | 21-22 % | Tres días seguidos en capturas del panel, en el Discord de Oddblock (22-12). Es lo más fiable y lo más parecido que hay, pero es un solo juego con 72, 99 y 163 jugadores al día, y tuvo anuncios |
| Vuelven a la semana (D7) | **Retention** | 8 % mínimo, 15 % bueno | El mismo |
| Vuelven al mes (D30) | **Retention** | 3 % | El mismo |
| Se van en la primera partida | **Acquisition → Home Recommendations**: antes de 60 s, y de 61 a 180 s. Solo quien llega de la portada: **en modo beta sale a cero** | Un juego bajó del 15 al 7 % limpiando sus primeros segundos | [El mismo, sobre un juego suyo][3] |
| Siguen dentro al minuto 1 y al 3 | **Engagement → New User First Session Retention** \[[4]\]. Cuenta a todos: **es la que sirve en beta** | Ninguna | — |
| Acaban el tutorial | **Funnel → Onboarding** | 64 % y 65 % | Dos juegos del mismo Discord, con captura: 505 de 785 (24-12) y 30 de 46 (17-12, sin anuncios) |
| Pulsan el anuncio (CTR) | Ads Manager | Del 1,2 al 3,9 % | Siete autores del mismo Discord, tres con captura (diciembre de 2026). Unos miles de veces visto cada uno, cuando lo dicen |
| Cuánto dura la sesión | **Engagement** | 3, 6,7 y 21-23 minutos; y 67-74 en el juego para mayores de 16 de arriba | Cuatro autores del mismo Discord; con captura, el de 6,7 y el de 67-74. Al de 3 le dijeron que no engancha. El último es la excepción, no la meta |
| La misma sesión, **en teléfono** | **Engagement**, partido por aparato | 5 minutos en teléfono y 16 en PC, en el mismo juego | La palabra de su autor, Oddblock (24-12). No sabe por qué |
| Ganan al día | **Monetization** | 318, 361 y 413 Robux | Los mismos tres días y el mismo juego para mayores de 16, con captura |

- **El CTR del anuncio no es el dato de la portada.** La portada cuenta quién **juega** después de vernos (`Play through rate`), no quién pulsa. No los compares.
- **Juegos parecidos, sin salir del panel:** al pie de **Acquisition → Home Recommendations** Roblox compara con juegos similares. Es la mejor vara cuando haya datos, y no influye en la portada \[[1]\].
- **Parte la sesión por aparato desde el primer día.** Casi todo nuestro público va en teléfono: si ahí dura mucho menos que en PC, la media lo esconde. Mira antes los fotogramas y los cierres (**Performance**).
- **Con pocos jugadores un porcentaje baila:** con 50 nuevos, cada persona son 2 puntos. Mira personas antes que porcentajes.

### El paso que más vigilar: `Collect` → `Train`

El cuarto paso del tutorial pide unos 30 segundos de caminadora (`TrainSeconds`, en `Config/Tutorial`), y puede ser mucho para un niño. **Es una sospecha:**

- **A favor:** en el embudo más grande que tenemos de otro juego, 785 jugadores con captura, entrenar es la segunda mayor caída: el 11 % (73 de 681). Y un probador del mismo Discord
  señala entrenar a mano como el sitio donde se va la gente en otro, sobre todo en teléfono; eso es su opinión, sin cifras.
- **En contra:** en el otro embudo, que empieza entrenando, tras el primer entrenamiento se fueron 2 de 41. Es mucho más pequeño: 46 jugadores.
- **En lo que coinciden los dos:** el paso que más pierde es colocar la primera mascota, el 13 % en ambos (104 de 785 y 5 de 39). Lo nuestro más parecido es `Capture` → `Deliver`: míralo igual de cerca.

Con los nuestros:

- **Qué mirar:** en **Funnel → Onboarding**, cuántos pasan de `Collect` a `Train`, comparado con los demás pasos. Y en `StepSeconds`, cuánto tardan.
- **Cuándo tocarlo:** si pierde claramente más que los otros, o más del 11 % con un centenar de jugadores, probar 15 segundos.
- **Por qué no antes:** esos 30 dan la velocidad con la que la bestia rara llega dormida a casa. Acortarlos obliga a retocar ese viaje.
- **El tutorial entero dura unos 3:20**, medido por nosotros el 25-12-2026. La marca de los 180 segundos cae **antes** de que acabe: quien se vaya ahí no lo ha terminado.

[1]: https://create.roblox.com/docs/production/promotion/discovery
[2]: https://www.youtube.com/watch?v=t5Q3XT1xYAc
[3]: https://www.youtube.com/watch?v=rKkobWed4mo
[4]: https://create.roblox.com/docs/production/analytics/engagement

## Lo que ya mide Roblox

No lo repetimos: cuánto dura la sesión y cuántos vuelven al día siguiente (**Engagement**, **Retention**), compras y pases (**Monetization**), fotogramas y cierres por tipo de aparato
(**Performance**) y errores del código (**Error Report**). Casi todo se puede partir por edad y por aparato: **mira el teléfono por separado**.

## Lo que estos datos no dicen

- Irse con la mamá detrás no prueba que se fuera por ella. Sirve para comparar: ese número, antes y después de bajar `mother_percent`.
- `Left` cuenta también a quien estaba dentro cuando se cierra un servidor, si a Roblox le da tiempo a mandarlo.
- `Loading` en `Left` es quien se fue antes de que cargara su partida.
- En `Bed`, mira **usuarios y no veces** (*Count unique user*): acostar y sacar no cuesta nada, y uno solo puede repetirlo.
- `Help` solo cuenta la ayuda que paga monedas.
- Una partida que no llega a la primera burbuja (7 s) no sale en `Training`.

## Límites

- Roblox admite 120 eventos por minuto y 20 más por jugador, y al pasarse tira los de todos. Cada jugador puede mandar 35 en un minuto cualquiera (`Config/Analytics`): ocho a la vez no lo pasan.
- Quien manda demasiados pierde los suyos, y **primero los que menos falta hacen**: al llegar a 14 se callan `Bed` y `Training`, que se repiten gratis; a 28, las monedas, los viajes, Sam y las metas sueltas; y solo a 35
  los de las primeras preguntas: los embudos, `StepSeconds`, `Left`, `Mother`, `Breakout` y `Rebirth`.
- Usamos 10 nombres de evento de los 100 que caben, 2 embudos de 10 y unas 250 combinaciones de campos de 8.000.
- **Ningún evento lleva nombre, número ni nada escrito por el jugador.** Lo comprueba una prueba (`Analytics.spec`).
- Los nombres no se cambian después de lanzar: uno nuevo empieza de cero.
