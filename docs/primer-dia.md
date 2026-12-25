# El primer día: diez preguntas y dónde está cada respuesta

Todo sale en el panel → el juego → **Analytics**. Los eventos nuestros aparecen al momento en **View Events**; las gráficas, unas 24 horas después. El
primer día, con pocos jugadores, mira los eventos y no los porcentajes. En Studio no se manda nada: salen en la consola con la marca `[Analytics]`.

«Marca» es desde dónde preocuparse. **Son nuestras, para empezar: ningún dato las respalda aún.** Cámbialas cuando haya una semana de verdad.

| # | Pregunta | Dónde | Marca | Qué hacer |
| --- | --- | --- | --- | --- |
| 1 | ¿En qué paso se van los nuevos? | **Funnel → Onboarding**: `Start`, `Capture`, `Deliver`, `Collect`, `Train`, `Rare`, `Upgrade` | Un paso pierde más de 1 de cada 4 | Mirar ese paso en un teléfono |
| 2 | ¿Tardan demasiado? | **Custom → `StepSeconds`**, media por `CustomField01` (el paso). Son segundos desde que ven el juego | `Deliver` pasa de 120 | Lo mismo. Es la meta de la spec (E01) |
| 3 | ¿Qué hacían al irse? | **Custom → `Left`**: `CustomField01` es qué hacían y `CustomField02` hasta dónde llegaron. El valor son los segundos que jugaron | `Mother` o `Escape` ganan a `Walking` | La 4 o la 5 |
| 4 | ¿La mamá asusta y echa? | **Custom → `Mother`**: `Caught`, `Outran` o `Gone`; bioma; `First` o `Later`. Y en `Left`, los `Mother` | De cada 10 que la ven, más de 1 se va con ella | `mother_percent` a `15`; si sigue, `mother_enabled` a `false` |
| 5 | ¿Se les escapan las bestias? | **Custom → `TripEnd`** (`delivered`, `lost`, `cancelled`, y bioma) y `Breakout` (bioma) | `lost` pasa a `delivered` en `Meadow` | Decírnoslo: se arregla publicando |
| 6 | ¿Usan la cama y vuelven? | **Custom → `Bed`**: `Tucked` la acuestan; `Woke` despierta con ellos dentro; `Returned` vuelven y ya creció; `Early` vuelven antes; `Roused` la sacan. `CustomField02` es qué sueño: 10 min, 1 h, 8 h | Nadie acuesta una segunda, o casi todo es `Roused` | Si pierde o duplica bestias, `bed_enabled` a `false` |
| 7 | ¿Sam vende? | **Custom → `Sam`**: `Near` se acercan, una vez por visita; `Bought`, y qué. Las monedas, en **Economy**, `Peddler` | Muchos `Near` y casi ningún `Bought`: es caro. Ningún `Near`: no lo ven | Decírnoslo. Si falla, `sam_enabled` a `false` |
| 8 | ¿Dónde se atascan después del tutorial? | **Funnel → `Goals`**, las 13 metas en orden. Las demás, en **Custom → `Goal`**: `Errand` o `Big`, y cuál | Una meta pierde más de 1 de cada 3 | Decírnoslo |
| 9 | ¿Se ayudan entre ellos? | **Economy**, `Help`, por usuarios. Al lado, los `Breakout` de la 5 | Nadie, con servidores de 4 o más | Nada el primer día: hace falta gente a la vez |
| 10 | ¿Entrenan de verdad y tocan las burbujas? | **Custom → `Training`**: el valor son segundos; `None`, `Some` o `Most` (la mitad o más) | Casi todo `None` | No se ven o no se entienden |

Los cuatro interruptores y cómo se usan: [interruptores.md](interruptores.md).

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
