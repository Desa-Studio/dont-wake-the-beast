# 011 · AB El lanzamiento en un solo sí

Rama `ab-lanzamiento`, desde `tanda-1` (177d3349). La lista del usuario pasa de más de 30 pasos a diez, al principio de [lanzamiento.md](../../docs/lanzamiento.md). Lo demás lo hace
`tools/launch`, que sin `--apply` solo enseña: [lanzamiento-herramienta.md](../../docs/lanzamiento-herramienta.md).

**Nada creado, subido ni cambiado en Roblox.** El guion no ha hecho ninguna llamada: no existe todavía su clave.

| Id | Regla | Motivo | Deshacerla |
|---|---|---|---|
| AB-D01 | Lo que se crea sale de los documentos que el usuario aprobó, y si el juego dice otra cosa el guion se niega | Un pase con el precio equivocado no se puede borrar | — |
| AB-D02 | Antes de crear, busca por número y por nombre; con dos del mismo nombre, para | Roblox no borra pases, productos ni insignias | — |
| AB-D03 | Las insignias aceptan un coste de 0, cinco al día | Roblox rechaza la sexta en vez de cobrarla | `createBadge` en `tools/lib/LaunchCalls` |
| AB-D04 | Una clave aparte, de 30 días, que también publica en producción | Ahorra al usuario una segunda clave y el secreto de GitHub | Quitar `publish` de `PERMISSIONS` |
| AB-D05 | Hacer público el juego lo pulsa él, aunque hay una operación para ello | Decide quién entra | — |
| AB-D06 | En la portada de Roblox van cinco miniaturas: se queda fuera la de los biomas | Caben cinco, y esa no enseña ninguna bestia | `onHome` en `tools/lib/LaunchPlan` |
| AB-D07 | Ante la duda, el paso para y no escribe: respuesta rara, algo creado que no aparece, algo puesto a mano | Deshacerlo en Roblox es imposible o caro | `--replace`, para el icono y la portada; `--retry`, para una creación cortada |
| AB-D08 | Los códigos de regalo los pone él | Automatizarlo haría pasar los códigos por el chat | — |
| AB-D09 | Un solo ensayo de guardado en vez de cinco, leído con la clave de lanzamiento | El juego de hoy hace los diez cambios de una carga: por separado ya no se pueden hacer | Los protocolos viejos siguen en `trials/` |
| AB-D10 | `tools/publish` se niega si falta el ensayo de esa versión del perfil | Publicar primero lo estropea y no tiene arreglo | `--without-rehearsal` |
| AB-D11 | El perfil leído se queda en la carpeta `.git` común, que nunca se sube | Lleva los códigos de regalo que usó el jugador, y el repositorio es público | — |

**Comprobado:** 60 pruebas nuevas en `tools/tests` contra un Roblox en memoria (162 en total, verdes): mirar no escribe nada, repetir no crea nada, un fallo a medias se termina en la
siguiente. Rompí el código de seis maneras y las pruebas lo vieron; una se escapaba y ahora tiene la suya. Linter, tipos y arquitectura, limpios.

**Revisión con contexto limpio:** diez hallazgos, todos ciertos y corregidos, con su prueba en rojo antes. Los más serios: una respuesta vacía de Roblox contaba como «no hay nada» y pisaba lo
puesto a mano; un pase creado y aún sin listar se creaba otra vez; y el juego de pruebas habría recibido insignias que no se borran. De ahí salen `tools/launch-record.json` y el paso
`forget`, que yo daba por imposible.

En la segunda vuelta salieron tres más, también corregidos: `forget` podía pisar o publicar lo de otra persona; una creación cortada a medias podía repetirse; y una subida que Roblox olvida
bloqueaba el paso para siempre. En la tercera, nada que bloquee.

**El ensayo de guardado** (`tools/rehearse`): 20 pruebas, con los perfiles guardados de las versiones 1 y 10 y las reglas de verdad del juego. No ha leído Roblox todavía.

**No comprobado:** ninguna llamada de verdad. Las rutas salen de la definición oficial del 18 de diciembre, y varias están marcadas como experimentales: por eso el primer uso va en el juego
de pruebas. Tampoco el enlace de la clave, que pide entrar en la cuenta. La lista de dudas está en la guía de la herramienta.

**Los números de la tienda, por juego** (`R011-AB`, después del ensayo): cada artículo guarda `TestId` y `LiveId`, y `Rules/ShopIds` elige. En un archivo abierto en Studio sin publicar nada tiene
número: allí toda compra es de mentira, también cuando existan los productos. Ya no hay que cambiar números entre publicaciones. Con números inventados en la tienda, cinco pruebas del juego fallaban: habrían puesto la puerta en rojo el día de
crear los productos. Ahora no dependen de ellos.
