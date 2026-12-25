# 009 · L Un guardián te persigue (prototipo)

Encendido desde `996fa319`: `Enabled = true` en `src/shared/Config/Guards.luau`. Sale del hallazgo H09.

## Qué se quería

Que volver a casa con algo valioso dé miedo del divertido: oyes que alguien viene detrás y decides entre correr, que hace que cada tropiezo cueste el
doble, o ir despacio y que te alcance. Nunca quita la bestia.

## Cómo queda (tercera vuelta)

0. **La primera vez es siempre en `Meadow`** y es fácil: viene seguro, corre menos, muerde una vez y ese mordisco no quita nada. `Mom woke up! Sprint to get away!`. Hasta entonces no sale ninguna en otro bioma.
1. Después, coges una `Rare` o mejor. Dos de cada cinco veces despierta **su mamá**: la misma especie, hasta 1,7 veces más grande y nunca más de 9 studs de ancho ni 16 de largo. `Mom woke up! Stay ahead of her!`.
2. La cámara mira atrás 0,95 s: abre un ojo, se alza furiosa y la cámara vuelve. Tus pies siguen yendo hacia donde ibas. Con menos movimiento no hay mirada.
3. Se levanta en 1,6 s, o en 1 s si vas rápido. Arranca a toda velocidad hasta ponerse a 15 studs y desde ahí te gana terreno poco a poco.
4. Va siempre entre tu paso andando y tu carrera: andando te alcanza y corriendo la dejas atrás, con cualquier `Speed`.
5. Cerca, su sombra te cubre antes que ella, saltan polvo y pétalos a tu alrededor y ella corre a tu lado, por donde haya sitio: ni la tapas ni te tapa, y no atraviesa rocas, monumentos ni muros.
6. Un bocado quita 8 de sueño, nunca por debajo de 15, y ella se sienta 3 s. Dos como mucho.
7. Mientras te persigue, cualquier golpe del camino quita el 30 %: un hoyo corriendo, 4,8 en vez de 16. Mientras se levanta, y 0,4 s más, no quita nada: la cámara mira hacia atrás.
8. Acaba en la puerta del bioma o, a partir de `Swamp`, en la del anterior. También a los 28 s, o si te quedas sin esa bestia.
9. Si corrió 3 s o más tras de ti y no te tocó, cobras 15 s de lo que produce esa bestia: `You got away!`, papelitos y las monedas.

No sale durante el tutorial, de noche, ni si la vuelta ya era difícil: solo despierta cuando, andando y con un bocado, la bestia seguiría llegando `Easy`.

## Decisiones

