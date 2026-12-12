# 06 · Segunda pasada: lo que la primera auditoría no cubría

Hecha el 2026-12-12 sobre los paquetes de `kit-folk/`. Cierra los tres huecos que dejó la primera
pasada. Nada se ejecutó: los scripts se leyeron, y los binarios se analizaron leyendo sus bytes con
scripts propios. El detalle por grupo está en [detalle/](detalle/).

## Resultado

Ningún hallazgo crítico ni alto. Cuatro de severidad media, ninguno con efecto si se cumplen las
condiciones del [README](README.md).

| Hueco de la primera pasada | Qué se hizo | Resultado |
|---|---|---|
| Contenido de `treadmill_set.blend` | Se descomprimió en memoria y se recorrieron sus 74.216 bloques | Cero bloques de texto, que es donde Blender guarda los scripts incrustados; ninguna cadena sospechosa |
| Scripts revisados solo por patrones | 235 archivos y 68.812 líneas leídos enteros por once auditores | Sin red, sin datos ofuscados, sin acceso a credenciales, sin texto dirigido a agentes |
| Notas del vault | Escáner sobre las 1.333 notas y revisión de sus 644 coincidencias, una a una | Ninguna instrucción que desvíe a un agente; ningún secreto real |
| Paquete de recursos del vault | Inventario y análisis de sus 8.900 archivos | Solo imágenes, vídeos, modelos y datos |

## Archivos `.blend`

Los once del kit, analizados por su estructura (formato de Blender 5.2):

- `treadmill_set.blend` y `fxkit.blend`, de las caminadoras.
- Nueve esqueletos del vault, en `18 Rigs and Skeletons/`.

Los once tienen cero bloques de texto y ninguna cadena de importación de sistema, de red, de
`eval` o de `exec`. La única coincidencia, `subprocess`, es el nombre de un ajuste interno de
Blender sobre compilación de sombreadores.

**Límite:** el análisis busca scripts incrustados y cadenas sospechosas. Sigue valiendo la
condición de abrir todo `.blend` con la ejecución automática de scripts desactivada.

## Scripts, línea a línea

| Grupo | Archivos | Líneas | Mayor severidad |
|---|---|---|---|
| Constructor de mapas (seis grupos) | 129 | 39.916 | Baja |
| Modelos de bloques (dos grupos) | 41 | 10.742 | Media |
| Caminadoras | 35 | 5.375 | Media |
| Vault: scripts de Blender | 15 | 7.166 | Media, ya resuelta |
| Vault: herramientas y hook | 15 | 5.613 | Media, sin efecto aquí |

La cobertura se comprobó cruzando cada lista de archivos con la tabla del informe
correspondiente: los 235 archivos figuran como leídos enteros.

### Hallazgos de severidad media

1. **Modelos de bloques: 23 scripts de ejemplo añaden `~/.claude/skills/...` a la ruta de Python**
   cuando no encuentran los módulos dentro del paquete. Un archivo con el mismo nombre en esa
   carpeta se ejecutaría en lugar del auditado. Líneas en `detalle/modelos-1.md` y
   `detalle/modelos-2.md`. **Corregido el 2026-12-12 en la copia de `kit-folk/`.**
2. **Caminadoras: `scripts/forest_props.py`, línea 5, añade con prioridad máxima una carpeta fuera
   del paquete** (`../../scripts`). Hoy esa carpeta no existe. **Corregido el 2026-12-12 en la
   copia de `kit-folk/`:** la línea apunta a la carpeta del propio script.
3. **Vault: un script de ejemplo abre `R15_Blocky.blend`.** El riesgo señalado era que llevara
   scripts incrustados; el análisis de arriba muestra que no los lleva.
4. **Vault: el conversor de Figma copia el identificador de cada nodo, sin limpiar, a un
   comentario del Luau que genera.** Un archivo de Figma manipulado inyectaría código. El proyecto
   no usa Figma.

### Ediciones hechas en la copia

24 archivos, una línea en cada uno. Comprobado contra los zip originales: ninguna otra línea
cambió y los 24 siguen siendo Python válido (se analizó su sintaxis, sin ejecutarlos).

Quedan sin tocar dos respaldos que leen una **imagen** de `~/.claude/skills/...` si falta la del
paquete (`examples/brick/kraken_brick.py`, línea 14, y `scripts/brick_rig.py`, línea 126). Cargan
una textura, no código, y la del paquete existe.

### Hallazgos de severidad baja, repetidos

