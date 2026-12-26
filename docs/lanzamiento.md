# Lanzar en diez pasos

Lo que solo puedes hacer tú, en orden. Lo demás lo hace el agente con [`tools/launch`](lanzamiento-herramienta.md) o `tools/publish`, cuando dices que sí en el chat.
El detalle de cada paso está más abajo, por bloques. Los tiempos son de una persona y aproximados.

**Los tres primeros, cuanto antes: son los que tardan días.**

| # | Qué haces | Dónde | Cuánto | Por qué ahora |
|---|---|---|---|---|
| 1 | **Verifica la cuenta dueña del grupo:** documento y verificación en dos pasos | [Roblox → Settings](https://www.roblox.com/my/account) → **Account Info → Continue with ID**; los dos pasos, en **Security** | 10 min, más lo que tarde Roblox en mirarlo | Sin esto el juego no llega nunca a menores de 16 |
| 2 | **Contesta cuatro cosas en el chat:** ¿la cuenta lleva 2 meses seguidos con Roblox Plus o Premium?, ¿se queda el décimo renacimiento?, ¿qué teléfono Android barato usamos?, ¿has mirado la marca? ([bloque 1](#1-decidir)) | El chat; la marca, en [Estados Unidos](https://tmsearch.uspto.gov/), [Europa](https://www.tmdn.org/tmview/) y el [registro mundial](https://branddb.wipo.int/) | 20 min | Cambiar de nombre después es empezar de cero |
| 3 | **Crea el juego de verdad, vacío:** nómbralo `Carry a Sleeping Beast`, a nombre del grupo Desa Studio. Pasa por el chat sus dos números | Studio → archivo nuevo → **File → Publish**. Los números, en [el panel](https://create.roblox.com/dashboard/creations): **⋯ → Copy Universe ID** sobre el juego; el del lugar sale en la dirección al abrir **Configurations → Places** → el lugar | 5 min | Nace privado. Las insignias gratis van de cinco en cinco al día: hacen falta tres días |
| 4 | **Crea la clave de lanzamiento.** Pide el enlace en el chat: abre el formulario con los permisos ya marcados. Ponle 30 días de caducidad, pulsa **Save & Generate key**, cópiala y ejecuta [el comando que la guarda](#la-clave) | El enlace del chat | 5 min | Nunca se pega en el chat. Con ella se lee también tu perfil de pruebas, para saber que la versión nueva no pierde nada: **no entres en el juego de pruebas con `BR899C` hasta el paso 7** |
| 5 | **Di «sí, crea la tienda y la página».** Antes ves la lista entera con precios, textos y dibujos. Ese sí vale para el juego de pruebas y el de verdad, y para los tres días de insignias. **Cuesta 0 Robux** | El chat | 5 min | Pases, productos e insignias no se pueden borrar después |
| 6 | **Contesta el cuestionario de contenido, entero.** Las respuestas están en [pagina.md](pagina.md#cuestionario-de-contenido). De paso, pon el género | [El panel](https://create.roblox.com/dashboard/creations) → el juego → **Publish settings → Content ratings → Get a rating** | De 15 min a 1 h | Sin él, solo entran mayores de 16 |
| 7 | **Prueba con gente**, en este orden: primero tú solo, con tu cuenta `BR899C`, **cinco minutos** ([qué hacer](../specs/011-tercer-ciclo/ensayo-guardado.md#pasos)), y espera a que el chat diga que no se perdió nada. Después, un amigo, un niño con un teléfono y tres compras de verdad: 49, 39 y desde 149 Robux ([bloque 4](#4-probar-con-personas)) | El juego de pruebas | Una tarde | Es lo único que no puede probar nadie más |
| 8 | **Di «publica» y hazlo público, mejor sin salir aún en la portada** ([modo beta](#público-pero-fuera-de-la-portada)). Es gratis: de momento solo entran mayores de 16. Elige [día y hora](#qué-día-y-a-qué-hora) | El chat; después, el panel → el juego → **Publish settings → Manage Audience → Manage access → Public** | 10 min. Ten libres las dos horas siguientes | Antes, la herramienta comprueba que no falta nada. La beta deja arreglar lo que falle antes de que la portada nos mida |
| 9 | **Pulsa los dos interruptores que Roblox no deja tocar a la herramienta:** la tabla de líderes y, si quieres, los códigos de regalo ([cuáles](#los-dos-interruptores)) | El panel → el juego | 5 min | La tabla necesita que ya haya jugado alguien |
| 10 | **Quita la beta y abre el juego a los niños:** consigue 100 jugadores muy activos, de 16 años o más, y paga los 1.000 Robux si no hay suscripción. El agente te dice cuántos van. [Pagar anuncios](#la-campaña-de-pago) es opcional y lo decides tú | Tus redes y el grupo; el pago, en el panel → el juego → **Audience → Reach → Refundable publishing fee → Pay** | **Días o semanas** | Son casi todo nuestro público. El pago solo hace falta para llegar a menores de 16 |

Los pasos 4 a 6 caben en una mañana. **El día de publicar no es el día en que entran los niños:** para eso está el paso 10.

### La clave

Con la clave copiada, esto la guarda en tu usuario de Windows y la quita del portapapeles. No la enseña:

```powershell
[Environment]::SetEnvironmentVariable('ROBLOX_LAUNCH_API_KEY', (Get-Clipboard), 'User'); Set-Clipboard ' '
```

Si usas el historial del portapapeles, pulsa **Windows + V** y borra ahí también la clave. Créala con la cuenta dueña del grupo. Dos de sus permisos, el de insignias y el de traducciones, Roblox no deja limitarlos a un juego: valen para todos los de esa
cuenta. Por eso caduca, y por eso conviene borrarla en [API Keys](https://create.roblox.com/dashboard/credentials?activeTab=ApiKeysTab) cuando el juego esté en marcha.

### Los dos interruptores

1. **Leaderboard → Create**, almacén `BestSpeed`, y actívala. Necesita alguna marca guardada. Roblox tiene un sitio para esto en su API, pero no explica qué hay que escribir en él.
2. **Configs → Create config**, clave `gift_codes`, tipo JSON ([codigos.md](codigos.md)). Puede esperar: sin códigos el juego funciona igual. Se podría automatizar, pero los
   códigos tendrían que pasar por el chat.

---

# El detalle, por bloques

Hecha el 2026-12-23 (R001-T097); lo que se comprobó sin nadie está en [acceptance-evidence.md](../specs/001-lanzamiento/acceptance-evidence.md), sección «Sprint 7».
**🔧 quiere decir que lo hace la herramienta** con el sí del paso 5 o del 8.

Los datos y menús de Roblox se comprobaron el 2026-12-23 en su documentación oficial, con fecha del 18 de diciembre de 2026. La letra entre
corchetes lleva a la página; **«sin confirmar»** quiere decir que ninguna página oficial lo dice así. El panel de creador es
<https://create.roblox.com/dashboard/creations>; aquí se llama **el panel**. El modo beta, los anuncios y los eventos se comprobaron el 2026-12-25.

## 0. Saber ya, porque tarda

**Al publicar, el juego solo lo verán mayores de 16 años con la edad comprobada** y los amigos de confianza del dueño. Para llegar a niños de 5 a
15 (casi todo nuestro público), Roblox pide antes \[[A]\]:

- [ ] **Cuenta dueña del grupo**, no la de otro miembro: al día con las normas, edad verificada con documento (si es adulta) y verificación en
  dos pasos. El documento se pone en Roblox → **Settings → Account Info → Continue with ID** \[[B]\]; los dos pasos, en **Settings → Security**
  (nombre del menú sin confirmar).
- [ ] **Una de dos:** suscripción Roblox Plus o Premium activa 2 meses seguidos, o pagar 1.000 Robux por el juego. Dónde: el panel → el juego →
  **Audience → Reach → Refundable publishing fee → Pay** \[[C]\]. No pagues hasta el bloque 6. **Cuándo los devuelve no está claro:** una página
  dice que solo si el juego mantiene 25 jugadores muy activos durante 60 días \[[C]\]; la otra, que siempre a los 90 días \[[A]\]. Las dos dicen que
  no vuelven si Roblox retira el juego por incumplir sus normas. Cuenta con poder perderlos.
- [ ] **100 jugadas de personas distintas** muy activas, de 16 años o más con la edad comprobada, en 60 días. «Muy activa» es cuenta con antigüedad,
  tiempo en nuestro juego y alguna compra en Roblox en esos 60 días. Se sigue en el panel → el juego → **Publish settings → Manage Audience** \[[A]\].
  Existe una revisión rápida de 50.000 Robux. A los 90 días se puede pedir de vuelta: si el juego sigue en regla y mantiene 25 jugadores
  muy activos, la recuperas y sigues llegando a los niños; si aún no los tiene, hay que dejarla puesta para seguir llegando. No vuelve si
  Roblox retira el juego por incumplir sus normas \[[C]\].
- [ ] **Cuestionario de contenido completo**, con resultado `Minimal`, `Mild` o `Moderate` (bloque 5). `Moderate` deja fuera a los de 5 a 8 años \[[A]\].

Decide con esto la fecha: el día de publicar no es el día en que entran los niños.

## 1. Decidir

Sin esto no se crea nada.

- [x] **Precios en Robux** (R001-T072). Aprobados el 2026-12-23: [precios.md](precios.md).
- [ ] **El décimo renacimiento** (D117): pide 1.250.000 de `Speed`, unos 107 minutos, casi todo caminadora. Di si se queda. Subirlo después
  perjudica a quien ya juega.
- [ ] **Decisiones tomadas por el agente:** D85 a D129 y D136 en [decisions.md](../specs/001-lanzamiento/decisions.md). Todas son provisionales.
  Di cuáles cambian; las que no nombres se quedan.
- [x] **El mapa nuevo.** El juego sale con él (D141, 2026-12-23), desde la rama `r003-union`. Los recorridos de la evidencia son del mapa
  anterior: hay que repetir, como mínimo, E01, E02, E11 y los carros.
- [x] **Las zonas del mapa nuevo:** la base, `Meadow`, `Swamp`, `Canyon`, `Frost` y `Volcano`, aprobadas el 2026-12-23.
- [x] **Criaturas:** las cuatro del Meadow y sus mutaciones, aprobadas y subidas el 2026-12-23.
- [ ] **Registros de marcas de «Carry a Sleeping Beast»** (D143): nadie los ha mirado. Busca el nombre entero y también `Sleeping Beast`, en juegos y
  software (clases 9 y 41), en el de [Estados Unidos](https://tmsearch.uspto.gov/), en [TMview](https://www.tmdn.org/tmview/) (Europa y más países) y en
  el [mundial de la OMPI](https://branddb.wipo.int/). Si sale algo parecido, pregunta a un abogado antes de publicar: después, cambiar de nombre es
  volver a darse a conocer.
- [ ] **Teléfono de referencia:** di qué Android de gama baja se usa. Sin él, E11 no se puede cerrar.

## 2. Leer un perfil antiguo, antes de publicar nada en pruebas

Publicar primero estropea el ensayo: el perfil antiguo pasa al formato nuevo y ya no se puede comparar.

- [ ] 🔧 **Leer el perfil de la cuenta del ensayo** con `tools/rehearse`, que solo lee. Usa la clave del paso 4: no hay que abrir Studio ni dar o quitar permisos. Hasta que se
  haga, `tools/publish` se niega a publicar en pruebas; saltárselo pide escribir `--without-rehearsal`.

Los cinco ensayos sueltos (D64, D74, D79, D92 y D97) quedan sustituidos por este: nadie los hizo, y el juego de hoy hace todos esos cambios de una vez.

## 3. Publicar en el lugar de pruebas y crear lo que se vende

- [ ] **Pedir la publicación en pruebas** en el chat. Cierra antes ese lugar en Studio, o Roblox responde «Server is busy».
- [ ] **Jugar cinco minutos con tu cuenta `BR899C`, antes que nadie.** Qué hacer, en [el ensayo](../specs/011-tercer-ciclo/ensayo-guardado.md#pasos). No entres con ella hasta entonces.
- [ ] 🔧 **Leer el perfil otra vez y comparar.** La herramienta dice si se perdió algo. Sin este visto bueno, `tools/publish` no publica en producción.
- [ ] **Mantenerlo privado.** Ahí las compras simuladas son gratis para cualquiera. Panel → *Don't Wake the Beast (Test)* → **Publish settings →
  Manage Audience → Manage access** \[[C]\]: la pestaña `Public` tiene que estar apagada.
- [ ] **Invitar a los probadores sin hacerlo público.** En Studio, con ese lugar abierto: **File → Invite early testers**, hasta 10 amigos de tu
  cuenta de Roblox; la primera vez te pide comprobar tu edad. Se ven y se quitan en **Manage Collaborators**, arriba a la derecha \[[C]\]. Entran
  aunque `Public` esté apagada: en **Manage access → Playtest**, `Early testers` está siempre encendido. `Playtesters`, en la misma pestaña, solo
  hace falta para miembros con permiso `Playtest`. **Edades:** si tienes 18 o más, tus invitados han de tener 16 o más, salvo que sean
  **amigos de confianza** (los menores de 9, además, con permiso de sus padres). Quien haga la prueba del niño tiene que serlo.
- [ ] 🔧 **Crear tres pases y catorce productos** (R001-T074), con los nombres y precios de [precios.md](precios.md), su texto y su dibujo. La herramienta escribe sus
  números en `src/shared/Config/Shop.luau`. Los crea sin precios regionales (`isManagedPricingEnabled` apagado): lo que paga un producto que no sirve se calcula con
  el precio de la lista (D142). **Míralo una vez en el panel** → **Monetization → Shop**: si salen marcados como `Listed`, se venden también fuera del juego \[[F]\]; la
  documentación no dice si crear uno «a la venta» lo marca, así que está **sin confirmar**.
- [x] **Subir los iconos** (`assets/ui/iconos/`; R001-T083). Hecho el 2026-12-25: los 49 del juego están en Roblox, privados y aprobados. Hasta ahora
  solo se han visto en Studio: al entrar en la publicación de pruebas, mira que ninguno salga vacío.
- [ ] **Pedir otra publicación en pruebas, ya con los números puestos.** Cierra antes ese lugar en Studio, como la primera vez. Después entra
  y abre la tienda: cada cosa debe enseñar su precio en Robux, no
  `TEST`. Mientras diga `TEST`, la compra es simulada: ni cobra ni prueba nada, y el bloque 4 no vale.

- [ ] **Encender la tabla de líderes** (D140). Con el juego ya publicado y alguna marca guardada: Creator Hub → la experiencia → **Leaderboard →
  Create**, con el almacén `BestSpeed`, y actívala. En el juego, la lista de jugadores gana las pestañas `Friends` y `Global`. En producción se repite.
  Míralo en un PC con dos personas: si con esas pestañas la lista crece y tapa las monedas, dilo (`Theme.PlayerList`).
- [ ] 🔧 **Registrar el borrado de datos a petición.** A mano sería: Creator Hub → Data Stores Manager → **RTBF Deletion**: la plantilla `Player_{UserId}`, ámbito
  `global`, para `PlayerProfiles` y `BestSpeed` (tabla «Datos guardados» de `docs/entorno.md`). En producción se repite.

## 4. Probar con personas

Cada prueba dice qué debes ver. Si ves otra cosa, apunta la hora y haz una captura.

- [ ] **Compra real** (E10, E18). **Gasta Robux de verdad**, de la cuenta con la que entres: 49 la bolsa y desde 149 un pase, con los
  precios aprobados. Si el botón dice `TEST`, para: falta la segunda publicación del bloque 3. Compra `Bag of Coins`: las monedas suben **una vez**. Sal y
  entra: siguen ahí. Compra un pase y cuenta los segundos hasta ver su efecto. Más de unos pocos segundos: dilo antes de vender pases (D87).
- [ ] **Salvar una bestia pagando** (E18). **También gasta Robux de verdad**: 39. El botón no debe decir `TEST`. Lleva una `Rare` lejos de
  casa hasta que despierte. Sale `Save your …!`; compra. Debe volver a tus brazos.
- [ ] **Dos personas** (E05, E06, E07), cinco viajes cada una:
  1. Una lleva una bestia inquieta y se queda quieta; la otra, al lado, pulsa `Calm`. La barra sube.
  2. Una deja que se le escape; la otra la coge del suelo. Se la queda la segunda, y solo hay una.
  3. Una se desconecta con una bestia en brazos. La otra la ve suelta en el suelo.
- [ ] **Salir y volver** (E08, E12). Compra `Swamp`, llena el corral, sal, espera 10 minutos y entra. Debes ver `Welcome back` con monedas y `Swamp`
  abierto. El panel → **Configurations → Server management → Restart Servers** \[[G]\] te asegura que es otro servidor. **No marques** `Restart only
  servers with outdated versions`: el tuyo ya está en la última y no se reiniciaría.
- [ ] **El teléfono con ocho jugadores** (E11). Los pasos y dónde leer los fotogramas están en [rendimiento.md](rendimiento.md). Tiene que mantener
  30 por segundo con ocho personas volviendo de `Canyon`.
- [ ] **Un niño, en un teléfono, sin ayuda** (E01). Cuenta nueva. Cronometra hasta que la primera bestia entra en el corral: menos de 2 minutos.
  No expliques nada; apunta dónde duda.
- [ ] **Tableta y teléfono de verdad:** al entrar, mira si el chat se abre solo y tapa botones; si tarda más de 10 s en abrirse, dilo. Repite con una
  cuenta sin chat. Con el chat abierto durante el tutorial, que la frase se lea entera. En la tableta, con
  el carro y dos bestias, mira que tres avisos seguidos no tapen al personaje ni las barras.
- [ ] **Un mando de verdad**, Xbox y PlayStation. Un viaje entero, comprar una mejora, abrir la barrera de `Swamp`, reparar el carro y abrir la
  oferta de salvar una bestia (`R1`): cancela la compra, que cuesta Robux de verdad. Empuja la palanca a medias: debes andar despacio. Con `Sprint` apretado, coge el teclado: no debe quedarse corriendo. Mira si salen los dibujos de tu mando. Con la tienda abierta, abre el menú de
  Roblox y ciérralo, y después cancela una compra: `B` tiene que cerrar una sola cosa cada vez y el marco del botón elegido, volver.
- [ ] **Cambiar de ventana en un PC.** Entra al juego en ventana, pasa a otro programa medio minuto y vuelve: el detalle (`Settings → Beast effects`
  en `Auto`) no debe quedarse bajo. Repítelo abriendo el juego y cambiando de ventana mientras carga.
- [ ] **Móvil con mala cobertura.** Un viaje por datos, en un sitio con poca señal: capturar, `Sprint`, `Calm`, sacar y guardar el carro, y entregar.
  Ningún botón debe quedarse apagado más de 8 segundos, ni el personaje correr solo.
- [ ] **Un interruptor y los eventos,** que en Studio no se pueden ver. En el juego de pruebas, crea la clave `sam_enabled` en `false` ([interruptores.md](interruptores.md)) y publícala: Sam
  y su poste desaparecen en menos de 5 minutos. Borra la clave, publica y mira que vuelve. Después, panel → **Analytics → Custom → View Events**: tienen que llegar eventos.
- [ ] **Escuchar los sonidos.** Los hace otra persona del equipo; hasta entonces suenan los provisionales, que nadie ha oído. Baja el volumen antes de la rabieta. Los más dudosos y sus repuestos están en
  [assets/audio/README.md](../assets/audio/README.md).

## 5. Preparar el juego de verdad

- [ ] **Crear la experiencia de producción** bajo el grupo Desa Studio (R001-T086). Studio → archivo nuevo → **File → Publish**: nace privada \[[C]\];
  déjala así. Ponle ya el nombre definitivo, `Carry a Sleeping Beast` (D143). Pasa por el chat sus dos números, `UniverseId` y `PlaceId`: van en [entorno.md](entorno.md).
- [ ] **La clave de lanzamiento** (paso 4). Es la misma para publicar: lleva `universe:publish` de los dos juegos ([lanzamiento-herramienta.md](lanzamiento-herramienta.md)).
- [ ] 🔧 **Ajustes.** Ocho jugadores por servidor; teléfono, tableta, PC y consola encendidos, y realidad virtual apagada. **A mano, en Studio:** **Game Settings → Security →
  Enable Studio Access to API Services**, **apagado**. Solo horizontal: ya lo pone el proyecto.
- [ ] **Cuestionario de contenido completo**, no solo la primera pregunta. Panel → **Publish settings → Content ratings → Get a rating** \[[J]\]; pide antes
  nombre, descripción y género, y lleva de 15 minutos a una hora. Sin sangre, sin apuestas; compras, sí; objetos de pago al azar, **no**. Debe salir
  `Minimal` o `Mild`. Si solo respondes la primera pregunta sale `Content May Vary`, que es solo para mayores de 16 \[[C]\].
- [ ] 🔧 **Página** (R001-T096): nombre, descripción, icono, seis miniaturas y los dos idiomas. Todo lo que se pega está en [pagina.md](pagina.md), con el sitio de cada cosa. Busca otra vez «Carry a Sleeping Beast» en Roblox,
  en Steam y en la web y, si ya existe, decide el nombre. En la portada de Roblox caben cinco miniaturas a la vez \[[K]\]: se
  queda fuera la de los biomas, que no enseña ninguna bestia.
- [ ] 🔧 **Tabla de traducción** de los textos del juego, español y portugués: `assets/page/locale/game.csv`. **Después, a mano,** juega un viaje en español. Si la
  herramienta fallara, los cinco pasos están en
  [pagina.md](pagina.md#cómo-se-carga): enciende **Use Translated Content** \[[L]\], añade los dos idiomas, comprueba antes de subirla cómo llama Roblox a sus columnas y
  juega un viaje en español. Sin la tabla, el juego sale en inglés o con la traducción automática.
- [ ] 🔧 **Las doce insignias, empezando al menos tres días antes de publicar.** Roblox deja crear cinco gratis cada 24 horas (el día cambia a las 00:00 GMT):
  cinco, cinco y dos salen por 0 Robux; todas el mismo día, 700. La lista por días, los textos y los dibujos están en [insignias.md](insignias.md). La herramienta
  crea cinco al día, escribe sus números en `src/shared/Config/Badges.luau` y no acepta pagar por ninguna. Hace falta publicar después. Si alguna llega
  tarde, quien ya se la ganó la recibe al volver a entrar, menos la del Gigante (`GiantCalmed`).
- [ ] **Los códigos de regalo.** Panel → el juego → **Configs → Create config**, con la clave `gift_codes` y tipo JSON; cómo se escribe cada uno, en
  [codigos.md](codigos.md). Se ponen y se cambian sin publicar el juego. **Ningún código en el chat ni en un archivo del repositorio, que es público.** Haz antes una prueba en
  la experiencia de pruebas: escríbelo en `More → Gifts`; debe dar su premio una vez y, la segunda, decir `You already used it!`. Sin códigos el juego funciona igual.
- [ ] 🔧 **Crear otra vez los tres pases y catorce productos**, ahora en producción. Sus números van en `Config/Shop.luau` al lado de los de pruebas (`LiveId` y `TestId`),
  y cada juego usa los suyos. El guardián no deja publicar si falta alguno o si es el de pruebas.

## 6. Publicar

- [ ] **Mirar a mano dos cosas que el guardián no ve** (R001-T118). El guardián lee el texto línea a línea: busca en `src/shared/Config/Shop.luau`
  que no haya `["LiveId"]` ni un `LiveId = 0`, y en `default.project.json` que ningún `$path` apunte a `tests`.
- [ ] **Escribir la vuelta atrás:** qué versión se repone y quién. Son tres pasos, porque **reponer no publica** \[[M]\]: panel → **Configurations →
  Places** → el lugar → **Version History → Restore**; abrir el lugar en Studio y **File → Publish**; y **Configurations → Server management → Restart
  Servers** \[[G]\]. Un perfil que ya pasó al formato nuevo no entra en una versión vieja: la salida es otra versión arreglada. Ten dos horas libres.
- [ ] 🔧 **Pedir la publicación en producción** en el chat, para esa vez. Los permisos de otro día no valen.
- [ ] **El nombre en Roblox** (D143): el panel → el juego debe decir `Carry a Sleeping Beast`. Si dice otra cosa, cámbialo antes de hacerlo público \[[C]\].
- [ ] **Hacerla pública:** **Publish settings → Manage Audience → Manage access → Public** y **Save Changes** \[[C]\]. Con `Friends` encendido solo entran
  amigos: apágalo. El pago de 1.000 Robux no hace falta para los mayores de 16.
- [ ] **Mirar a los 15 minutos, a la hora y a las 24 horas:** errores (**Monitoring → Error Report** \[[N]\]), guardados fallidos, embudo de entrada y compras con error. Si falla el
  guardado de más de 1 de cada 100 sesiones, vuelve atrás. Qué mirar el primer día y desde cuándo preocuparse: [primer-dia.md](primer-dia.md).
- [ ] **Decidir si sale en la portada desde el primer minuto** o empieza en beta: [abajo](#público-pero-fuera-de-la-portada).
- **Si la mamá, Sam o la cama dan problemas con gente dentro,** se apagan sin publicar: panel → el juego → **Configs → Create config**, y publicar la clave. Son cuatro, en
  [interruptores.md](interruptores.md): `mother_enabled`, `mother_percent` (de fábrica `40`; más suave, `15`), `sam_enabled` y `bed_enabled`. Llega en menos de 5 minutos; entra
  y míralo. **Para lanzar no hay que crear ninguna.**

### Público, pero fuera de la portada

**Propuesta, la decides tú:** publicar en modo beta, arreglar lo que diga [primer-dia.md](primer-dia.md) y quitarla después. Es gratis.

- **Qué hace.** El juego es público y se encuentra con el enlace y el buscador, pero no sale en `Recommended For You`, la fila de la portada. También se puede
  anunciar \[[O]\].
- **Dónde está, con una duda.** Roblox lo anunció en diciembre de 2025: panel → el juego → **Settings → Public → Enable beta mode → Save Changes** \[[O]\]. Su
  documentación de hoy no habla de beta: dice **Audience → Advanced Settings → Recommendations → Exclude from recommendations**, para juegos ya públicos \[[C]\]. Las dos
  sacan el juego de esa fila. **Mira antes cuál sale en el juego de pruebas**, sin hacerlo público.
- **Si es la segunda,** púlsala nada más hacerlo público: entre medias, la portada podría enseñarlo.
- **Se quita y se vuelve a poner** con el mismo interruptor; volver a entrar en beta, como mucho una vez cada 10 minutos. El enlace no cambia. El cuestionario de contenido tiene que
  estar hecho \[[O]\].
- **Por qué interesa.** La portada ordena los juegos según lo que hacen **quienes llegan de ella** \[[P]\]. En beta no llega nadie de ahí, así que un fallo del primer día no se
  mide en esa cuenta. Un desarrollador cuenta que salió sin pulir, volvía el 7 % al día siguiente y el juego ya no remontó ([vídeo][masty-portada]). Es su palabra.
- **Cuándo quitarla.** Marcas nuestras, sin datos que las respalden: ningún guardado perdido, ningún paso del tutorial que pierda a más de 1 de cada 4 y al menos 50 jugadores nuevos vistos.

**Sin confirmar, y conviene saberlo antes de alargarla:**

- **Si lo jugado en beta cuenta para los 100 jugadores** que abren el juego a los niños. Ni el anuncio ni la página de esos 100 lo dicen. La prueba no cuesta nada: con gente jugando
  en beta, mira si sube el contador de **Publish settings → Manage Audience**. Si no sube, quita la beta en cuanto el juego aguante.
- **Si Roblox tiene en cuenta lo jugado en beta** después de quitarla. Se lo preguntaron en el propio anuncio y no hay respuesta suya entre las que se pueden leer.
- **La beta retrasa otra fuente de jugadores:** según [el mismo desarrollador][masty-portada], la portada también trae a los que cuentan para los 100, y más que los anuncios.

### Qué día y a qué hora

- **Propuesta: un martes o un miércoles**, a la hora en que tengas dos horas libres y puedas mirar otra vez al día siguiente. Es criterio nuestro: deja días para arreglar algo antes del
  fin de semana. Roblox no recomienda ningún día en las páginas que hemos leído.
- **Un sábado a las 9:00 del Pacífico, no** (12:00 en Bogotá, 18:00 en Madrid en invierno): según [el mismo desarrollador][masty-volver], es cuando más gente está en sus juegos de siempre y los
  anuncios salen más caros. Es su opinión.
- **En beta la hora casi no importa.** La que cuenta es la del día en que se quita.

### La campaña de pago

**Opcional, cuesta dinero y no está pedida.** Muchos juegos llegan a los 100 jugadores sin ella, dice Roblox \[[Q]\]. Si quieres hacerla, la creas y la pagas tú.

- **Cuál.** En [Ads Manager](https://create.roblox.com/advertise), **Create campaign**, con el objetivo **Roblox Kids and Select**, en el grupo **Qualify for**. Busca justo a los jugadores que cuentan y se para
  sola al llegar a los 100 \[[Q]\].
- **La que no sirve para esto: `Only longer plays`.** Roblox dice que **no cuenta** para los 100 \[[Q]\], aunque en Discord hay quien la recomienda. Sirve para probar el juego: trae a gente que juega más
  rato, casi toda mayor de 18.
- **Cómo se paga: hay dos cuentas, y conviene mirarlo antes de cambiar Robux.** La página lo cuenta en tres sitios \[[Q]\]:
  - **Con tu cuenta personal** se puede anunciar también un juego del grupo. Paga con tarjeta, si tienes 18 años o más, o con tus créditos de anuncio.
  - **Con la cuenta del grupo**, solo con créditos de anuncio.
  - Los créditos se compran con Robux y **ese cambio no se puede deshacer**. Mira primero en **Billing & payments → Payment settings** qué deja elegir. Una vez publicada la campaña, la forma de pago no se
    cambia.
- **No hay un precio fiable.** Roblox avisa de que cada partida sale más cara que en una campaña normal, y no da cifra \[[Q]\]. Lo que cuentan cuatro desarrolladores en el Discord de Oddblock:

  | Lo que dicen | Qué vale |
  |---|---|
  | 20 $ trajeron 30 jugadores de los que cuentan (23-12) | La palabra de su autor. A ese precio, 100 son **unos 70 $** |
  | Esta misma campaña, recién empezada: 9,24 $, 262 partidas y un 6,9 % que pulsa el anuncio (24-12) | Es la única captura que hay de ella, y **no enseña cuántos de los que cuentan trajo**. Sale a 0,035 $ por partida, pero una partida no es un jugador que cuente |
  | Un juego para mayores de 16 apagó los anuncios porque solo le sumaron unos 20 de los que cuentan; iba por 49 de 100 (22-12) | La palabra de su autor, sin decir cuánto gastó |
  | 100 por unos 30 $, si el juego es bueno (23-12) | Una opinión, y pensada para anuncios de partidas largas, que hoy no cuentan |

- **Si la haces:** pon un presupuesto total, no diario, para que tenga techo. Si a los 3 o 5 días no avanza, Roblox aconseja parar y mejorar los primeros minutos del juego \[[Q]\].
- **La otra vía de pago** es la revisión rápida, de 50.000 Robux ([bloque 0](#0-saber-ya-porque-tarda)).

## 7. Después: la `Golden Hour` como evento de Roblox

**Propuesta, la decides tú.** Es gratis, pero es público. Hoy la fiesta de los sábados está hecha, nace apagada y solo la anuncia un cartel dentro del juego. Como evento oficial sale en la página del
juego con un botón, `Notify Me`: a quien lo pulsa le llega un aviso al empezar \[[R]\].

- [ ] **Encenderla:** la clave `golden_hour_enabled` en `true`, antes del viernes a las 19:00 UTC ([interruptores.md](interruptores.md#encender-la-golden-hour)). Hazlo **antes** de anunciar nada: un evento sin fiesta
  es peor que ninguno.
- [ ] **Crear el evento, primero en privado:** panel → el juego → **Engagement → Events & Updates → Create Event or Update** \[[R]\]. Título, `Golden Hour`; subtítulo, `Way more mutated beasts!`; el lugar, el
  principal; y **sábado de 19:00 a 20:00 UTC** (14:00 en Bogotá, 20:00 en Madrid en invierno). Comprueba en qué hora local trabaja el formulario. Sin dibujo propio usa la miniatura del juego; Roblox aconseja uno distinto.
- [ ] **Pasarlo a público una semana antes.** El plazo es nuestro: Roblox no pone ninguno.
- [ ] **Uno por sábado.** La página no dice que se puedan repetir solos. Caben 10 a la vez, entre abiertos y por venir \[[R]\]: diez semanas.
- **Si hay que quitarlo:** en esa misma pantalla, **⋯ → Delete Event**. Apagar la fiesta no quita el evento, ni al revés.
- **Sin confirmar:** si los menores de 13 pueden pulsar `Notify Me`, y si el evento necesita que el juego sea público. Se mira en el juego de pruebas, con el evento en privado.
- **No esperes que nos descubran por ahí:** para salir en la lista de eventos del momento hacen falta 1.000 apuntados \[[R]\].

[A]: https://create.roblox.com/docs/production/publishing/kids-and-select
[B]: https://create.roblox.com/docs/production/publishing/account-verification
[C]: https://create.roblox.com/docs/production/publishing/publish-games-and-places
[F]: https://create.roblox.com/docs/production/monetization/developer-products
[G]: https://create.roblox.com/docs/projects/update-games
[J]: https://create.roblox.com/docs/production/promotion/content-ratings
[K]: https://create.roblox.com/docs/production/publishing/thumbnails
[L]: https://create.roblox.com/docs/production/localization/automatic-translations
[M]: https://create.roblox.com/docs/projects/version-history
[N]: https://create.roblox.com/docs/production/analytics/error-report
[O]: https://devforum.roblox.com/t/a-new-way-to-test-before-launch-experience-betas/4144485
[P]: https://create.roblox.com/docs/production/promotion/discovery
[Q]: https://create.roblox.com/docs/production/promotion/ads-manager
[R]: https://create.roblox.com/docs/production/promotion/experience-events
[masty-portada]: https://www.youtube.com/watch?v=rKkobWed4mo
[masty-volver]: https://www.youtube.com/watch?v=t5Q3XT1xYAc
