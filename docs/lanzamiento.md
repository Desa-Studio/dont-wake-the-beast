# Lista para lanzar

Lo que solo puede hacer una persona del equipo. Va en orden: cada bloque tapa al siguiente. Hecha el 2026-12-23 (R001-T097); lo que se
comprobó sin nadie está en [acceptance-evidence.md](../specs/001-lanzamiento/acceptance-evidence.md), sección «Sprint 7».

Los datos y menús de Roblox se comprobaron el 2026-12-23 en su documentación oficial, con fecha del 18 de diciembre de 2026. La letra entre
corchetes lleva a la página; **«sin confirmar»** quiere decir que ninguna página oficial lo dice así. El panel de creador es
<https://create.roblox.com/dashboard/creations>; aquí se llama **el panel**.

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

## 2. Ensayar el guardado, antes de publicar nada en pruebas

Publicar primero estropea el ensayo: el perfil antiguo pasa al formato nuevo y ya no se puede comparar.

- [ ] **Dar permiso de lectura de datos.** Abre en Studio el lugar de pruebas (el permiso es por juego y por persona) y pulsa **MCP**, abajo a la
  derecha → **MCP Permissions**. En **Save & load data**, activa `universe-datastores.objects:read` y `universe-datastores.versions:list`. Hace falta
  también **Game Settings → Security → Enable Studio Access to API Services** \[[D]\]. Debes ver los tres activados; al acabar el ensayo, quítalos.
- [ ] **Pedir el ensayo en el chat:** «haz los ensayos D64, D74, D79, D92 y D97». Van en ese orden y su guion está en
  [trials/](../specs/001-lanzamiento/trials/). Los que coincidan en un mismo salto de versión se hacen de una vez, como dice D97.
  El perfil va ya por la versión 10 (spec 009): al acabar tienen que estar los ocho campos nuevos con su valor de partida:
  `goalsDone` 0, `collectionDue` y `codes` vacíos, `referrals` 0, `wasReferred` `false`, `companion` `""` (la mejor del corral),
  `goalTally` con `big` vacío, `giant` `false`, `errands` 0 y `count` 0, y `peddler` con `visit` 0 y `shelves` vacío.
- [ ] **Entrar tú** con la cuenta de prueba cuando el ensayo lo pida, y no antes. Debes encontrar tus bestias, monedas y mejoras de siempre.

## 3. Publicar en el lugar de pruebas y crear lo que se vende

- [ ] **Pedir la publicación en pruebas** en el chat. Cierra antes ese lugar en Studio, o Roblox responde «Server is busy».
- [ ] **Mantenerlo privado.** Ahí las compras simuladas son gratis para cualquiera. Panel → *Don't Wake the Beast (Test)* → **Publish settings →
  Manage Audience → Manage access** \[[C]\]: la pestaña `Public` tiene que estar apagada.
- [ ] **Invitar a los probadores sin hacerlo público.** En Studio, con ese lugar abierto: **File → Invite early testers**, hasta 10 amigos de tu
  cuenta de Roblox; la primera vez te pide comprobar tu edad. Se ven y se quitan en **Manage Collaborators**, arriba a la derecha \[[C]\]. Entran
  aunque `Public` esté apagada: en **Manage access → Playtest**, `Early testers` está siempre encendido. `Playtesters`, en la misma pestaña, solo
  hace falta para miembros con permiso `Playtest`. **Edades:** si tienes 18 o más, tus invitados han de tener 16 o más, salvo que sean
  **amigos de confianza** (los menores de 9, además, con permiso de sus padres). Quien haga la prueba del niño tiene que serlo.
- [ ] **Crear tres pases y catorce productos** (R001-T074), con los nombres y precios de [precios.md](precios.md). Panel → la experiencia de
  pruebas → **Monetization → Passes → Create pass** \[[E]\] y **Monetization → Developer Products → Create developer product** \[[F]\]. No marques
  ninguno como `Listed`: se venderían fuera del juego \[[F]\]. En los productos **no actives `Enable Managed Pricing`** (precios regionales y
  pruebas de precio): lo que paga un producto que no sirve se calcula con el precio de la lista (D142). En los pases no importa. El número sale con **⋯ → Copy Asset ID**; pásalos por el chat, que van en
  `src/shared/Config/Shop.luau`.
