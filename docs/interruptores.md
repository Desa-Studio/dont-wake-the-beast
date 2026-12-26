# Interruptores: apagar algo sin publicar

Si algo sale mal con gente dentro, estas cuatro claves lo apagan o lo suavizan **sin publicar el juego ni echar a nadie**. Se ponen donde los códigos de
regalo: panel → el juego → **Configs → Create config**. Sin ninguna clave, el juego va como viene de fábrica: **para lanzar no hace falta crear
ninguna**.

| Clave (así, en minúsculas) | Tipo | Valor de fábrica | Para apagar o bajar | Qué ve quien juega |
| --- | --- | --- | --- | --- |
| `mother_enabled` | Boolean | `true` | `false` | Ninguna mamá se despierta, tampoco la primera. La que esté corriendo se vuelve a dormir sin morder |
| `mother_percent` | Number, entero de 0 a 60 | `40` | `15` | De cada 100 veces que podría venir, viene esas. `0` es ninguna |
| `sam_enabled` | Boolean | `true` | `false` | Sam se va en el momento, con su poste y su aviso. A nadie se le cobra una compra a medias |
| `bed_enabled` | Boolean | `true` | `false` | `Bed closed` en la cama y `Closed` en las fichas. **La bestia que ya duerme termina su sueño y sale más grande**, o se la puede despertar |

## Encender la `Golden Hour`

Esta clave va al revés que las de arriba: viene **apagada** y enciende algo.

| Clave | Tipo | Valor de fábrica | Para encenderla | Qué ve quien juega |
| --- | --- | --- | --- | --- |
| `golden_hour_enabled` | Boolean | `false` | `true` | Todos los sábados, de 19:00 a 20:00 UTC (14:00 en Bogotá, 20:00 en Madrid en invierno), todas las noches traen sorpresa y salen cinco veces más bestias mutadas; en el primer minuto cambian también muchas de las que ya dormían. Desde el día antes, un cartel en la plaza lleva la cuenta atrás |

- Se enciende **una vez** y vuelve sola cada semana. Hazlo antes del viernes a las 19:00 UTC para que salga la cuenta atrás entera.
- Encendida en mitad de la hora, empieza en ese momento. Apagarla la corta al momento; las bestias mutadas que ya salieron se quedan.
- Borrar la clave la apaga.

## Cómo se usa

1. Crea la clave con su tipo, escribe el valor y **publica**: guardada sin publicar no hace nada.
2. Llega a los servidores abiertos en segundos; como mucho, 5 minutos.
3. Entra al juego y míralo. Para volver atrás, pon el valor de fábrica o borra la clave, y publica.

## Lo que conviene saber

- `mother_percent` no toca a la **primera** mamá de cada niño: en `Meadow` viene siempre, porque enseña. Para quitarla también, `mother_enabled` en `false` o el
  porcentaje en `0`.
- Es un entero: `15`, no `0.15`. Un número con decimales, fuera de 0 a 60, o un tipo equivocado **no se aplica**. Los servidores abiertos se quedan con lo que había;
  **los que se abran después van como de fábrica**, porque no saben qué había. Por eso el paso 3 no se salta. El servidor lo avisa en su registro
  (`mother_percent has to be a whole number from 0 to 60`).
- Apagar a Sam y encenderlo en la misma visita le pone precios nuevos, según lo que gane cada uno en ese momento.
- Si Roblox no contesta al abrir un servidor, ese servidor va como de fábrica y vuelve a preguntar cada 30 segundos, también si la pregunta se quedó colgada. Si deja de contestar después, sigue con lo último que supo.
- Solo lo decide el servidor. Al jugador le llega qué está apagado, nada más; no hay ninguna petición con la que un cliente pueda encenderlo.
- Con qué mirar si hace falta tocarlos: [primer-dia.md](primer-dia.md).
