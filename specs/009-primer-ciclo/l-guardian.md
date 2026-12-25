# 009 · L Un guardián te persigue (prototipo)

Rama `g1-gigante`. Apagado: `Enabled = false` en `src/shared/Config/Guards.luau`. Sale del hallazgo H09.

## Qué se quería

Que volver a casa con algo valioso dé miedo del divertido: oyes que alguien viene detrás y decides entre correr, que hace que cada tropiezo cueste el
doble, o ir despacio y que te alcance. Nunca quita la bestia.

## Cómo queda

1. Coges una `Rare` o mejor. Detrás de ti despierta **su mamá**: la misma especie, hasta 1,7 veces más grande. Se lee `Mom woke up! Stay ahead of her!`.
2. Tarda 1,6 s en levantarse y corre por donde tú pasaste, así que rodea lo que tú rodeaste.
3. Va un 20 % más rápida que tu paso con la carga y siempre más lenta que tu `Sprint`. El barro y una bestia inquieta te frenan a ti, no a ella.
4. Se nota sin mirar atrás: pasos cada vez más fuertes, un temblor en cada uno, su sombra por delante y el pie de la pantalla que se oscurece. Si se pone
   entre la cámara y tú, se vuelve transparente solo para ti.
5. Si te alcanza, quita 8 de sueño y se sienta 3 s. Dos veces como mucho. Con la oferta de `Second Chance` abierta, espera.
6. En la puerta del bioma, o a los 28 s, se vuelve a dormir. Si no te tocó: `You got away!`.

No sale durante el tutorial, de noche, ni si la vuelta ya era difícil: solo despierta cuando, andando y con un bocado, la bestia seguiría llegando `Easy`.

## Decisiones

| Id | Regla | Motivo | Deshacerla |
|---|---|---|---|
| L-D01 | Quien persigue es la mamá de la bestia, no un guardián aparte | Se entiende sin explicarlo, da más risa que miedo y usa las mallas de las 25 especies sin subir nada | Una especie fija por bioma en `Services/Guards` |
| L-D02 | Al final se duerme, no se queda triste ni enfadada | Un niño no debe sentir que robó una cría | `CLIPS.Leave` en `GuardView` |
| L-D03 | La persecución acaba en la puerta del bioma | Es una meta que se ve. Cruzarla con alguien detrás fue lo mejor de lo jugado en H09 | `gate` en `Rules/GuardRules` |
| L-D04 | Su paso sale del tuyo, no es un número fijo | Hasta unos 11.000 de `Speed`, andar es más lento que ella y correr más rápido. Por encima, el tope de velocidad casi no deja sitio a correr y ya no alcanza a nadie | `PaceShare` |
| L-D05 | Un bocado no baja ninguna barra de 15 | Quita sueño, nunca la bestia. Lo que la despierta sigue siendo el camino | `bumped` en `Services/Trip` |
| L-D06 | Correr no dobla el bocado | A quien corre casi nunca lo alcanza; si pasa, no se castiga lo que le pedimos hacer | `HazardRules.loss` |
| L-D07 | De noche no despierta, y si cae la noche se duerme | De noche todas las bestias duermen profundo (spec 007, J1) | `isNight` en `Services/Guards` |
| L-D08 | Solo despierta si la vuelta es fácil | Jugándolo, obedecer a «Run!» con una `Easy` justa me la despertó: cada hoyo corriendo quita 16, el doble que un bocado. Así va contra el aburrimiento y no contra quien ya va apurado | `hasRoom` en `Rules/GuardRules` |
| L-D09 | El aviso dice `Stay ahead of her!`, no «corre a la puerta» | Los hoyos de `Meadow` están justo antes de la puerta: mandar correr hasta ella era mandar a tropezar | `Copy/Trip` |

## Los números, a mano

`src/shared/Config/Guards.luau`: a quién despierta, distancia, paso, bocados y cansancio. `Config/Trip.Bumps.guard`: lo que quita. `Config/GuardLook.luau`:
tamaño, sombra, temblor y oscuridad.

## Lo que se ve en números

Andando en línea recta, sin hoyos ni mejoras, con una bestia de cada bioma:

| Bestia | `Speed` | Andando | Corriendo cuando la oyes cerca |
|---|---|---|---|
| `Meadow`, `Rare` | 150 | no despierta | — |
| `Meadow`, `Rare` | de 300 a 1.000 | 1 bocado; llega con 32 a 52 de sueño | ninguno, con 1 a 3 s de carrera; llega con 43 a 61 |
| `Meadow`, `Rare` | 1.500 o más | no lo alcanza | no hace falta |
| `Meadow`, `Epic` | de 1.500 a 3.000 | 1 bocado; llega con 31 a 47 | ninguno, con 1 a 2 s; llega con 41 a 55 |
| `Swamp` y `Canyon` | donde la vuelta es fácil | no alcanza a nadie | no hace falta |

## Qué se jugó

En Studio, en local, el 2026-12-25, con el prototipo encendido solo en una copia. Con teclado, en `Meadow`, cargando una Snorehorn (`Rare`):

| `Speed` | Qué hizo | Qué pasó |
|---|---|---|
| 200 | Andar | Lo alcanzó a los 10 s; en la puerta la tenía otra vez a 17 studs |
| 200 | Correr tarde y por los hoyos | Llegó con la bestia a punto de despertar, y en otra la perdió. De aquí salen L-D08 y L-D09 |
| 700 | Esperar un segundo antes de salir | Lo alcanzó a los 5,6 s |
| 700 | Salir enseguida y correr 2 s | Lo alcanzó a siete studs de la puerta. Es el clip |
| 700 | Galaxy A06 simulado, correr 3 s | No lo alcanzó en toda la carrera; me paré cinco studs antes de la puerta |

- El aviso se lee en el A06 y no pisa los botones. Sin errores en la consola.
- Lo que más sueño quita no es ella: son los hoyos. En la última vuelta, 57 → 20 en dos segundos, y solo 8 eran suyos.
- El clip y la lámina: `D:\desa-studio-trabajo\autonomo\galeria\l-guardian.gif`, `.mp4` y `.png`. El vídeo entero tiene un parpadeo negro porque la ventana de
  Studio se minimizó un instante; no es del juego. Las dos fotos de arriba de la lámina son de antes de L-D08.

## No comprobado

- `You got away!` no se vio en el juego; está probado con dobles.
- Los sonidos: el agente no oye. Los pasos usan el golpe de un tropiezo, con volumen según la distancia; el despertar y la huida, dos sonidos que ya había.
- Con el dedo o con mando, con dos personas, con carreta y en otros biomas. Ni el coste en fotogramas ni el ritmo: lo segundo lo simula X1.

## Qué cambiaría tras jugarlo

1. **Que siga siendo peligrosa después de `Meadow`.** Hoy, donde la vuelta es fácil, ya no alcanza a nadie. Probaría a que se levante en 1 s y a que la
   persecución dure hasta la puerta siguiente.
2. **Un premio pequeño por escapar limpio,** atado a la bestia (unos segundos de lo que produce). Ahora correr solo evita perder.
3. **Un sonido propio para sus pasos.** Es lo que más miedo puede dar y ahora es prestado.
4. **Verla menos por delante.** Cuando tapa la cámara se transparenta, pero el cuerno naranja sigue llamando la atención: `Between` de 0,65 a 0,8.
5. **No la pondría en todas las `Rare`,** sino en una de cada dos o tres. Que no se sepa si viene es parte del susto.