- [x] **Subir los iconos** (`assets/ui/iconos/`; R001-T083). Hecho el 2026-12-25: los 49 del juego están en Roblox, privados y aprobados. Hasta ahora
  solo se han visto en Studio: al entrar en la publicación de pruebas, mira que ninguno salga vacío.
- [ ] **Pedir otra publicación en pruebas, ya con los números puestos.** Cierra antes ese lugar en Studio, como la primera vez. Después entra
  y abre la tienda: cada cosa debe enseñar su precio en Robux, no
  `TEST`. Mientras diga `TEST`, la compra es simulada: ni cobra ni prueba nada, y el bloque 4 no vale.

- [ ] **Encender la tabla de líderes** (D140). Con el juego ya publicado y alguna marca guardada: Creator Hub → la experiencia → **Leaderboard →
  Create**, con el almacén `BestSpeed`, y actívala. En el juego, la lista de jugadores gana las pestañas `Friends` y `Global`. En producción se repite.
  Míralo en un PC con dos personas: si con esas pestañas la lista crece y tapa las monedas, dilo (`Theme.PlayerList`).
- [ ] **Registrar el borrado de datos a petición.** Creator Hub → Data Stores Manager → **RTBF Deletion**: la plantilla `Player_{UserId}`, ámbito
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
- [ ] **Escuchar los sonidos.** Los hace otra persona del equipo; hasta entonces suenan los provisionales, que nadie ha oído. Baja el volumen antes de la rabieta. Los más dudosos y sus repuestos están en
  [assets/audio/README.md](../assets/audio/README.md).

## 5. Preparar el juego de verdad

- [ ] **Crear la experiencia de producción** bajo el grupo Desa Studio (R001-T086). Studio → archivo nuevo → **File → Publish**: nace privada \[[C]\];
  déjala así. Ponle ya el nombre definitivo, `Carry a Sleeping Beast` (D143). Pasa por el chat sus dos números, `UniverseId` y `PlaceId`: van en [entorno.md](entorno.md).
