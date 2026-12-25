# 012 · AX Al volver, lo primero es tu premio

Rama `ax-al-volver`, línea de J3. Sale del [segundo día](an-segundo-dia.md) de J4, problemas 3 y 4.

Lámina: `D:\desa-studio-trabajo\autonomo\galeria\ax-al-volver.png`.

## Qué cambia

| Momento | Antes | Ahora |
|---|---|---|
| Entras y el corral hizo monedas sin ti | `Reach 800 Speed`, flechas a la cinta | `Collect 393.1K!` en dorado, flechas hasta el plato, a tu espalda |
| Se despertó tu bestia | `Snorehorn is BIG!` | `Snorehorn is BIG! 8/s → 12/s` (y `grew!`, igual) |
| El cartel de la cama | Tapado por la línea al verlo de lejos | Cuelga bajo mientras tiene noticias |
| Puedes renacer y casi tienes el siguiente bioma | `Ready to rebirth!` | `Unlock Canyon`, con lo que llevas |
| Confirmas el renacimiento | Avisa de que pierdes las monedas | Además, `71K more opens Canyon!` o `You can open Canyon first!` |

## Decisiones

- **AX-D01. El premio va antes que todo en la línea**, también antes que una meta por cobrar: es a lo que se ha vuelto. Se acaba al pisar el plato
  o al renacer, y lo que el corral haga después ya no cuenta como premio.
- **AX-D02. La cifra es la del plato**, la que se va a cobrar, y sube con el corral. Sale del estado: vale la regla que ponga AW, sin tocar nada aquí.
- **AX-D03. Las flechas salen solas durante 60 s**; quien haga otra cosa se las quita de encima y la línea sigue ahí, y al pulsarla vuelven. Un
  gigante que se despierta va antes, porque no espera. Sam va después.
- **AX-D04. El bioma se pide antes que renacer desde el 80 % de su precio** (`Goals.BiomeFirst`). Los biomas no se pierden al renacer y las monedas sí,
  así que ese orden nunca perjudica. Solo cambia la línea: el medidor sigue en `Ready!` y se puede renacer igual.
- **AX-D05. Quien se fue menos de 15 minutos no tiene premio**, el mismo límite que ya usa el saludo (`WelcomeSeconds`). Si sale sin cobrar y vuelve
  enseguida, las monedas siguen en el plato pero la línea no las anuncia.

## Comprobado

- Jugado en Studio, en PC y en un teléfono simulado (Galaxy A06), con 16 horas fuera y 482.400 monedas hechas: entrar, seguir las flechas, cobrar,
  ver el bioma en la línea y llegar a la confirmación. Con 680.400 monedas dijo `69.6K more opens Canyon!`.
- Pruebas en la nube, con `CleanScreen` (momento nuevo, `Back at the pen`) y `Layouts` (tres pantallas nuevas). El aviso más largo es
  `Obsidian Dreamer is BIG! 7,200/s → 10.8K/s`, y cabe también en español y portugués.
- Un revisor sin contexto encontró un fallo que en Studio no salió: al cobrar, las monedas y el corral llegan en un orden que no está garantizado, y
  la línea podía quedarse en `Collect`. Arreglado con `UncollectedChanged`, con prueba en rojo antes, y vuelto a jugar en PC.

## Sin comprobar

- Que las flechas vayan antes a un gigante que al plato solo está probado en la nube.
- Desde la verja, la cinta tapa medio cartel de la cama; se lee entero al acercarse al plato.
- Ni teléfono de verdad ni ausencia real entre dos sesiones guardadas.
