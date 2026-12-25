# AP · Una tienda que no aprieta

Línea de I1, rama `ap-tienda`. Cuatro fichas del estudio de la tienda de otros juegos (H32, H34, H35 y H36 de
`docs/referencias-juegos-2026-12-25/hallazgos-tienda-y-pantalla.md`, en la carpeta de fuera del repo). La H33, el precio por país, es del usuario y no se toca.

## Qué cambia

1. **El primer `Second Chance` es gratis (H32).** Cada jugador nuevo empieza con uno guardado. La primera bestia `Rare` o mejor, o mutada, que se le
   despierta pasado el tutorial se salva sola: `Saved! First one's free.`. La siguiente abre la oferta de siempre.
2. **La oferta no mete prisa (H32).** Dura 10 s en vez de 5; se va el número que contaba y el latido del botón. Queda una barra que se vacía.
3. **`2x Coins` lo dice con tus monedas (H34).** `Your pen: 1,200/s → 2,400/s`, con lo que da el corral ahora mismo. Cambia al entregar una bestia.
4. **El botón `Shop` late una vez (H35).** Solo en la visita en que acaba el tutorial y hasta abrir la tienda. En las demás, quieto.
5. **La meta del carro cuenta tus monedas (H36).** `Upgrade your cart` enseña cuánto llevas de la mejora más barata de las dos del carro (`Suspension`,
   1.500). Llena quiere decir «ve». Plegada en el teléfono, un porcentaje.

## Decisiones

- **AP-D01 · El regalo se da al crear el perfil, y no en la plantilla.** Un perfil guardado toma de la plantilla lo que le falta: desde ahí, el aviso de
  «el primero es gratis» le habría llegado a quien ya jugaba. *Deshacerla:* `FreeSecondChances = 0` en `Config/Trip`; quien lo tenga lo conserva.
- **AP-D02 · Sin versión nueva de perfil.** `freeChance` existe solo mientras el regalo está sin gastar, como `metMom`: sin él, no hay regalo. Por eso el
  perfil sigue en la 12.
- **AP-D03 · El gratis se gasta antes que los demás guardados** (de un código, de una invitación), y vale aunque la tienda no exista. En el tutorial no se
  gasta: allí nada se pierde.
- **AP-D04 · `2x Coins` vuelve a la frase de siempre** (`Your pen makes double coins`) con el corral vacío, con el pase comprado o esperando a Roblox, y
  mientras no se sepa si ya lo tiene. Las dos cifras se redondean hacia abajo: nunca prometen de más.
- **AP-D05 · Haber visto acabar el tutorial no se guarda.** Quien se va justo al acabarlo no verá latir el botón la próxima vez, y no pasa nada.
- **AP-D06 · La `X` también se lo dice al servidor** (acción `SecondChanceDecline`), y la bestia queda suelta en el acto. Antes solo quitaba el dibujo: la
  bestia seguía quieta en los brazos, sin poder entregarla y sin explicación, hasta acabarse el tiempo. Con 5 s ya pasaba; con 10 era peor. Si Roblox
  está cobrando, la `X` solo esconde la oferta: la compra manda.

Cambia D89, los 5 s de «Escape» y E18 de la spec 001: queda en su D144.
