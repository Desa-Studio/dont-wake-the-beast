# Que el juego vibre

Línea de M1, rama `av-vibra`. Hoy no vibra nada.

## Diseño

Cinco vibraciones, una por momento, de un solo golpe y sin bucles. Se distinguen por la forma y no por la fuerza, porque muchos teléfonos solo
saben encender y apagar el motor.

| Vibración | Cuándo | Forma | Dura |
|---|---|---|---|
| Tropiezo | Hoyo, roca o salto con una bestia en brazos o en la carreta | Un toque seco | 0,09 s |
| Embestida | La mamá alcanza al jugador, o lo embiste una bestia salvaje | Un golpe largo que se apaga | 0,42 s |
| Latido | Cada segundo de los 4 últimos antes de que la bestia despierte | Dos toques suaves | 0,26 s |
| Despertar | Despierta, una vez por bestia | Tres golpes fuertes seguidos | 0,68 s |
| Premio | La bestia llega al corral | Una ola que sube y se corta | 0,40 s |

- **Pocas.** Un latido por segundo en los 4 últimos, y ninguno con un `Calm` propio en marcha. Un tropiezo no vuelve a vibrar hasta pasado
  un segundo. Si llegan dos a la vez manda la más importante: despertar, embestida, premio, tropiezo, latido.
- **Sin vibrar:** los pasos de la mamá (serían seguidos), los botones y las compras. En el primer viaje del tutorial la bestia no puede
  despertar, así que no hay latidos.
- **Solo a quien lo nota.** Se pide cuando el jugador usa la pantalla táctil o el mando. Con teclado no se pide: haría vibrar un mando dejado en
  la mesa.
- **Interruptor** `Vibration` en `Settings`, encendido de fábrica, en la fila del pijama. Al encenderlo vibra una vez, para que se sepa cómo es.
- **Perfil: sigue en la versión 12.** El ajuste es opcional: quien nunca lo ha tocado no lo tiene guardado, y eso significa encendido. Ningún
  perfil guardado cambia, un servidor anterior sigue abriendo los que guarde este y la 13 queda libre.
- **Piezas.** `Config/Haptics` (formas y tiempos), `Rules/HapticRules` (latidos y prioridad), `Infra/Vibration` (el motor: un `HapticEffect` por
  vibración, hecho una vez) y `Effects/Haptics` (cuándo).

## Qué lo admite

Según la [documentación de `HapticEffect`](https://create.roblox.com/docs/reference/engine/classes/HapticEffect) del 2026-12-18: iPhone y
Android con motor (casi todos los iPhone, Pixel y Galaxy), mandos de PlayStation y Xbox y Quest Touch. Las prácticas recomendadas de Roblox no
dicen nada de vibración. `HapticService` está superado y no se usa.

Del [aviso de lanzamiento](https://devforum.roblox.com/t/3660577) y el [de noviembre de 2025](https://devforum.roblox.com/t/4067702), y lo que
hace el juego con ello:

| Lo que dicen | Lo que hacemos |
|---|---|
| Por debajo de 0,1 de fuerza algunos aparatos no hacen nada | Ninguna vibración pide menos de 0,15 |
| Destruir un efecto cuando acaba cerraba Studio | Se hacen una vez y se guardan |
| Un jugador dice que `Stop` no para su mando, y otro que los bucles fallan en su iPhone | Todas duran menos de un segundo y ninguna es un bucle |
| En un iPhone, en lugares con chat de voz, a veces no vibra | No se puede arreglar desde el juego |
| En mayo de 2025, un mando conectado al teléfono o a un Mac no vibraba | No consta que se haya arreglado. No falla: no vibra |

## Comprobado

- Pruebas con la regla en rojo primero. Con `tanda-1` (f96124c9) dentro, todas en verde: vibración, ajustes, perfil, seguridad, efectos y piezas
  (837); `Layouts` y `CleanScreen` (151); controles y `App` (1.402). Tipos, linter y arquitectura, limpios.
- El motor acepta las cinco formas: se leen de vuelta con `GetWaveformKeys`, punto por punto.
- Revisión con contexto limpio: nada grave. De sus seis puntos menores se arregló uno (en la carreta, el segundo despertar no vibraba si llegaba
  antes de dos segundos).

- Jugado en Studio en un iPhone 13 simulado, con una copia que anota cada vibración pedida:

| Momento | Qué se pidió |
|---|---|
| Hoyo y roca, mandados por el servidor | Tropiezo, 0,02 s después |
| Salto con la bestia, con el botón del juego | Un tropiezo |
| Embestida y mordisco de la mamá, mandados por el servidor | Embestida las dos veces |
| Barra que se vacía, dos veces | Cuatro latidos, uno por segundo, y un solo despertar al llegar a cero |
| `Calm` tras el segundo latido | Ni un latido más |
| Entregar entrando a pie en el corral | Un premio |
| Encender el interruptor | Un premio; al apagarlo, nada |
| Roca y embestida con el interruptor apagado | Nada, y el servidor guarda `vibration = false` |

- La fila se lee bien en el teléfono, con el candado del pijama y con el pijama ya ganado (`av-vibra.png` en la galería).

## Lo subido a Roblox

`assets/ui/iconos/Vibration.png`, imagen `135243493343418`, el 2026-12-25 desde «DWTB Creature Lab» y a nombre del grupo. Aprobada, privada
(`IsPublicDomain` falso) y sin venta. El sí del usuario, ese día en el chat del orquestador, que lo transmitió: «Sí, si es privado», a la
pregunta «¿Puedo subir a Roblox lo que dibujemos nosotros, siempre privado, sin preguntarte cada vez?».

## Falta

1. **Sin jugar:** pisar un hoyo andando, una mamá de verdad detrás, la oferta de `Second Chance`, la carreta y el mando. Están en las pruebas.
2. **Sentirlo en un teléfono de verdad**, mejor en un Android barato y un iPhone, y en un mando:
   - ¿Se distinguen las cinco sin mirar? Las más parecidas son embestida y premio en un motor que solo enciende y apaga.
   - ¿El latido se nota y no molesta? ¿Son demasiado flojos 0,4 y 0,5?
   - ¿El tropiezo se nota al pasar una fila de hoyos, o cansa?
   - Con el interruptor apagado no vibra nada, y con la vibración quitada en el teléfono tampoco.

## Se queda así

- Si otro jugador calma en silencio a la bestia, la barra que ve quien la lleva sigue bajando (spec 012, AM), y el latido va con ella.
- Una bestia que ya no puede despertar, junto a otra despierta en la carreta, puede dar algún latido de más antes de pararse.
