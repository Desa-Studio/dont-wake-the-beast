# 007 · I1 Insignias, códigos de regalo e invitar amigos

## Qué verá el jugador

- **Insignias.** Doce, las de siempre de Roblox, con el dibujo de una bestia nuestra: la primera bestia en casa, el primer
  renacimiento, el corral lleno, cada bioma abierto, la primera `Crystal`, `Shadow` y `Legendary`, calmar al Gigante y tener
  todas las bestias. El aviso lo pone Roblox.
- **Códigos.** En `More` hay un sitio donde escribir un código de regalo. Dice qué dio, o por qué no, en una línea.
- **Invitar.** También en `More`, y una vez por partida en una tarjeta pequeña después de algo bueno. Cuando el amigo lleva a
  casa su primera bestia, los dos ganan una `Second Chance`.

## Lo que dice Roblox (documentación leída el 2026-12-24)

| Pregunta | Respuesta | Fuente |
|---|---|---|
| ¿Se puede premiar por invitar? | Sí, a quien invita y a quien llega, con monedas del juego o una insignia | [Friend referral system](https://create.roblox.com/docs/production/promotion/referral-system) |
| ¿A qué edades? | «All players are eligible»: sin límite de edad para cobrar. Si alguien puede **enviar** depende del jugador y del aparato: se pregunta con `CanSendGameInviteAsync` | La misma, y [Player invite prompts](https://create.roblox.com/docs/production/promotion/invite-prompts) |
| ¿Cuándo funciona? | Con el juego publicado desde hace un día. `ReferredByPlayerId` llega con cualquier invitación | La misma |
| ¿Qué aconseja contra el abuso? | Un premio por amigo, una sola vez, y vigilar | La misma |
| ¿Premiar «me gusta», seguir o entrar en un grupo o en Discord? | No se hace: sacar a los jugadores de Roblox está prohibido y los enlaces sociales piden 16 años | [Community Standards](https://about.roblox.com/community-standards) |
| ¿Cuánto cuesta una insignia? | Cinco gratis cada 24 h (hora GMT) por juego; las demás de ese día, 100 Robux cada una | [Badges](https://create.roblox.com/docs/production/publishing/badges) |

Por eso el panel de códigos no nombra ninguna red social ni promete que los códigos estén fuera de Roblox.

## Criterios

**T1 · Insignias**
1. `ctx.Badges.award(session, name)` vuelve en el acto, sin esperar a Roblox, y nunca lanza un error.
2. Pedir la misma dos veces la concede una. La que el jugador ya tiene no se vuelve a pedir.
3. Con el identificador a 0 no pasa nada. Al crearla, quien ya lo había hecho la recibe al entrar (menos la del Gigante).
4. Si Roblox falla, tres intentos cada 10 s; si no contesta, el juego sigue igual.

**T2 · Códigos**
1. Ningún código está en el repositorio, en el cliente ni en la consola: viven en la configuración en vivo, solo del servidor.
2. Un código vale una vez por jugador, también con dos peticiones a la vez y desde dos servidores.
3. Uno caducado, uno que aún no empieza o uno desconocido no dan nada. No se distingue «no existe» de «aún no empieza».
4. A lo bruto: cinco fallos y hay que esperar a que pase un minuto desde el primero, también saliendo y volviendo a entrar en ese servidor. La cuenta es de
   cada servidor: cambiar de servidor da otros cinco, y entrar cuesta más que esperar (I1-D09).
5. Un error al escribir la configuración no rompe el servidor ni el balance: lo que no cuadra se ignora y se avisa.
6. Con todos los códigos a la vez, ningún renacimiento se adelanta más de un 5 %.

**T3 · Invitar**
1. Cobran los dos, una vez por amigo, cuando el amigo entrega su primera bestia; quien invita, diez veces como mucho.
2. Quien invitó cobra aunque esté en otro servidor o no esté jugando.
3. Invitarse a uno mismo, o entrar otra vez, no da nada. Quien ya jugaba antes no cuenta como amigo nuevo.
4. En ningún perfil queda el `UserId` de otra persona.

**T4 · El momento justo**
1. La tarjeta sale una vez por partida como mucho, después de algo bueno, y nunca con una bestia encima, en el tutorial ni con
   un panel abierto. Se va sola y no tapa nada.
2. Si Roblox dice que ese jugador no puede invitar, no se le enseña ni la tarjeta ni el botón.

## Decisiones

- **I1-D01 · Las insignias se miran por lo que el jugador tiene, no por el momento.** Una regla pura dice cuáles se ganó con su
  colección, sus renacimientos, sus biomas y su corral, y se repasa al entrar. Así se pueden crear después del lanzamiento.
  Deshacerla: quitar `look` y llamar a `award` desde cada sitio.
- **I1-D02 · La duodécima es «todas las bestias»** (las 20 que no son `Legendary`): es la única meta larga de la lista.
- **I1-D03 · Un código da un porcentaje, no una cifra.** `share` son centésimas de lo que cuesta el siguiente renacimiento de
  quien lo canjea, y entre todos los códigos vivos no pasan de 3. Así vale lo mismo para quien empieza que para quien lleva
  semanas, y nunca adelanta un renacimiento. También puede dar 1 o 2 `Second Chances`. Deshacerla: la regla `giftOf`.
- **I1-D04 · Por un amigo se gana una `Second Chance`, nunca monedas ni `Speed`.** Diez amigos no tocan el balance, y el premio
  sirve justo cuando se juega con otro. Deshacerla: `Chances` en `Config/Invites` y la función `give` de
  `Services/Invites`.
- **I1-D05 · El amigo cuenta cuando lleva a casa su primera bestia.** Entrar y salir con cuentas nuevas no da nada; jugar un
  minuto, sí. Deshacerla: la condición de `InviteRules`.
- **I1-D06 · A quien invitó se le avisa con un mensaje en su perfil** (el de ProfileStore, en su propio almacén). Llega aunque
  esté en otro servidor o sin jugar, y ningún perfil guarda el `UserId` de otra persona.
- **I1-D07 · La invitación de media partida es una tarjeta, no la ventana de Roblox.** La ventana solo se abre si el jugador
  pulsa: abrirla sola tapa el juego y las normas piden que decida él.
- **I1-D08 · Los códigos se abren desde `More`** y con la tecla `8` en ordenador. El panel no nombra redes sociales.
- **I1-D09 · Los fallos se cuentan en cada servidor.** Guardarlos en el perfil o en `MemoryStore` añade una espera y un campo para
  proteger algo que se anuncia en público y vale como mucho dos `Second Chances`. A cambio, `docs/codigos.md` pide códigos que no
  sean una palabra corriente. Deshacerla: `guesses` en `Services/Codes`.
- **I1-D10 · El tope de los códigos cuenta los que valen a la vez.** Uno que empieza cuando otro acaba no se estorba con él, así
  se pueden dejar escritos los de varias semanas. A cambio, quien
  canjee los de dos semanas antes del mismo renacimiento junta hasta un 6 % de sus monedas; el simulador solo mide los de un
  mismo momento. Para evitarlo basta con escribir códigos de `share` 1.

## Evidencia (2026-12-24)

**Jugado en Studio**, en iPhone 7 (667×375) y PC. Era un archivo local con tres cosas puestas a mano: códigos inventados en lugar
de la configuración en vivo, el tutorial ya hecho y «este jugador vino invitado».

| Qué se hizo | Qué pasó |
|---|---|
| Canjear un código de monedas y otro de los dos premios | `+200 coins!` y `+400 coins and 2 Second Chances!`; el contador, en 600 |
| El mismo otra vez, uno caducado, uno que no ha empezado, uno inventado | `You already used it!`, `That code is over!`, y `That code doesn't work.` los dos últimos |
| Cinco fallos seguidos | `Too many tries! Wait a minute.`, también con un código bueno |
| Peticiones falsas al servidor: sin datos, un número, una tabla, 200.000 letras, un campo de más, sin `opId` | `bad_request` en todas |
| Abrir el panel antes de que lleguen los códigos | `Still loading. Try again.` |
| Escribir con teclas del juego (`X`, `2`, `E`) | No cierran ni abren nada mientras la caja está activa; fuera de ella, `X` cierra |
| El teclado del teléfono | La ventana sube lo justo y vuelve |
| Un renacer | La tarjeta de invitar sale a los 7 s; al pulsarla se abre la invitación y la tarjeta se va |
| La primera bestia de quien vino invitado | `Second Chance` y su aviso |

Capturas, fuera del repositorio: `D:\desa-studio-trabajo\tanda1\capturas\i1\`.

**Sin probar, y dónde se podrá:** leer la configuración en vivo de verdad y recibir a un amigo invitado de verdad piden el juego
publicado; dar una insignia, que exista. El premio a quien invitó, entre dos servidores, solo está en las pruebas automáticas.

**Sin comprobar: el invitado que se va y vuelve por su cuenta.** Si sale antes de llevar a casa su primera bestia y entra otro día sin la
invitación, lo más probable es que no cobre nadie: quién lo invitó se lee de esa entrada (`ReferredByPlayerId`) y no se guarda, por I1-D06. La
documentación no dice si Roblox lo repite en las entradas siguientes. Se mira con el juego publicado y dos cuentas: entrar por la
invitación, salir sin entregar, volver a entrar desde la página del juego y entregar. Hasta entonces se acepta: no se pierde nada ganado.
