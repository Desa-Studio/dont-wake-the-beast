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
| Sueño | `Crystal` rara, `Second Chance`, `Golden` épica, `Shadow` común | Igual, más caro |

Las bestias son del bioma más lejano que el jugador tiene abierto.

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
| K-D04 | Una bestia comprada va al corral y cuenta en el índice, con su premio de primera vez | El índice ya apunta al entrar todo lo que hay en el corral, sin premio: si la compra no contara, al volver a entrar el niño perdería el de la primera que trajera. El premio son 60 s de esa bestia y ella cuesta 400 o más | `Services/Peddler` |
| K-D05 | `Second Chance` por monedas, una de cada cinco visitas (75 minutos) y cara | Ya se regala con códigos y con amigos. Es la única oferta que también se vende con Robux | Quitarla de `Shelves` |
| K-D06 | No vende `Calm` ni reparaciones, que proponía H23 | `Calm` se rellena gratis en casa y reparar solo sirve a quien tiene el carro roto: serían ofertas inútiles | — |
| K-D07 | Ni el carro ni el poste son sólidos, como los puestos de la parcela | El servidor simula a los personajes: algo sólido solo en el cliente los haría dar tirones. Y nadie se queda atascado | — |
| K-D08 | La compra se guarda en el perfil (versión 9) | Si no, bastaba con cambiar de servidor para comprar otra vez | — |
| K-D09 | No vende una estrella que caiga para todos | Qué bestia cambia y a qué sería azar por monedas | — |
