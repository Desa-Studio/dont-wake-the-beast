# 009 · C Avisos que se entienden

Tres momentos en los que el juego cambiaba algo y el jugador no sabía qué. Salen de lo que [T10](../008-tanda-2/t10-sonido.md) dejó propuesto. Antes y ahora: `D:\desa-studio-trabajo\autonomo\galeria\c-avisos.png`.

## Qué se ve

| Momento | Antes | Ahora |
|---|---|---|
| Corres cerca de una dormida y te oye | Su marca seguía en verde con `Easy`, y al cogerla el juego decía que no | La marca pasa a morado con un altavoz y dice `It heard you!` los 10 s que lo sabe |
| Una bestia despierta golpea la jaula y queda menos de un tercio, o menos de 4 segundos | Barra roja que tiembla | La orden grande cambia a `Cage breaking! Use Calm!`; sin Calmas, `Cage breaking! Run home!` |
| Tropiezas con algo | Una sacudida de la barra | Además, un segundo con lo que quitó: `-8`, `-20` |

## Decisiones

- **C-D01 · `It heard you!` y no `Shh!`.** Son las palabras que ya usa el rechazo al cogerla (`It heard you! Walk, don't run.`), así que las dos se explican una a otra.
  El morado queda fuera de la escala verde, amarillo y rojo, que habla del peso. Solo la ve quien corrió: a los demás esa bestia sí les deja.
- **C-D02 · La jaula habla en el sitio de la orden que ya había,** y no en uno nuevo: cuando la jaula pierde vida hay una bestia despierta y la orden ya está en pantalla. No suma un aviso.
- **C-D03 · Solo si la están golpeando.** Una jaula casi rota con todas dormidas no pide nada que el jugador pueda hacer.
- **C-D08 · Por lo que llegue antes: un tercio de la jaula o 4 segundos de vida.** Q1 vio dos bestias de `Volcano` llevarse el último tercio en 1,1 s, y una Calma tarda 2.
  Solo por segundos, una bestia floja avisaría más tarde que antes. La barra roja que tiembla sigue la misma regla (`Danger.isCageLow`), así que la barra y la orden salen a la vez.
- **C-D04 · El número va dentro de la barra, en lugar de su texto,** y no flotando encima: debajo está la jaula y encima el borde, y en un teléfono con seis bestias no cabe otra cosa.
  Si el tropiezo la despierta gana `Awake!`, que es lo que importa.
- **C-D05 · Sale de comparar la barra con la de antes,** y no del aviso del tropiezo: así dice lo que quitó de verdad, con `Soft Grip` y corriendo, y vale para lo que venga. Bajar con el tiempo no cuenta.
  Hace falta también el aviso del tropiezo, antes o después (medio segundo como mucho): una Calma sin terminar quita de una vez los segundos que retuvo, y eso no es un golpe. Lo vio el revisor.
  La sacudida sale ahora de ese mismo número.
- **C-D06 · En la barra que resume a varias** (teléfono, tres o más bestias) sale el golpe más fuerte de las que resume.
- **C-D07 · Con «menos movimiento»** no tiembla ni se sacude nada; el texto, el color y el número siguen.

## Comprobado

- Pruebas vistas en rojo antes: 7. Después, en la nube, las de estos archivos y sus vecinos, y las de `Layouts` en todas las pantallas y los tres idiomas, con dos situaciones nuevas (`Hud.CageBreaking` y `Hud.CageBreakingAlone`).
- Jugado en Studio en PC y en un teléfono simulado (iPhone 7, 667 × 375): los tres avisos, y la jaula hasta que se rompe.
- Con la rama ya unida a `tanda-1`, otra vez en PC: el número sale con el golpe (`-8`, `-20`), y una Calma cancelada baja la barra de 77 a 74 sin número ni sacudida.
- El aviso por segundos, en PC con dos `meadow_rare` despiertas (24 por segundo): la orden y la barra roja salen a la vez con 93 de 150, y la jaula se rompe 3,9 s después. Antes habrían sido 1,9 s.

- Un revisor con contexto limpio: sin fallos que impidan entregar. Se corrigió lo de la Calma y una prueba que no podía fallar.

## Lo que se queda así

- La marca de quien te oyó es más ancha (222 en vez de 170). Si al crecer toca un botón o una barra de la pantalla, se esconde, como cualquier marca, hasta que te mueves.
- Si en ese segundo se va una bestia o se reordenan las barras del teléfono, el mismo número puede volver a saltar.

## Sin comprobar

- Un teléfono de verdad y «menos movimiento» en el motor: eso solo lo miran las pruebas.
- `Cage breaking! Run home!` jugando: solo en las pruebas.
- El texto de la barra sale un cuadro (14 ms) más grande al volver del número. Medido, no se nota.
