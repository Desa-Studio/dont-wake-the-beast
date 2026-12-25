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
