# Prueba técnica D40 · Server Authority con carga en brazos y carro tirado a pie

- **Tarea:** R001-T013 · **Fecha:** 2026-12-12 · **Código:** `spikes/authority/` (desechable)
- **Pasa si:** en el teléfono de referencia, con datos móviles, no hay saltos visibles con la caja
  en brazos ni con el carro, y un cliente que intenta moverse al triple de velocidad no mueve al
  personaje en el servidor.
- **Resultado:** **pendiente del teléfono y de la firma de los tres.** En Studio, con red móvil
  simulada, Server Authority pasa los dos casos y el intento de trampa; el modo de reserva mueve
  igual de bien pero deja pasar la trampa.

## Qué se montó

Dos proyectos de Rojo con la misma pista y los mismos guiones:

- `spike.project.json`: `Workspace.AuthorityMode = Server`. El servidor corre la simulación y el
  cliente predice.
- `fallback.project.json`: el modo de reserva de la guía. El cliente mueve al personaje y simula
  el carro (`SetNetworkOwner`), y el servidor mira la posición cuatro veces por segundo.

La pista (`Server.server.luau`) mide unos 240 studs: tres giros (45°, 90° y 45°), dos rampas de
14° y una fila de diez baches. En la salida hay cuatro pedestales con aviso: «Empty hands»,
«Carry box», «Pull cart» y «Speed x1.4 on/off».

- **Caso A, caja en brazos:** una caja de 2,6 studs soldada delante del pecho, sin colisión.
- **Caso B, carro:** un solo ensamble sobre patines de poca fricción, con cuatro postes
  decorativos sin masa, y un único enganche (`RodConstraint` de 4 studs) al personaje.

El cliente (`Client.client.luau`) pinta un marcador: modo, caso, velocidad, ping, fotogramas,
memoria, lo que el servidor ve del personaje, y los **saltos**. Un salto es un fotograma en el que
el personaje o el carro se movió más de 2,5 veces lo que su velocidad permite, más 0,9 studs: es
como se ve una corrección del servidor.

## Ajustes de proyecto que exige Server Authority

Rojo 7.7.1 los escribe en el lugar. Tres son enumerados y no booleanos:

```json
"Workspace": {
	"$properties": {
		"AuthorityMode": "Server",
		"NextGenerationReplication": "Enabled",
		"PlayerScriptsUseInputActionSystem": "Enabled",
		"SignalBehavior": "Deferred",
		"UseFixedSimulation": "Enabled",
		"StreamingEnabled": true
	}
}
```

Además, según la guía de Roblox «Server authority model» (2026-12-11): la lógica de juego que
afecta a la simulación va en un `ModuleScript` que cargan servidor y cliente y se ata con
`RunService:BindToSimulation`; la entrada se lee del Input Action System; el estado propio viaja
en atributos, de 50 caracteres como máximo si son texto; y `Tool` no está soportado del todo.

## Lo medido en Studio

Un Play de un jugador. El recorrido lo hizo un guion en el cliente que mantiene pulsado «avanzar»
y orienta la cámara por los puntos de la pista; la red se simuló con `settings().Network` (los
valores de los perfiles «Standard Mobile (4G/LTE)» y «Bad Connection (3G)» de Studio).

| Modo | Caso | Velocidad | Red | Ping | Vuelta | Saltos | Saltos del carro |
|---|---|---|---|---|---|---|---|
| Server Authority | caja | 16 | sin simular | 0 ms | 17,9 s | 0 | — |
| Server Authority | caja | 16 | 4G | 116 ms | 17,9 s | 0 | — |
| Server Authority | caja | 22,4 | 4G | 116 ms | 13,0 s | 0 | — |
| Server Authority | carro | 22,4 | 4G | 115 ms | 13,6 s | 0 | 0 |
| Server Authority | carro | 22,4 | 3G | 371 ms | 13,8 s | 0 | 0 |
| Server Authority | carro | 16 | 4G | 126 ms | 19,3 s | 0 | 0 |
| Reserva | carro | 22,4 | 4G | 123 ms | 13,5 s | 0 | 0 |

El carro llegó derecho en todas las vueltas. Con Server Authority, el dueño de red del personaje
es el servidor (`GetNetworkOwner()` devuelve `nil`); en el modo de reserva es el jugador.

### El intento de trampa (paso 5)

Con el carro enganchado y 4G simulado, el cliente hizo tres cosas por su cuenta:

| Intento | Server Authority | Modo de reserva |
|---|---|---|
| Triplicar su `WalkSpeed` y andar 3 s | Avanzó 42,3 studs, lo de la velocidad normal. El servidor nunca vio más de 16,1 studs/s y el `WalkSpeed` del cliente volvió a 16. | Avanzó 101,4 studs. El servidor vio un pico de 137 studs/s y anotó 7 infracciones; el personaje se movió. |
| Escribir su posición 40 studs más allá | En menos de 2 s estaba otra vez donde el servidor lo tenía. | La posición quedó aceptada. |
| Darse una velocidad de 150 studs/s | Sin efecto. | No se probó. |

En el servidor, con Server Authority, la posición del personaje no cambió con ninguno de los tres.

## Lo que falta

- **El teléfono (paso 4).** Studio simula el retardo y la pérdida de la red, no el procesador de
  un Android de gama baja, que con Server Authority además repite fotogramas al corregir. El lugar
  de prueba queda publicado en el universo de pruebas para recorrerlo con datos móviles y anotar
  lo que diga el marcador.
- **Más de un jugador.** Todo se midió con uno solo. Las correcciones aparecen sobre todo cuando
  otro jugador hace algo que el cliente no pudo predecir (un empujón, un choque con otro carro).
- **El código del juego.** Aquí el personaje usa el movimiento por defecto. El viaje real añadirá
  lógica propia (peso, sueño de la bestia), que tendrá que ir en la simulación compartida.

## Decisión

Pendiente. Propuesta, a confirmar con el teléfono: **Server Authority para todo el proyecto.**
Mueve la caja y el carro sin saltos con 4G y con 3G simulados, y cierra por sí solo la trampa de
velocidad y la de posición, que en el modo de reserva exigirían código propio de vigilancia y
corrección.

Confirman los tres desarrolladores: _pendiente_.