| Id | Regla | Motivo | Deshacerla |
|---|---|---|---|
| L-D01 | Quien persigue es la mamá de la bestia, no un guardián aparte | Se entiende sin explicarlo, da más risa que miedo y usa las mallas de las 25 especies sin subir nada | Una especie fija por bioma en `Services/Guards` |
| L-D02 | Al final se duerme, no se queda triste ni enfadada | Un niño no debe sentir que robó una cría | `CLIPS.Leave` en `GuardView` |
| L-D03 | La persecución acaba en la puerta del bioma | Es una meta que se ve. Cruzarla con alguien detrás fue lo mejor de lo jugado en H09 | `gate` en `Rules/GuardRules` |
| L-D04 | Su paso sale del tuyo, no es un número fijo | Va a medio camino entre tu paso y tu carrera, y como mucho 2,5 studs por segundo por encima de tu paso: funciona igual para un nuevo que para un avanzado | `speedFor` en `Rules/GuardRules` |
| L-D05 | Un bocado no baja ninguna barra de 15 | Quita sueño, nunca la bestia. Lo que la despierta sigue siendo el camino | `bumped` en `Services/Trip` |
| L-D06 | Correr no dobla el bocado | A quien corre casi nunca lo alcanza; si pasa, no se castiga lo que le pedimos hacer | `HazardRules.loss` |
| L-D07 | De noche no despierta, y si cae la noche se duerme | De noche todas las bestias duermen profundo (spec 007, J1) | `isNight` en `Services/Guards` |
| L-D08 | Solo despierta si la vuelta es fácil | Jugándolo, obedecer a «Run!» con una `Easy` justa me la despertó: cada hoyo corriendo quita 16, el doble que un bocado. Así va contra el aburrimiento y no contra quien ya va apurado | `hasRoom` en `Rules/GuardRules` |
| L-D09 | El aviso dice `Stay ahead of her!`, no «corre a la puerta» | Los hoyos de `Meadow` están justo antes de la puerta: mandar correr hasta ella era mandar a tropezar | `Copy/Trip` |
| L-D10 | La mirada atrás no le quita la cámara al jugador: se cambia un instante después de que la lean los guiones de Roblox y se devuelve antes de que el motor mueva al personaje | Devolverla al empezar el fotograma siguiente era tarde: jugándolo, el jugador corría hacia ella | `Infra/CameraGlance` |
| L-D11 | Primero arranca muy rápido y luego se acerca despacio | Quien va rápido salía con 60 studs de ventaja y no la veía nunca. Así el susto es igual en los cinco biomas | `RushTimes`, `NearStuds`, `CloseStuds` |
| L-D12 | Viene dos de cada cinco veces | Que no se sepa si viene es parte del susto | `Chance` |
| L-D13 | Desde `Swamp`, la persecución llega a la puerta del bioma anterior | Cambia L-D03: allí se cruza un bioma en 9 s. En `Meadow` acaba en su puerta | `gateOf` en `Rules/GuardRules` |
| L-D14 | Un golpe quita el 30 % mientras te persigue | No se castiga correr, que es lo que le pedimos. Vale para hoyos, rocas, saltos y embestidas | `ChasedBumps` en `Config/Trip` |
| L-D15 | Escapar limpio paga 15 s de esa bestia, en el momento | Correr tiene premio y no solo evita perder. Exige 3 s de persecución y seguir llevando esa bestia: no sirve salir y entrar por la puerta | `CleanCoinSeconds`, `CleanSeconds` |
| L-D17 | La primera mamá sale siempre, solo en `Meadow`, y no quita nada | Enseña el juego sin perder. Quien nunca coge una `Rare` allí no conoce a ninguna: es a propósito | `comes` y `FirstCloseStuds` |
| L-D18 | Se guarda en el perfil como `metMom`, un campo opcional y sin versión nueva | Las versiones 10 y 11 las usan otras líneas. Quien no lo tiene es que no la conoce | `Types/Profile` |
| L-D19 | Cuenta como conocida en cuanto llega a correr tras de ti | Si no, soltando la bestia a tiempo la primera se repetía sin fin | `meet` en `Services/Guards` |
| L-D20 | Tamaño con tope por ancho y por largo | La `Epic` de `Volcano` medía 22 studs de largo y se comía la pantalla | `MostWide`, `MostLong` |
| L-D21 | Esquiva lo sólido con el mapa que el cliente ya conoce, no preguntando al motor | Los monumentos no responden a esas preguntas, y habría corrido a través de ellos | `GuardView/Solids` |
| L-D22 | Con la cámara dentro de ella, casi desaparece (95 %) | Contra una pared se sentaba en la cámara y su melena teñía toda la pantalla | `Inside` en `Config/GuardLook` |
| L-D23 | Mientras se levanta, y 0,4 s más, ningún golpe del camino cuenta | La cámara mira atrás y en `Frost` la `Epic` duerme entre los hoyos: se pisaban sin verlos. El margen es para quien tiene mala conexión | `BlindSeconds` en `Config/Guards`, `blinds` en `Services/Guards` |
| L-D24 | Se levanta donde tenga 8 studs libres y nada entre ella y tú: detrás o, si no cabe, girando alrededor de ti hasta 90° | En `Canyon` y `Volcano`, un 7 % de las veces se levantaba tocando una roca. Simulado con 150 mapas por bioma: del 1,7–7,6 % al 0–0,2 % | `clearBehind` en `Rules/GuardRules` |
| L-D25 | Si andas hacia ella y detrás hay algo sólido, lo rodea; sin sitio, se queda y la atraviesas tú | Antes la empujabas a través de la roca | `roundTo` en `Rules/GuardPoseRules` |
| L-D27 | «Vuelta fácil» se mide con el sueño que tiene ahora cada bestia a bordo, no con la barra llena | Mordía a quien cogía una bestia a medio despertar o llevaba otra así en la carreta, y la perdía por ella | `hasRoom` en `Services/Guards` y `Rules/GuardRules` |
| L-D28 | Su carrerilla nunca la deja a menos de 15 studs (`NearStuds`) | Con 40.000 de `Speed` o más, un solo paso cubría 9 studs y a veces mordía a quien no paraba de correr | `run` en `Rules/GuardRules` |
| L-D26 | Si sale de bloques y llega su malla, se cambia en ese momento | Se quedaba de bloques toda la persecución | `redraw` en `GuardView` |
| L-D16 | Al final se la dibuja más cerca y a un lado de donde la tiene el servidor | Justo detrás la tapa la cámara. El bocado sigue siendo el del servidor | `Aside` en `Config/GuardLook` |

