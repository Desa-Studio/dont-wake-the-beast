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
| AB-D07 | Los códigos de regalo los pone él | Automatizarlo haría pasar los códigos por el chat | — |

**Comprobado:** 34 pruebas nuevas en `tools/tests` contra un Roblox en memoria (136 en total, verdes): mirar no escribe nada, repetir no crea nada, un fallo a medias se termina en la
siguiente. Rompí el código de seis maneras y las pruebas lo vieron; una se escapaba, la segunda página de una lista, y ahora tiene la suya. Linter, tipos y arquitectura, limpios.

**No comprobado:** ninguna llamada de verdad. Las rutas salen de la definición oficial del 18 de diciembre, y varias están marcadas como experimentales: por eso el primer uso va en el juego
de pruebas. Tampoco el enlace de la clave, que pide entrar en la cuenta. La lista de dudas está en la guía de la herramienta.

**Queda para otra línea:** `Config/Shop.luau` guarda los números de un solo juego. Después de lanzar, cada publicación en pruebas obliga a cambiarlos y volver a ponerlos. Se arregla
guardándolos por universo, en `src/`.
