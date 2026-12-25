# 008 · T7 Cinco jugadores falsos

Cinco personajes que juegan solos contra el servidor entero de las pruebas, con semilla fija, para encontrar lo que una prueba escrita a mano no
imagina.

## Qué se quería

1. De cada uno: fallos del servidor, estados de los que no se sale, lo que sobra al irse y si llega a cada cosa cuando dice la spec 001.
2. Los cinco a la vez, en un servidor.
3. Que se queden en `tests/`, baratos de correr.

## Qué se hizo

Viven en `tests/playtest/`. Andan a la velocidad que les pone el servidor, rodean lo sólido con las reglas de camino del juego y piden por la red
como un cliente.

| Personaje | Cómo juega |
|---|---|
| `runner` | Un jugador activo: cambia de bestia y de bioma, mejora, entrena y renace |
| `shopper` | Compra, equipa, vende y cancela; paga, cierra el aviso o no contesta |
| `masher` | Hasta cuatro acciones cualesquiera por paso, mientras corre y salta |
| `idler` | Se va, muere o se para a mitad de una captura, de la vuelta, de un `Calm`, de la ventana de escape o de entrenar |
| `waker` | Coge las mejores y las despierta a saltos; con carro, todas a la vez |

Cada dos segundos de juego se mira el servidor entero (`WholeServer`, sacado de `Mayhem`), lo que los servicios cuentan como fallo, cualquier error de la
consola y si el servidor devuelve a su sitio a quien anda bien. Al pararlos a mitad de lo que hagan, cada uno tiene que poder soltarlo todo, traer una
bestia, cobrar, entrenar, abrir un aviso de compra, tener lo que pagó, morir y traer otra (`Proof`). Cuando se van todos no queda una sesión, una carreta ni una bestia suelta, y ningún servicio guarda a quien ya no está (`Leftovers`).

## Decisiones

- **T7-D01 · Los plazos de la spec se piden solo al `runner`,** solo y con una semilla. Los demás juegan mal aposta. Deshacerla: quitar esa prueba.
- **T7-D02 · No hay motor:** ni choques ni física, así que rodean lo sólido pero nadie los empuja, y no esquivan a las bestias salvajes. Lo que dicen de
  perder una bestia lejos es pesimista.

## Qué se encontró

- **Ningún fallo del servidor y nadie atascado** en 56 partidas de otras ocho semillas: cada uno solo (45 min), los cinco nuevos juntos y los cinco veteranos juntos, con
  los cinco biomas y carro.
- **Un arreglo, en un doble de pruebas:** el del guardado se quedaba con los perfiles cerrados. El de verdad no.
- **El progreso, solo, cae en los plazos;** con el servidor lleno, no. Mismo jugador activo, en segundos:

| | Plazo | Solo (8 partidas) | Con los otros cuatro (6) | Ocho activos (48 jugadores) |
|---|---|---|---|---|
| Primera bestia | 120 | 47 | 48 | 47; 6 de 48 tardan más, hasta 244 |
| Primera mejora | 180 | 130; 2 de 8 tardan más, hasta 202 | 176 | 161; 15 de 48 tardan más, hasta 310 |
| Primer renacimiento | 720–1.080 | 950; 8 de 8 dentro | 1.073; 3 de 6 dentro | 1.143; 14 de 48 dentro, hasta 1.493 |
| Segundo renacimiento | 2.100–2.700 | 2.596; 8 de 8 dentro | 2.639; 5 de 6 dentro | 13 de 48 llegan antes de 2.700 |

  Los plazos hablan de un jugador solo o «activo», y `tests/balance` los mide sin nadie más. En `Meadow` duermen 11 bestias y cada una tarda 45 s en volver: con ocho
  nuevos a la vez, no dan. Cambiarlo es del balance, y lo decide el usuario.

## Evidencia

- **Nube (2026-12-25):** `playtest`, `security`, guardado, viaje, tienda, códigos e invitaciones, NNN pruebas en verde.
- **Cazan fallos puestos a propósito,** uno cada vez: la tienda ocupada para siempre, seguir muerto con el personaje nuevo, un servicio que guarda a quien se fue,
  una carreta que se queda, un error en un bucle, otro al irse un jugador y un retroceso sin motivo.
- **Lo que cuestan:** un día de cinco jugadores, unos dos segundos.

## Qué falta

- Decidir si se hace algo con el servidor lleno.
- Lo mismo con el motor de verdad: en Studio, con varios clientes.