- Scripts de vista previa que evalúan como código el argumento que teclea el desarrollador.
- Scripts que cargan módulos desde la carpeta actual.
- Scripts de consola que toman el ejecutable de Blender o de Python de una variable de entorno.
- Generadores que copian valores de un JSON a Lua sin escaparlos.
- Scripts que restauran la configuración de fábrica de Blender y borran la escena abierta.

### El hook del vault

Leído entero, incluidas las 615 líneas de su motor y las 570 de la versión para PowerShell:

- Lee la ruta del archivo editado, el nombre de la herramienta y el texto nuevo. Abre solo ese
  archivo Luau y su tabla de reglas.
- Devuelve al agente mensajes fijos de la tabla, números de línea, la ruta y nombres de
  parámetros, limitados a identificadores válidos. No copia código, comentarios ni cadenas del
  archivo, así que un comentario no puede usarlo para pasar instrucciones al agente.
- No deshace ediciones. Ante un error devuelve el motivo como aviso.
- Sin red, sin procesos y sin escrituras.
- Un comentario `lihfolk-ignore` silencia sus avisos: la puerta de calidad del proyecto no
  depende de él.

## Notas del vault

1.333 notas, unos 2,6 millones de palabras, 62 secciones.

- **Instrucciones a agentes:** 328 coincidencias, todas prosa corriente o guía sobre cómo hacer
  trabajo de Roblox. Ninguna pide cambiar permisos, saltarse aprobaciones, ocultar acciones ni
  enviar archivos. Se leyeron enteras las 27 notas de entrada y de comportamiento de agentes.
- **Secretos:** 251 menciones, todas enseñanza de buen manejo. Ningún valor real.
- **Puertas traseras:** los dos `require` con identificador numérico están dentro de advertencias.
- **Bloques codificados:** ninguno.
- **Enlaces:** 60 dominios; los no oficiales son referencias. Ninguna llamada de red del código de
  ejemplo apunta a un servidor de terceros.
- **Obsidian:** un plugin propio de 2 KB que colorea el grafo, sin red ni acceso a archivos. Dos
  hojas de estilo cargan fuentes de Google al abrir el vault.

### Recetas del vault que el proyecto no copia

- **Cargar y ejecutar código desde un servidor local.** Cuatro notas enseñan a que Studio
  descargue código de `127.0.0.1:8765` y lo ejecute con `loadstring`, sin token ni comprobación.
  Las notas proponen hasta seis servidores locales; solo uno pide token.
- **Instalar Rokit en integración continua desde la rama principal.** Una nota descarga el
  instalador sin fijar versión y lo ejecuta directamente.
- **Ejemplos con valores por defecto inseguros:** un token `change-me` y una herramienta lanzada
  con `npx` sin versión.

### Exactitud

Comparado con los 16 datos de plataforma que el proyecto verificó en la documentación oficial:
13 coinciden, 1 está desfasado, 2 no se tratan y ninguno se contradice.

- **Desfasado:** TestEZ aparece como opción recomendada; está archivado desde 2024.
- **Notas que chocan entre sí:** la nota dedicada a Server Authority lo da como publicado; dos
  notas más antiguas de la sección de red lo llaman beta.
- **No trata:** `GetPassOwnershipAsync` y las pruebas gratuitas de pases; que la clave para
  publicar un lugar debe ser de usuario.

Diez límites numéricos que el vault etiqueta como documentación oficial quedan listados en
`detalle/notas-exactitud.md` para comprobarlos cuando hagan falta.

## Paquete de recursos del vault

8.900 archivos, 1,3 GB: 3.963 PNG, 1.958 JSON, 1.073 JPG, 828 MP4, 821 GLB, 9 RBXMX.

- Sin scripts, sin ejecutables y sin archivos `.blend`.
- Los 821 modelos no enlazan nada externo ni usan extensiones. El mayor tiene 2.480 triángulos y
  la mediana es de 1.168.
- Las nueve animaciones de Roblox contienen solo secuencias de fotogramas clave.
- Los JSON son fichas de datos de cada recurso, sin enlaces.

## Lo que sigue sin cubrir

- **El cuerpo completo de las notas.** Se escanearon todas y se leyeron enteras 27, más el
  contexto de cada coincidencia. No se leyeron los 2,6 millones de palabras.
- **Las afirmaciones del vault más allá de los 16 datos comparados.**
- **El comportamiento al ejecutar.** Nada se probó en Blender, en Studio ni en un teléfono; eso
  ocurre en R001-T009.
- **Imágenes y vídeos**, que no se abrieron uno por uno.
