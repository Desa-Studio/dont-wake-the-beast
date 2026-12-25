# Página del juego

Todo lo que se pega en Roblox para la página pública (R001-T096). Nada de esto se ha subido. Las normas se leyeron el 2026-12-24 en la
documentación de Roblox; la letra entre corchetes lleva a la página y **«sin confirmar»** quiere decir que ninguna página oficial lo dice.

| Qué | Dónde está | Dónde se pone |
|---|---|---|
| Icono, tres propuestas | `assets/page/icon-a.png`, `icon-b.png`, `icon-c.png` | Panel → el juego → **Configurations → Places** → el lugar → **Icon → Change** \[[A]\] |
| Cinco miniaturas | `assets/page/thumb-1.jpg` a `thumb-5.jpg` | Panel → el juego → miniaturas \[[B]\] |
| Nombre y descripción | [aquí](#nombre) | Panel → el juego → nombre, género y descripción \[[C]\] |
| Nombre y descripción en español y portugués | [aquí](#descripción) | **Localization → Translate** → el idioma → **Information** \[[D]\] |
| Cuestionario | [aquí](#cuestionario-de-contenido) | **Publish settings → Content ratings → Get a rating** \[[E]\] |
| Textos de dentro del juego | `assets/page/locale/game.csv` | [aquí](#idiomas-dentro-del-juego) |

## Nombre

**`Don't Wake the Beast!`** Ningún juego de Roblox lo llevaba entre los 40 primeros resultados de su buscador, el 2026-12-24, con
`don't wake the beast` y con `wake the beast`.

**Decide antes de publicar.** Hay dos cosas en contra:

1. **Un juego de PC anunciado se llama igual:** *Don't Wake the Beast*, del estudio Artificial Disasters. Va de robar tesoros en mazmorras vigiladas por
   bestias. **No está a la venta:** su [ficha de Steam](https://store.steampowered.com/app/3258580), leída el 2026-12-24, dice «To be announced» y no
   lleva ningún aviso de marca. No he mirado los registros de marcas ni soy quien puede decir si nos obliga a algo. El riesgo es que reclamen el nombre
   con nuestro juego ya lleno de gente.
2. **En Roblox hay al menos quince «Don't Wake…»** (`…the Brainrots!`, `…the Fish!`, `…The Dinos!`, `…the Kitty`). Se entiende a la primera, y también
   cuesta distinguirlo.

Estos otros tampoco salieron con el mismo nombre entre los 40 primeros resultados:

| Opción | Letras | A favor | En contra |
|---|---|---|---|
| `Don't Wake the Beast!` | 21 | Está en todo el juego y dice cuál es el peligro | Los dos puntos de arriba |
| `Haul a Beast!` | 13 | El más corto; dice lo que se hace y no se parece a los «Don't Wake» | No dice que está dormida: lo tiene que contar el icono |
| `Carry a Sleeping Beast` | 22 | Dice lo que se hace y el peligro, sin explicar nada | Menos gracioso |
| `Shhh! Carry the Beast` | 21 | Lo mismo, con humor | `Shhh` se escribe de muchas formas: cuesta buscarlo |
| `Sleepy Beasts` | 13 | Corto y fácil de recordar | No dice lo que se hace, y suena a juego para más pequeños |

**Propuesta:** `Carry a Sleeping Beast` si se cambia. Hay que hacerlo antes de publicar: Roblox avisa de que renombrar a menudo hace que no te
encuentren \[[C]\]. Dónde corta el móvil un nombre largo está **sin confirmar**. Cambiarlo toca `Config/Game`, los textos de esta página y la
experiencia de Roblox; **ni el icono ni las miniaturas llevan el nombre dibujado**, así que no se rehacen.

## Descripción

Roblox pide que la primera frase resuma el juego y que no se repitan palabras clave \[[C]\]. El largo máximo está **sin confirmar**; las tres quedan
por debajo de 1.000 caracteres. Cada línea nombra algo que hoy está en el código.

### Inglés (la principal)

```text
Sneak up on a giant sleeping beast, pick it up and carry it home before it wakes!

🤫 SNEAK: Walk up slowly. If you run, it hears you!
🏃 CARRY: Keep the Sleep bar up! Step in a hole and it drops. At zero, the beast wakes up and gets away.
💰 COLLECT: The beasts in your pen make coins, even for a while after you leave. Spend them on upgrades and new biomes.
⚡ TRAIN: Get faster on your treadmill to haul heavier beasts.
🔁 REBIRTH: Start over and train faster. The second time you get a cart to bring home several beasts at once!

🌋 5 biomes: Meadow, Swamp, Canyon, Frost and Volcano
🐾 25 beasts to find, and each can be Golden, Crystal or Shadow
🌙 Every 5 minutes night falls and beasts sleep deeper. Go grab a big one!
🗿 Sometimes a giant stirs. Calm it together before it sneezes!
👑 When a Legendary shows up, the whole server knows. Who gets there first?
🤝 Nobody can steal from your pen, and friends can help keep your beast asleep.
```

### Español de Latinoamérica

Nombre: `¡No despiertes a la bestia!`

```text
¡Acércate a una bestia gigante dormida, cárgala y llévala a casa antes de que despierte!

🤫 ACÉRCATE: Ve despacio. ¡Si corres, te oye!
🏃 CÁRGALA: ¡Cuida la barra de Sueño! Si pisas un hoyo, baja. En cero, la bestia se escapa.
💰 GANA: Las bestias de tu corral dan monedas, y siguen un rato cuando te vas. Úsalas en mejoras y biomas.
⚡ ENTRENA: Gana velocidad en tu caminadora para cargar bestias más pesadas.
🔁 RENACE (REBIRTH): Empieza de nuevo y entrena más rápido. ¡La segunda vez ganas un carrito para traer varias!

🌋 5 biomas: Pradera, Pantano, Cañón, Hielo y Volcán
🐾 25 bestias por encontrar, y cada una puede ser Dorada, de Cristal o de Sombra
🌙 Cada 5 minutos cae la noche y las bestias duermen profundo. ¡Ve por una grande!
🗿 A veces un gigante se mueve. ¡Cálmenlo juntos antes de que estornude!
👑 Cuando aparece una Legendaria, todo el servidor se entera. ¿Quién llega primero?
🤝 Nadie roba en tu corral, y tus amigos te ayudan a que la tuya siga dormida.
```

### Portugués de Brasil

Nombre: `Não acorde a fera!`

```text
Chegue de fininho numa fera gigante dormindo, carregue e leve pra casa antes que ela acorde!

🤫 DE FININHO: Vá devagar. Se correr, ela te ouve!
🏃 CARREGUE: Cuide da barra de Sono! Pisou num buraco, o Sono cai. Se zerar, a fera acorda e foge.
💰 GANHE: As feras do seu curral dão moedas, mesmo um tempo depois que você sai. Use em melhorias e biomas.
⚡ TREINE: Ganhe velocidade na sua esteira para carregar feras mais pesadas.
🔁 RENASÇA (REBIRTH): Comece de novo e treine mais rápido. Na segunda vez você ganha um carrinho para trazer várias!

🌋 5 biomas: Campina, Pântano, Cânion, Gelo e Vulcão
🐾 25 feras para achar, e cada uma pode ser Dourada, de Cristal ou de Sombra
🌙 A cada 5 minutos cai a noite e as feras dormem pesado. Vá pegar uma grande!
🗿 Às vezes um gigante se mexe. Acalmem juntos antes que ele espirre!
👑 Quando aparece uma Lendária, o servidor inteiro fica sabendo. Quem chega primeiro?
🤝 Ninguém rouba do seu curral, e seus amigos ajudam sua fera a continuar dormindo.
```

**Leídas por quien no conoce el juego** (un subagente, 2026-12-24): con el nombre y la primera frase dijo «acercarte a un monstruo dormido, agarrarlo y
correr a casa sin despertarlo». De sus dudas salió decir qué pasa si despierta y para qué son las monedas. En los textos del juego, `cart` pasó de
«carreta» y «carroça», que sonaban a carro de bueyes, a «carrito» y «carrinho».

Roblox traduce solo los nombres y descripciones que no tengan una traducción escrita a mano \[[F]\]; poner estas evita que invente el nombre.

## Cuestionario de contenido

Se responde pensando en **lo más fuerte que un jugador puede encontrar**, no en lo habitual \[[E]\]. Roblox calcula entre 15 minutos y una hora; con esta tabla
delante, unos diez minutos. Lo que buscamos es `Minimal` o `Mild`: los dos llegan a jugadores de 5 a 15 años. Roblox no publica qué respuesta da qué
resultado, así que el resultado está **sin confirmar** hasta ver su **Preview**.

### Primera parte

| Pregunta | Respuesta | Por qué |
|---|---|---|
| ¿Tiene contenido restringido por edad? | Sigue el cuestionario **entero** | Con solo esta pregunta queda en `Content May Vary`, para mayores de 16 \[[C]\] |
| Tipo de aplicación | **Game** | Roblox no admite las otras |

### Contenido

| Pregunta | Respuesta | Por qué |
|---|---|---|
| Violencia, sangre o gore | **Sí, violencia**; sangre y gore, **no** | Bestias salvajes embisten a quien lleva carga, y una bestia que despierta en el carrito lo sacude hasta romperlo. El jugador no ataca y nadie muere |
| ¿Contra quién? | **Humans** (el personaje del jugador) | La embestida la recibe él, y solo él |
| ¿Mundo? | **Fantastical** | Bestias inventadas en un mundo de bloques |
| ¿Estilo? | **Animated** | Nada realista |
| ¿Cómo reacciona? | **Unrealistic** | No hay heridas, dolor ni caídas: solo se despierta la bestia que llevas |
| ¿Con qué frecuencia y de cerca? | **Rarely and close up** | Solo en `Canyon`, `Frost` y `Volcano`, y solo al volver cargado |
| Miedo | **No** | Al despertar, la bestia hace una rabieta y se va; no persigue ni asusta de golpe. La noche es un cielo estrellado, y los gigantes que se mueven acaban dormidos o estornudando. **Cámbialo a «scary, not often»** si un niño se asusta en la prueba del bloque 4 de [lanzamiento.md](lanzamiento.md) |
| Sexo, insinuaciones, citas | **No** | No hay nada parecido |
| Apuestas, jugables o no | **No** | Ni ruletas, ni tragamonedas, ni casino |
| Lenguaje | **No** | Los textos del juego están en `english.json`, leídos uno a uno: ninguna palabrota |
| Alcohol, tabaco, drogas | **No** | `Energy Drink` es una bebida energética que da velocidad: ni alcohol ni medicina |
| Humor grosero | **No** (es la única dudosa) | Las bestias roncan y hacen una burbuja transparente por el hocico. Un gigante también estornuda, y solo salen aire y hojas. La lista de Roblox incluye los mocos: ni la burbuja ni el estornudo se dibujan o se nombran como tales. Si prefieres no arriesgar, marca **mild** |
| Compras digitales | **Sí** | Tres pases y catorce productos |
| ¿Objetos de pago al azar? | **No** | Lo que se paga dice exactamente qué da. `Golden`, `Crystal` y `Shadow` salen al azar en el mapa, y ninguna compra cambia su probabilidad. Los códigos y las invitaciones regalan algo fijo y no se pagan |
| Premios canjeables por dinero, NFT | **No** | No existen |

### Relación entre jugadores

| Pregunta | Respuesta | Por qué |
|---|---|---|
| ¿Se comunican los jugadores? | **Sí** | El chat y los gestos normales de Roblox |
| ¿Pueden bloquear? ¿Denunciar? ¿Se modera el chat? | **Sí** a las tres | Lo trae Roblox |
| ¿Se puede limitar a amigos invitados? | **No** | No vendemos servidores privados. Si los activas, cambia a **Sí** |
| ¿Se comparte la ubicación exacta? | **No** | Roblox ni la da |
| Símbolos nazis, Corea, terrorismo, crímenes | **No** a todas | No hay nada parecido |

### Preguntas propias de Roblox

| Pregunta | Respuesta | Por qué |
|---|---|---|
| *Social hangout* | **No** | Se viene a capturar bestias, no a conversar |
| *Free-form user creation* | **No** | Nadie dibuja ni escribe a mano |
| *Sensitive issues* | **No** | — |
| *Cross-experience content* | **No** | — |
| *AI interaction* | **No** | Ninguna IA habla con el jugador |
| *Media sharing* | **No** | — |
| *Continuous media feed / autoplay* | **No** | La música del juego no es un canal de contenidos |

**Vuelve a mirarlo** si entra algo que asuste o persiga (la propuesta H09 de guardianes), servidores privados o algo de pago al azar.

## Idiomas dentro del juego

`assets/page/locale/game.csv` tiene todos los textos que lee el jugador, en inglés, español (`es`) y portugués (`pt`). **El juego no cambia:**
Roblox busca cada texto en la tabla cuando lo dibuja.

Comprobado el 2026-12-24 en el motor de Roblox, en la nube, con la tabla entera:

- Un jugador con el idioma en `es-mx` recibe el español y uno en `pt-br`, el portugués.
- También traduce lo que arma el código: con `Unlock {1} first` en la tabla, `Unlock Swamp first` sale `Antes, abre Pantano`, con el bioma traducido.
- Un texto que no está en la tabla sale en inglés, sin error.
- **Falta verlo en pantalla**, con el juego abierto en otro idioma: la prueba no dibuja.

### Cómo se carga

1. Panel → el juego → **Localization → Settings**: idioma de origen **English**; enciende **Use Translated Content** \[[F]\].
2. En **Languages**, añade **Spanish** y **Portuguese**. En los dos, enciende la traducción automática solo para lo que quede vacío: no pisa lo
   escrito a mano \[[F]\].
3. **Localization → Table Management → Download CSV**. Mira cómo se llaman sus columnas de idioma: la cabecera exacta está **sin confirmar**. Si
   no son `es` y `pt`, pídelo en el chat: se cambian en `build.py` (`HEADERS`) y la tabla se rehace.
4. **Upload CSV** → `game.csv` → **Confirm** \[[G]\]. Caben 1.000 filas por subida; la nuestra tiene menos de 400.
5. **Míralo:** en Studio, **Player Emulator** (en qué menú está hoy, sin confirmar), idioma `es-mx`, y juega un viaje. Un botón con la letra muy pequeña es una traducción que
   hay que acortar.

### Cuando cambie un texto

```powershell
py -X utf8 assets/page/locale/build.py
```

Saca los textos del código y rehace `game.csv`. Se niega si a un texto le falta traducción, si se pierde un número o un nombre por el
camino, o si un botón de la pantalla principal pasa de 23 letras; avisa de lo que queda más de 1,6 veces más ancho que en inglés. Las traducciones se escriben en
`assets/page/locale/translations.py`. `bash assets/page/locale/probe.sh` repite la comprobación en el motor.

**Los nombres de las bestias no se traducen,** ni cuando llevan delante su mutación o su tamaño (`Golden Snorehorn`): los niños los dicen igual en todos los países, y son chistes en inglés que se perderían.

## Cómo se rehacen las imágenes

Son escenas montadas en Blender con las mallas del juego: las bestias aprobadas, las piezas del mapa y las carretas. El protagonista tiene el cuerpo R15 de Roblox, con pijama de estrellas, gorro de dormir y zapatillas de conejo hechos por nosotros (`assets/page/make/hero.py`).

```powershell
py -X utf8 assets/page/make/icons.py abc 96
```

```powershell
py -X utf8 assets/page/make/thumbs.py abcde 96
```

Sin el número final salen bocetos, más pequeños y en segundos. Lo que se pinta queda en `D:\desa-studio-trabajo\tanda1\l1\`.

## Estilo de los rótulos

Lo comparten las miniaturas y el tráiler. En código, `words()` en `assets/page/make/kit.py`.

| Qué | Valor |
|---|---|
| Letra | **Montserrat Black**, la de los botones del juego (licencia OFL; viene con Roblox Studio) |
| Relleno normal | Degradado de arriba abajo, `#FFF3B0` → `#FFB31A` |
| Relleno de peligro | `#FFE0D0` → `#FF4A3A`, solo cuando algo sale mal |
| Borde | `#2A1433`, de un 13 % del alto de la letra, y la misma sombra hacia abajo, de un 9 % |
| Brillo | Una línea blanca fina en el canto de arriba de cada letra |
| Tamaño | Del 14 % al 17 % del alto de la imagen, inclinado entre 2 y 5 grados |
| Sitio | Arriba. El quinto de abajo queda libre: Roblox lo tapa |

**Tono:** una a tres palabras en mayúsculas, en inglés, dichas por alguien que está dentro (`SHHH...`, `IT WOKE UP!`). Nada de «el mejor», precios,
órdenes de compra ni el nombre del juego.

## Normas que cumplen las imágenes

- **Icono:** cuadrado, de 512 × 512 como mínimo; Roblox lo enseña también a unos 150 píxeles \[[A]\]. Peso y formatos, sin confirmar: va en PNG.
- **Miniaturas:** 16:9 y 1920 × 1080, en JPG o PNG, hasta diez por juego; menos de 3 MB para que Roblox pueda elegir la mejor para cada jugador \[[B]\].
- **Nada importante abajo:** el número de jugadores tapa esa franja \[[B]\].
- **Enseñan el juego de verdad:** nada de sangre, armas ni lo que no hay \[[A]\]\[[B]\]. Con dos o más miniaturas activas, Roblox prueba cuál funciona.

[A]: https://create.roblox.com/docs/production/publishing/experience-icons
[B]: https://create.roblox.com/docs/production/publishing/thumbnails
[C]: https://create.roblox.com/docs/production/publishing/publish-games-and-places
[D]: https://create.roblox.com/docs/production/localization/add-translations
[E]: https://create.roblox.com/docs/production/promotion/content-ratings
[F]: https://create.roblox.com/docs/production/localization/automatic-translations
[G]: https://create.roblox.com/docs/production/localization/manual-translations