## Los números, a mano

`src/shared/Config/Guards.luau`: a quién despierta, distancia, paso, bocados y cansancio. `Config/Trip.Bumps.guard`: lo que quita. `Config/GuardLook.luau`:
tamaño, sombra, temblor y oscuridad.

## Lo que se ve en números

En línea recta, sin hoyos ni mejoras, desde la primera `Speed` con la que despierta. «A tiempo» es correr cuando la tienes encima y parar cuando se aleja:

| Bestia | `Speed` | Llega sola con | Andando | Corriendo a tiempo |
|---|---|---|---|---|
| `Meadow`, `Rare` | 200 | 39 | 2 bocados, 22 | ninguno, 7 s de carrera, 46 |
| `Meadow`, `Rare` | 800 | 60 | 1 bocado, 52 | ninguno, 3 s, 62 |
| `Swamp`, `Rare` | 5.850 | 38 | 2 bocados, 21 | ninguno, 4 s, 42 |
| `Canyon`, `Rare` | 26.950 | 38 | 2 bocados, 21 | ninguno, 4 s, 40 |
| `Frost`, `Rare` | 40.800 | 38 | 2 bocados, 21 | ninguno, 4 s, 40 |
| `Volcano`, `Rare` | 136.400 | 38 | 2 bocados, 21 | ninguno, 5 s, 40 |

Con mucha más `Speed` de la que pide la bestia, correr casi no suma y ella se acerca muy despacio: ahí se puede escapar y cobrar andando.

## Qué se jugó en la segunda vuelta

En Studio, en local, el 2026-12-25, con una copia en la que siempre viene, 700 de `Speed` y una Snorehorn (`Rare`) de `Meadow`. Con teclado y la cámara normal del
juego; un guion solo la giraba hacia casa, como haría el ratón.

- **El clip:** despierta, asoma tres veces, no lo toca y cobra 96 monedas. `D:\desa-studio-trabajo\autonomo\galeria\l-guardian-2.gif`, `.mp4` y `.png`.
- Corriendo un poco menos, lo mordió: a mitad de camino en una toma, y a nueve y a veinte studs de la puerta en otras dos. Desde que asoma hasta que muerde, si no corres, pasan unos dos segundos.
- En un Galaxy A06 simulado se leen el aviso y ella, y no se pisan con los botones. Con todo a la vista, 13,7 ms de mediana por fotograma y 24 el peor, en este PC.
- Sin errores nuestros en la consola. Si te paras contra una roca, muerde dos veces y se va.
- En la primera vuelta, lo que más sueño quitaba eran los hoyos: 57 → 20 en dos segundos. De ahí L-D14.

## Qué se jugó en la tercera vuelta

