# Evidencia de aceptación · 005

## Arreglos de C6 (2026-12-24, sobre `e43bd88`)

Jugado en Studio: un jugador, PC, unos 11 minutos. Un guion de prueba, fuera de git, empuja la acción de mover de Roblox, aprieta las acciones del juego y gira la cámara; nunca escribe la posición.
En los tramos del tutorial va hacia la flecha del suelo más cercana y, al acabarse, hacia la flecha grande. Capturas en [jugado/arreglos/](jugado/arreglos/).

### T007 · La línea del tutorial

| Parcela | Captura | Entrega | Andando | Baches | Atascos |
|---|---|---|---|---|---|
| 1 | 26,6 s | 45,8 s | 36,0 s | 5 y 1 `Calm` | ninguno |
| 8 | 25,5 s | 46,6 s | 38,6 s | 4 y 1 `Calm` | ninguno |

Captura y entrega, desde que arranca el cliente. «Andando», desde que el guion empieza a seguir las flechas hasta la entrega.

- **Las flechas rodean** la fuente y el pilar en la ida desde la 8, y pasan por detrás de la caminadora de camino al círculo de `Upgrades` (01 a 04).
- **Último paso:** siguiendo las flechas se llega al círculo y se abre `Upgrades` (05). La compra no quedó comprobada: el clic del guion no compró nada. El paso 5 se saltó sembrando.
- **`Swamp`:** entre `x = -8` y `4`, a `z = -685`, todo es sólido: ya no se entra al hueco. **A la vista sigue habiendo una rendija** junto al colmillo (06): cerrarla pide cambiar la malla.

### T014 · `Calm` y el corral

| Pedido yendo a | Resbala | Quieto | Empieza | Gasta la carga |
|---|---|---|---|---|
| 20,0 studs/s, con el carro 1 y dos bestias | 2,0 studs | 0,21 s | 0,38 s | 2,56 s |
| 37,9 studs/s, con una bestia | 4,8 | 0,30 s | 0,48 s | 2,69 s |
| 38,3 studs/s, con una bestia | 6,7 | 0,36 s | 0,54 s | 2,70 s |

Los tres se pidieron en el momento de soltar el mando, y ninguno se canceló. En la captura 11, `Calm` en marcha con el jugador quieto.

Corral con 10 y con 30 bestias de las cinco etapas, dos de ellas `Large`: ninguna encima de otra, quietas ni paseando (07 a 10). Con 30, el paseo dura unos 9 s y el descanso otros tantos.

### T021 · Recorridos (empezado, no terminado)

- **Primera partida:** desde la parcela 1, primera captura, entrega, cobro (47,1 s) y caminadora (31,3 s encima). Sin tiempo total: el guion no pulsó `E` para subir y perdió casi dos minutos.
  Faltan el quinto paso y la compra.
- **Carro 1**, 2 renacimientos y `Speed` 5.400: dos bestias de `Canyon` cargadas a los 35,0 s de salir y las dos entregadas. Sin tiempo de vuelta: se paró a medias para probar `Calm`.

### Sin probar

- Parcelas 2 a 7 en el juego; las reglas, sí: 20 semillas y las ocho parcelas, en `PathRules.spec`.
- El corral con 20 en captura, y la captura de `Swamp` antes del cambio.
- Cruzar andando el centro de un círculo: el guion solo pasó a 2,4 studs del de `Upgrades` y a 1,9 del de `Rebirth`, y no se abrió nada. No vale como prueba del centro.
- El viaje a pie de E02, los carros 2 a 5, romper y arreglar, móvil, mando y más de un jugador.

### Avisos de la consola

- Cuatro texturas de las caminadoras de los niveles 2 y 3 dieron «No asset content representation found» al sembrar 2 renacimientos. No es un fallo: según C1, a C2 le salió la misma línea con las 22
  texturas de los once niveles, y todas se ven bien en sus capturas. Aquí no se miraron en el mundo.
