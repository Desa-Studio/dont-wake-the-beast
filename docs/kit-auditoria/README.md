# Auditoría del kit de recursos FOLK

Auditoría del 2026-12-11 de los paquetes descargados en `kit-folk/`. Se leyeron sus archivos; no se
ejecutó ninguno. Cada informe de esta carpeta dice qué se leyó entero, qué se revisó solo buscando
patrones de riesgo y qué quedó sin revisar.

## Veredicto

| Paquete | Veredicto | Uso en el juego | Informe |
|---|---|---|---|
| LihFolk Vault V2 (plugin 2.5.0) | Instalar con condiciones | Base de conocimiento de Roblox; sus módulos, como referencia | [01](01-vault-v2.md) |
| Roblox Treadmills | Instalar con condiciones | Los once niveles de la caminadora | [02](02-caminadoras.md) |
| Stud Voxel Pack | Instalar con condiciones | Bestias de una sola malla, carros y obstáculos | [03](03-modelos-de-bloques.md) |
| Roblox Map Builder | Instalar con condiciones | Decorado de la plaza y los biomas | [04](04-mapas.md) |
| Stud UI Clean | Base de la interfaz, portado a nuestro estándar (D44) | Piezas base de todas las pantallas | [05](05-interfaz.md) |
| Folk 3D Toybox UI | Solo como referencia visual | Efectos por rareza | [05](05-interfaz.md) |
| Folk Stud UI | No instalar | — | [05](05-interfaz.md) |
| FOLK Icon Pack | Solo las carpetas `Ranks` y `Keyboard Keys` | Iconos de rango y de teclas | [05](05-interfaz.md) |

En ningún paquete se encontró acceso a la red, lectura de credenciales, código ofuscado, puertas
traseras en Luau ni archivos ejecutables.

## Condiciones de uso

1. **Fuera del historial de git.** `kit-folk/` está en `.gitignore`: son más de 400 MB de
   binarios que no deben engordar el repositorio.
2. **Los tres usan la misma copia revisada,** la de `kit-folk/`. Así lo que se auditó es lo que
   se instala. El usuario tiene autorización del autor para compartir las skills (ver
   «Licencias»).
3. **Instalación a mano.** Los textos «pégale esto a tu IA» de las publicaciones y los `INSTALL.md`
   se leen como documentación; el desarrollador ejecuta los pasos.
4. **Versión fija.** El vault se queda en la 2.5.0 revisada. Una versión nueva se revisa antes de
   instalarla.
5. **Blender con `--factory-startup` y desde una carpeta de trabajo fuera del repositorio.**
   Varios scripts añaden a la ruta de Python la carpeta actual o `~/.claude/skills`; el de mapas
   evalúa como código los argumentos que recibe.
6. **Los archivos `.blend` de terceros se abren con la ejecución automática de scripts
   desactivada.** `treadmill_set.blend` viene comprimido y su contenido no se pudo inspeccionar.
7. **Las subidas a Roblox las decide una persona.** El complemento de Blender que sube
   directamente y el MCP de Studio usan una cuenta con sesión iniciada.
8. **El Luau de terceros es referencia.** Lo que entra a `src/` se reescribe en `--!strict` y pasa
   `lune run tools/check`.
9. **Antes de ejecutar un script de un paquete, se lee.** La mayoría se revisó por patrones, no
   línea a línea.

## Licencias

- **Autorización del autor.** El usuario informó el 2026-12-11 de que el estudio tiene
  autorización para compartir las skills: son aportes abiertos a la comunidad y sus archivos de
  licencia son una formalidad. Con eso quedan cubiertos el uso en equipo de caminadoras y mapas, el
  uso comercial del paquete de modelos y de Toybox, que no traen archivo de licencia, y la subida
  a Roblox de las 84 caminadoras ya hechas. Los textos de licencia de caminadoras y mapas piden
  permiso «por escrito»: conviene guardar el mensaje donde se dio.
- **Cuatro carpetas del paquete de iconos** (monedas y objetos, huevos, emojis, menú y controles)
  no traen licencia y parecen recopiladas de otras fuentes, así que el permiso del autor de las
  skills no las cubre. No se usan hasta conocer su origen.

## Qué significa para el juego

- **Interfaz.** Ningún kit cumple el estándar tal cual: de 35 archivos Luau, uno usa modo
  estricto, y ninguno maneja el foco con mando. Por decisión del usuario (D44), las piezas base
  son un porte de Stud UI Clean, que tiene licencia MIT, trae proyecto de Rojo y cubre la barra de
  juego, mejoras, renacimiento, colección y tienda. No se usa react-lua. El kit no incluye los
  archivos de sus texturas, solo identificadores de la cuenta de su autor: se crean copias propias
  y se suben bajo el grupo.
- **Bestias.** El paquete de modelos no trae ninguna bestia hecha. Su método animado construye cada
  criatura con decenas de piezas (66 en el ejemplo) y las escala en cada fotograma, caro para
  móvil. Se usa el método de malla única y la animación se hace en el cliente moviendo la malla
  entera: respiración, sacudida y saltos. La prueba de R001-T009 lo confirma en el teléfono.
- **Caminadoras.** Once elegidas por peso, de 1.174 a 10.892 triángulos: Boxcar, IronGym, Barn,
  Arcade, Burger, Pirate, Summer, Volcano, Shark, Soulforge y Prism. La cinta del paquete empuja
  físicamente al jugador desde el cliente; en este juego queda solo visual. Sus atlas son de
  1.024 px y se reducen a 512.
- **Mapas.** La disposición se describe en código, así que tres biomas en línea y ocho corrales
  fijos son expresables, y los marcadores de juego se exportan como datos. El Luau que genera no
  tolera el streaming ni usa modo estricto, y su presupuesto por defecto es de 450.000 triángulos:
  hay que bajarlo y reescribir el módulo de montaje. Trae un ejemplo de bloques con caminadoras y
  una pradera en una tira de zonas, muy cercano al nuestro.
- **Sistemas del vault.** Recibos de compra y renacimiento sirven de referencia para los sprints 4
  y 6. Su guardado es propio; el juego usa ProfileStore.

## Lo que la auditoría no cubre

- Las 1.300 notas del vault y su paquete de recursos de 1,3 GB, que no se extrajeron.
- El contenido de `treadmill_set.blend`.
- La mayoría de los scripts de Python, revisados por búsqueda de patrones.
- Ninguna prueba en Studio, en Blender ni en un teléfono.