En Studio, en local, el 2026-12-25, con copias en las que siempre viene. Clip y fotogramas: `D:\desa-studio-trabajo\autonomo\galeria\l-guardian-3.*`.

- **`Swamp`** (`Rare` y `Epic`, 21 studs de largo antes del tope): cabe en la mirada atrás, corre a tu lado y se pega detrás al pasar junto a un monumento.
- **`Canyon`** (`Epic`, la más ancha): al quedarse el jugador contra una pared, tapaba la pantalla. Arreglado y vuelto a jugar.
- **`Volcano`** (`Rare`, la del cuerno, y `Epic`, la más larga), con el código final: la mirada atrás las muestra enteras y ninguna tapa al jugador. Las tomas de `Swamp`, `Canyon`, carreta y teléfono son del mismo día, antes de los últimos ajustes de muros, cruce y reaparición, que solo tienen pruebas automáticas.
- **Con carreta** (6 renacimientos): corre junto a la carreta, no encima. En la mirada atrás la carreta cruza la imagen un instante.
- **Con el dedo**, en un Galaxy A06 simulado: capturar, andar y girar la vista. Los botones se leen encima de ella. 11,8 ms de mediana por fotograma y 42 el peor, en este PC.
- **La primera vez**, también con el dedo: mordió y el sueño no bajó.
- **La mamá de otra persona** pasó junto al jugador: ni aviso, ni mirada, ni oscuridad, ni golpe.

**Pruebas sobre el código final**, en la nube y por partes: 5.016 pasan, 37 saltadas y ninguna falla. Tipos y arquitectura, limpios.

A veces no despierta aunque la vuelta diga `Easy`: exige que siga siéndolo con un bocado encima (L-D08).

## Retoques para la quinta subida

Jugado en Studio, en `Canyon`: con una roca o una columna justo detrás, se levanta a un lado y libre. Sentada, con una roca a la espalda, retrocede, se para a 4,5 studs de ella y la rodea.

Memoria nueva por fotograma, medida en la nube: corriendo, unos 1.500 bytes en vez de 2.500; quieta, 1.500 en vez de 1.900. Colocarla a tu lado pasa de 561 a 1. Lo que queda no son tablas de este código, salvo la lista de lo sólido, que se rehace cuatro veces por segundo.

Solo con pruebas, sin verlo en pantalla: el cambio de bloques a malla (L-D26) y los golpes que no cuentan (L-D23).

## Lo que dice la simulación de X1

40 partidas de 40 minutos de alguien que nunca corre, la mitad con mamás. Detalle en `x-juntas.md`, rama `x1-rojo`. Los números se quedan, `MostBites` en 2.

- Un jugador nuevo se cruzó con 34 y no perdió ninguna bestia. Uno con 4 renacimientos se cruzó con otras 34 y perdió 5; sin ella, 4.
- Escapar siempre limpio no mueve la mediana de ningún renacimiento: como mucho, un 1,4 % antes el segundo en una partida.

## No comprobado

- **Dos personas de verdad a la vez.** En el servidor lo prueban dos sesiones y en pantalla se vio la mamá de otro, puesta a mano. No se abrieron dos clientes por la memoria del PC.
- **Sprint con el dedo durante la persecución:** pide un segundo dedo y el simulador da uno.
- Los sonidos: el agente no oye. Los pasos usan el golpe de un tropiezo, con volumen según la distancia.
- Que los pies siguen durante la mirada se vio jugando; ninguna prueba automática lo vigila, porque depende del orden del motor.
- Con mando, y las `Legendary` en pantalla.
- El ritmo con quien pisa baches o no usa Calm, en `Frost` y en `Volcano`: la simulación de X1 no lo cubre, ni mira con cuánto sueño se llega.

## Qué cambiaría ahora

1. **Un sonido propio para sus pasos.** Sigue siendo prestado y es lo que más miedo puede dar.
2. **Que el jugador vea que la dejó atrás.** Cuando corre, ella desaparece del borde y ya está; un bufido o un derrape lo contaría.
