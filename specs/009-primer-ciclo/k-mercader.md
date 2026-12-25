# 009 · K El mercader de la noche

Rama `m1-mascota`. Nace del hallazgo H23 y del punto 11 de `candidatos.md`.

## Qué se quería

Que un niño diga «¡ha venido!», vaya a mirar qué trae y sepa que la próxima vez traerá otra cosa. Todo con monedas, sin nada que haga falta para avanzar y
sin botones nuevos en la pantalla.

## Quién es

**Snoozy Sam**, un mapache que vende dormido. Sale sonámbulo del bosque, en pijama y con gorro, con los brazos por delante y tirando de un carro con un farol. En un juego
donde todo duerme, el tendero también.

## Cómo va

1. **Llega.** Una de cada tres noches, al caer, sale de `Meadow` con el farol encendido, cruza la puerta y aparca en la plaza. Tarda unos 10 segundos. Una sola frase
   en la banderola: `Snoozy Sam is here! See what he sells!`.
2. **Vende.** Tres ofertas durante casi 5 minutos. Un letrero junto al carro cuenta lo que queda. Quien se para en el círculo abre la ventana; quien se aleja la cierra.
3. **Se va.** Quince segundos antes de la noche siguiente cierra y vuelve al bosque.
4. **Mientras no está,** queda su poste con `Back in 8:20`.

## Las ofertas

Tres estantes: algo barato, una bestia que apetece y un sueño. Cada estante da la vuelta a su propia lista (`Config/Peddler`), de 2, 3 y 5 cosas: dos visitas seguidas
nunca se parecen y la misma terna tarda 30 visitas en repetirse. No hay azar: lo decide el número de la noche.

| Estante | Qué puede traer | Precio |
|---|---|---|
| Barato | `Energy Drink` a mitad de precio; un minuto de caminadora de golpe | La mitad del suyo; segundos de lo que gana tu corral |
| Bestia | `Golden` común, poco común grande, `Golden` poco común | Segundos de lo que produce esa bestia |
| Sueño | Rara grande, `Second Chance`, `Golden` épica, `Golden` rara y grande, épica grande | Igual, más caro |

Las bestias son de una especie que el jugador ya trajo: la de esa rareza del bioma más lejano donde la tenga o, sin ninguna, la mejor de las suyas (spec 011, AE).

## Criterios

1. Llega una de cada tres noches, a la misma hora en todos los servidores, y se va a la hora que dice su letrero.
2. El servidor decide las ofertas, el precio, la distancia y si está abierto. Cada oferta se compra una vez por visita, también si el jugador sale y vuelve a entrar.
3. Se cobra y se da, o ninguna de las dos cosas: sin sitio en el corral no cobra.
4. Nada se paga con Robux ni sale al azar.
5. En el primer viaje de un jugador nuevo no se anuncia, y su círculo no abre hasta acabar el tutorial.
6. Cabe y se lee en 640 × 360.

## Decisiones

| Id | Regla | Motivo | Deshacerla |
|---|---|---|---|
| K-D01 | Llega de noche y se va al anunciarse la siguiente | De noche hay 20 segundos sin prisa y el farol se ve de lejos. H23 vio que se iba «con la noche siguiente» y se entendía | `Config/Peddler` |
| K-D02 | Lo que trae sale del número de la noche, sin azar | Las monedas también se compran con Robux: un artículo al azar sería azar de pago. Y todos ven a la vez lo mismo que comentar | `Shelves` |
| K-D03 | El precio se fija al empezar la visita, o al entrar en ella, y no se mueve | Si subiera con cada bestia que entregas, el niño vería cambiar lo que estaba ahorrando | `Services/Peddler` |
| K-D04 | Una bestia comprada va al corral y cuenta en el índice, con su premio de primera vez | El índice ya apunta al entrar todo lo que hay en el corral, sin premio: si la compra no contara, al volver a entrar el niño perdería el de la primera que trajera. El premio son 60 s de esa bestia y ella cuesta 400 o más. También vale para un objetivo como «una mutada» | `Services/Peddler` |
| K-D05 | `Second Chance` por monedas, una de cada cinco visitas (75 minutos) y cara | Ya se regala con códigos y con amigos. Es la única oferta que también se vende con Robux | Quitarla de `Shelves` |
| K-D06 | No vende `Calm` ni reparaciones, que proponía H23 | `Calm` se rellena gratis en casa y reparar solo sirve a quien tiene el carro roto: serían ofertas inútiles | — |
| K-D07 | Ni el carro ni el poste son sólidos, como los puestos de la parcela | El servidor simula a los personajes: algo sólido solo en el cliente los haría dar tirones. Y nadie se queda atascado | — |
| K-D08 | La compra se guarda en el perfil (versión 10; la 9 son los objetivos de I1) | Si no, bastaba con cambiar de servidor para comprar otra vez | — |
| K-D09 | No vende una estrella que caiga para todos | Qué bestia cambia y a qué sería azar por monedas | — |
| K-D10 | Nunca vende `Crystal` ni `Shadow`: como mucho `Golden`, y sus sueños son bestias más grandes y más raras | Una `Shadow` es 1 de cada 500; venderla por 9.600 monedas gasta la mejor sorpresa del juego, que tiene que ser un acontecimiento. Lo pidió el orquestador | `Shelves`, con su prueba |
| K-D11 | Con «menos movimiento» o detalle `Low`, Sam aparece en su sitio al abrir y desaparece al cerrar, sin andar, respirar ni balancearse. El icono de su poste también se queda quieto | El poste sigue diciendo `On his way!` y `Good night!`, así que lo que se lee y lo que se ve coinciden | `isStill` en `PeddlerView` |