- [ ] **Su clave de publicación.** Panel → [**API Keys**](https://create.roblox.com/dashboard/credentials?activeTab=ApiKeysTab) **→ Create API Key** \[[H]\],
  solo para esa experiencia y con un solo permiso, `universe:publish`, el que usa la publicación ([entorno.md](entorno.md)). Guárdala tú en
  GitHub → **Settings → Environments → production**, con el nombre `ROBLOX_OPEN_CLOUD_API_KEY`. Nunca en el chat ni en un archivo.
- [ ] **Ajustes.** Ocho jugadores por servidor: panel → **Configurations → Places** → el lugar → **Access** (el número solo se pone en el panel \[[I]\];
  el nombre de la casilla, sin confirmar). Teléfono, tableta, PC y consola activados (dónde, sin confirmar). En Studio, **Game Settings → Security →
  Enable Studio Access to API Services**, **apagado**. Solo horizontal: ya lo pone el proyecto.
- [ ] **Cuestionario de contenido completo**, no solo la primera pregunta. Panel → **Publish settings → Content ratings → Get a rating** \[[J]\]; pide antes
  nombre, descripción y género, y lleva de 15 minutos a una hora. Sin sangre, sin apuestas; compras, sí; objetos de pago al azar, **no**. Debe salir
  `Minimal` o `Mild`. Si solo respondes la primera pregunta sale `Content May Vary`, que es solo para mayores de 16 \[[C]\].
- [ ] **Página** (R001-T096). Todo lo que se pega está en [pagina.md](pagina.md), con el sitio de cada cosa. Busca otra vez «Carry a Sleeping Beast» en Roblox,
  en Steam y en la web y, si ya existe, decide el nombre. Elige uno de los tres iconos y sube las cinco miniaturas de 1920×1080 \[[K]\]. Pon el nombre y la
  descripción en inglés, español y portugués.
- [ ] **Tabla de traducción** de los textos del juego, español y portugués: `assets/page/locale/game.csv`. Los cinco pasos están en
  [pagina.md](pagina.md#cómo-se-carga): enciende **Use Translated Content** \[[L]\], añade los dos idiomas, comprueba antes de subirla cómo llama Roblox a sus columnas y
  juega un viaje en español. Sin la tabla, el juego sale en inglés o con la traducción automática.
- [ ] **Las doce insignias, empezando al menos tres días antes de publicar.** Roblox deja crear cinco gratis cada 24 horas (el día cambia a las 00:00 GMT):
  cinco, cinco y dos salen por 0 Robux; todas el mismo día, 700. La lista por días, los textos y los dibujos están en [insignias.md](insignias.md). Créalas en
  la experiencia de producción y pasa por el chat el **Asset ID** de cada una: van en `src/shared/Config/Badges.luau`, y hace falta publicar después. Si alguna llega
  tarde, quien ya se la ganó la recibe al volver a entrar, menos la del Gigante (`GiantCalmed`).
- [ ] **Los códigos de regalo.** Panel → el juego → **Configs → Create config**, con la clave `gift_codes` y tipo JSON; cómo se escribe cada uno, en
  [codigos.md](codigos.md). Se ponen y se cambian sin publicar el juego. **Ningún código en el chat ni en un archivo del repositorio, que es público.** Haz antes una prueba en
  la experiencia de pruebas: escríbelo en `More → Gifts`; debe dar su premio una vez y, la segunda, decir `You already used it!`. Sin códigos el juego funciona igual.
- [ ] **Crear otra vez los tres pases y catorce productos**, ahora en producción, también sin `Enable Managed Pricing` en los productos, y pasar sus
  números.

## 6. Publicar

- [ ] **Mirar a mano dos cosas que el guardián no ve** (R001-T118). El guardián lee el texto línea a línea: busca en `src/shared/Config/Shop.luau`
  que no haya `["Id"]` ni un `Id = 0`, y en `default.project.json` que ningún `$path` apunte a `tests`.
- [ ] **Escribir la vuelta atrás:** qué versión se repone y quién. Son tres pasos, porque **reponer no publica** \[[M]\]: panel → **Configurations →
  Places** → el lugar → **Version History → Restore**; abrir el lugar en Studio y **File → Publish**; y **Configurations → Server management → Restart
  Servers** \[[G]\]. Un perfil que ya pasó al formato nuevo no entra en una versión vieja: la salida es otra versión arreglada. Ten dos horas libres.
- [ ] **Pedir la publicación en producción** en el chat, para esa vez. Los permisos de otro día no valen.
- [ ] **El nombre en Roblox** (D143): el panel → el juego debe decir `Carry a Sleeping Beast`. Si dice otra cosa, cámbialo antes de hacerlo público \[[C]\].
- [ ] **Hacerla pública:** **Publish settings → Manage Audience → Manage access → Public** y **Save Changes** \[[C]\]. Con `Friends` encendido solo entran
  amigos: apágalo. Entonces, el pago de 1.000 Robux si no hay suscripción.
- [ ] **Mirar a los 15 minutos, a la hora y a las 24 horas:** errores (**Monitoring → Error Report** \[[N]\]), guardados fallidos, embudo de entrada y compras con error. Si falla el
  guardado de más de 1 de cada 100 sesiones, vuelve atrás.

[A]: https://create.roblox.com/docs/production/publishing/kids-and-select
[B]: https://create.roblox.com/docs/production/publishing/account-verification
[C]: https://create.roblox.com/docs/production/publishing/publish-games-and-places
[D]: https://create.roblox.com/docs/studio/mcp-open-cloud
[E]: https://create.roblox.com/docs/production/monetization/passes
[F]: https://create.roblox.com/docs/production/monetization/developer-products
[G]: https://create.roblox.com/docs/projects/update-games
[H]: https://create.roblox.com/docs/cloud/auth/api-keys
[I]: https://create.roblox.com/docs/reference/engine/classes/Players
[J]: https://create.roblox.com/docs/production/promotion/content-ratings
[K]: https://create.roblox.com/docs/production/publishing/thumbnails
[L]: https://create.roblox.com/docs/production/localization/automatic-translations
[M]: https://create.roblox.com/docs/projects/version-history
[N]: https://create.roblox.com/docs/production/analytics/error-report