## Evidencia

- **Rojo primero:** 37 de 100 pruebas fallaron sin los módulos. Después, cada arreglo de la ventana se vio fallar antes de corregirlo (fila descentrada 21,5 px;
  la cuenta atrás pisaba el nombre: 415,8 px frente a 410,3).
- **Revisión con contexto limpio:** tres fallos ciertos, corregidos con su prueba. El poste decía `Back in 0:00` mientras Sam se iba; Sam se quedaba con las piernas
  a media zancada; la bestia comprada entraba en el índice sin su premio al volver a entrar (K-D04). Se marca la compra antes de dar la cosa.
- **Jugado en Studio** (PC 1418 × 811 y teléfono simulado de 666 × 374), con copias locales: llega de noche con el farol, el aviso sale detrás del de la noche, el
  poste cuenta, el círculo se llena y abre la ventana. Se compró la bebida (1.000), `Dandy Dozer` grande (1.800) y `Snorehorn` dorada (22.000): 60.000 → 35.200, y
  los botones pasan a `Got it!`. En el teléfono, la `Golden` común (800). Con 9.000 monedas, lo que no alcanza sale en rojo con lo que falta. Al cerrar da la vuelta y se va
  con `Good night!`.
- **Jugado otra vez en PC con la portada, las burbujas y el mercado unidos** (`396eb3d8`):
  - Corral lleno: la bestia dice `Pen is full!` y pulsarla no cobra; el Speed (30.000, +300) y la `Second Chance` (200.000) sí se compran.
  - Perfil nuevo: la portada baja, Sam llega y vende, y no hay aviso, círculo ni ventana, tampoco parado en su sitio. Las flechas y su frase siguen.
  - `Low` elegido en los ajustes: durante la llegada solo el poste dice `On his way!`; al abrir está puesto, y sus piezas no se mueven en 1,3 s.
  - Se entrena con él en la plaza. La burbuja no llegué a verla en esa partida.
- **Visto solo en Studio y corregido:** las tarjetas descentradas, la cuenta atrás sobre el nombre y el dibujo del círculo girado 90°.
- **En la nube, con `tanda-1` unida en `a0e8b2ba`:** 678 de 678 (seguridad, avisos, noche, puestos, analítica, textos, índice, insignias y objetivos), 868 de 868
  (interfaz) y 115 de 115 (perfil y ventana). Tipos y arquitectura, limpios. La puerta completa no la corrió esta línea.
- **Tras K-D10 y K-D11:** cuatro pruebas en rojo antes (una era de control y tenía la cámara lejos); después, 202 de 202 en la nube y tipos limpios. Un segundo revisor
  recalculó las 35 cifras de la tabla y no encontró fallos graves; sus cuatro puntos menores están atendidos.
- Captura: `D:\desa-studio-trabajo\autonomo\galeria\k-mercader.png`.

## Qué falta

- Dos jugadores a la vez ante el puesto: lo juega Q1.
- El coste en un teléfono de verdad: su figura son unas 80 piezas sin sombra ni colisión.
- X1 no ha simulado los precios. Están en `docs/balance.md` y se cambian en `Config/Peddler`.
