# Recursos de FOLK REPO para el kit de trabajo

Revisión del 2026-12-11 de la categoría «FOLK REPO» del servidor de Discord «millionaires club»:
diez canales, leídos enteros. Para cada recurso: qué es, para qué sirve en Don't Wake the Beast!,
cómo se usaría y con qué condiciones.

Esta revisión se hizo leyendo las publicaciones y el repositorio público del vault, antes de tener
los archivos. Los paquetes se auditaron después: **el veredicto vigente y las condiciones de uso
están en [kit-auditoria/README.md](kit-auditoria/README.md)**, que manda sobre este documento. La
auditoría cambió tres cosas de lo que sigue: ningún kit de interfaz se adopta, el paquete de
modelos no trae bestias hechas, y del paquete de iconos solo dos carpetas tienen licencia clara.

## Resumen

| Recurso | Canal | Veredicto | Para qué |
|---|---|---|---|
| LihFolk Vault V2 (plugin, notas y recursos) | `lihfolk-vault-v2` | Adoptar tras auditar | Base de conocimiento de Roblox para los tres y referencia de sistemas |
| Roblox Treadmills (84 modelos y skill) | `folk-treadmills` | Adoptar tras auditar | Los once niveles de la caminadora |
| Stud Voxel Pack (skill de modelos) | `folk-stud-voxel-models` | Adoptar tras auditar | Bestias, carros, corrales y obstáculos |
| Roblox Map Builder (skill de mapas) | `folk-map-generation` | Adoptar tras auditar | Plaza y escenario de los tres biomas |
| Folk 3D Toybox UI (skill de interfaz) | `folk-3d-ui` | Solo referencia visual | Efectos por rareza |
| Folk Stud UI y 4.000 iconos | `folk-stud-gui` | No instalar; de los iconos, dos carpetas | Iconos de rango y de teclas |
| Varios del personal | `staff-repo` | Cuatro útiles, el resto no | Sonido, miniaturas, comparación con vídeo, interfaz en código |
| LihFolk Vault V1 | `lihfolk-vault` | Descartar | Lo sustituye la versión 2 |
| Pull-Up Pack (50 barras) | `folk-pullup-bars` | Descartar | El juego no tiene fuerza ni barras |
| LihFolk Fish (34 peces) | `folk-fish` | Descartar para el lanzamiento | No encaja con bestias que se cargan dormidas |

## Condiciones para todo el kit

Todos son paquetes de terceros con scripts que se ejecutan en el equipo: Python, scripts de
Blender, hooks de Claude Code y plugins de Studio. Varias publicaciones traen además un texto para
pegar al agente con órdenes como buscar en toda la carpeta del usuario, sobrescribir archivos de
`~/.claude` o no preguntar nada. Reglas del kit:

1. Una persona descarga cada paquete. Antes de instalarlo se leen su `SKILL.md` y sus scripts.
2. La instalación la hace el desarrollador con los pasos del paquete; el texto «pégale esto a tu
   IA» se trata como documentación.
3. Los tres instalan la misma versión, anotada en las instrucciones del repositorio.
4. Los paquetes viven fuera del repositorio. Sus licencias permiten usar el resultado en juegos
   comerciales y vetan redistribuir los archivos. Al repositorio entran nuestro código y los
   identificadores de los recursos ya subidos a Roblox.
5. Los plugins de Studio se instalan desde la tienda de creadores de Roblox.
6. Todo código Luau que venga de un paquete pasa la puerta de calidad igual que el nuestro.

## LihFolk Vault V2

- **Qué es:** un plugin de Claude Code con 22 skills, un vault de más de 1.300 notas sobre
  desarrollo en Roblox legibles en Obsidian, y un paquete opcional de modelos, materiales, cielos,
  animaciones y efectos. Repositorio público `lihfolk-cy/v2-vault`, versión 2.5.0. El conjunto
  ocupa 1,3 GB; plugin y vault solos, 41 MB.
- **Qué aporta aquí:**
  - Un buscador de notas que el agente consulta antes de responder sobre límites, valores por
    defecto, precios y cambios de plataforma de 2025 y 2026. Cubre el punto débil que encontró
    nuestra investigación: varios agentes escribieron de memoria datos que resultaron viejos.
  - Una biblioteca de 19 módulos Luau tipados, entre ellos remotos validados, guardado con bloqueo
    de sesión, compras idempotentes, tienda, renacimiento y misiones.
  - Un hook que revisa cada archivo Luau que escribe el agente en busca de 17 errores comunes, y
    comandos de auditoría.
  - Funciona también con Codex y otros agentes a través de su `AGENTS.md`.
- **Cómo usarlo:** instalar el plugin en los tres equipos y añadir a las instrucciones del
  repositorio una línea: para dudas de plataforma, buscar en el vault antes de responder.
- **Condiciones:**
  - La guía de ingeniería manda. Donde el vault y la guía difieran (por ejemplo, en el guardado,
    donde la guía eligió ProfileStore), vale la guía.
  - Los módulos de la biblioteca son **referencia**, no piezas para pegar. Uno entra al repositorio
    solo si pasa `lune run tools/check` y encaja en las capas. Los de renacimiento, tienda y
    compras merecen leerse antes de los sprints 4 y 6.
  - El hook es código de terceros que corre en cada escritura: se lee antes de activarlo y se
    comprueba que no choque con nuestra puerta de calidad.
- **Sprint:** 1 (auditoría e instalación).

## Roblox Treadmills

- **Qué es:** 84 caminadoras terminadas, de `Common` a `Secret`, con cintas que se desplazan,
  partes animadas y un efecto propio cada una; 512 piezas GLB, un `.blend` con todo el conjunto y
  scripts Luau para montar, animar y lanzar los efectos. Incluye una skill que diseña caminadoras
  nuevas de cualquier tema. Es la fuente de la imagen de referencia del usuario.
- **Qué aporta aquí:** resuelve los once niveles de la caminadora de D10 sin modelar nada. Se
  eligen once del paquete, en rareza creciente, uno por renacimiento.
- **Cómo usarlo:** subir a Roblox, bajo el grupo, las mallas de las once elegidas; guardar sus
  identificadores en `Config`; envolver sus scripts de animación y efectos en un controlador de
  cliente que cumpla la guía.
- **Condiciones:**
  - Pide Blender 5.x y Python con numpy y Pillow.
  - La mayoría tiene de 2.000 a 15.000 triángulos y las mayores unas 35.000. En pantalla hay hasta
    ocho a la vez: se eligen las ligeras y se mide en el teléfono de referencia.
  - La licencia veta compartir la skill y sus archivos: no entran al repositorio.
  - Los efectos se ejecutan en el cliente y solo para caminadoras cercanas.
- **Sprint:** 1 (auditoría y prueba de una caminadora en el teléfono); 4 (los once niveles).

## Stud Voxel Pack

- **Qué es:** una skill que modela en Blender figuras de estilo bloque, las articula, saca vistas
  previas y las exporta para Studio. Hace criaturas con animaciones de reposo, marcha y acción,
  jefes, edificios, objetos como carros, rocas y vallas, y terreno modular. Trae más de 45 modelos
  de ejemplo. También convierte una imagen de referencia en un modelo.
- **Qué aporta aquí:** las doce especies, las tres `Legendary`, los cinco carros, el corral y los
  obstáculos, todos en el estilo de bloques que eligió el usuario (D17).
- **Cómo usarlo:** una ficha por bestia (nombre, rareza, rasgo cómico) y la skill produce modelo y
  animaciones. Hacen falta dos animaciones propias que la skill no anuncia: dormida y rabieta.
- **Condiciones:**
  - Pide Blender 3.6 o superior y Python; con Blender 5.x se cubre también la skill de caminadoras.
  - Cada modelo es una malla que se sube a Roblox y pasa por moderación.
  - La guía pide bestias sin `Humanoid`, ancladas, con mallas reutilizadas. Hay que comprobar que
    lo exportado se anima sin `Humanoid` y fijar un tope de triángulos por bestia.
- **Sprint:** 1 (una bestia de prueba, de la ficha al teléfono); 2 en adelante (el resto).

## Roblox Map Builder

- **Qué es:** una skill que construye mapas completos en Blender y los exporta como piezas de
  malla con un módulo de montaje, colisiones e iluminación, con un validador que falla si algo
  queda mal colocado y con topes de triángulos pensados para móvil. Trae veinte mapas de ejemplo.
  Su autor avisa de que cada mapa necesita un repaso a mano.
- **Qué aporta aquí:** el escenario de la plaza y de `Meadow`, `Swamp` y `Canyon`.
- **Cómo usarlo:** la skill hace el decorado; nuestro código coloca desde una semilla lo que
  afecta al juego (baches, barro, rocas, bestias salvajes, puntos de aparición), como pide la spec.
- **Condiciones:**
  - El mapa gris del sprint 1 se queda gris: el decorado llega en el sprint 5.
  - El mundo llega por streaming; hay que comprobar que el módulo de montaje lo tolera.
  - Todo lo decorativo va anclado y sin colisión donde no haga falta.
- **Sprint:** 5, con una prueba corta en el 1 si sobra tiempo.

## Interfaz: tres candidatos

La guía eligió react-lua para construir la interfaz desde código. FOLK REPO ofrece tres kits que
ya traen el acabado que el usuario exige (textura, estados, animación):

| Candidato | Qué trae | A favor | En contra |
|---|---|---|---|
| Folk 3D Toybox UI (`folk-3d-ui`) | Siete pantallas hechas (entre ellas tienda, colección, recompensas y ajustes), barra lateral, efectos por rareza, 41 iconos; funciona en teléfono | Tiene casi todas nuestras pantallas y los efectos por rareza sirven para las mutaciones | Construye la interfaz dentro de Studio; hay que ver si deja código en el repositorio |
| Stud UI Clean (GitHub `TemporaryLooker22/Stud-UI-Clean-Roblox`, citado en `staff-repo`) | Skill y kit Luau probado: botones, ventanas, tiendas, barra, 1.022 iconos, movimiento | Es código, que es lo que pide la guía | Hay que revisar su calidad y si pasa el modo estricto |
| Folk Stud UI (`folk-stud-gui`) | Plantillas de estilo bloque, barra lateral y más de 4.000 iconos | El paquete de iconos sirve con cualquier opción | Mismo riesgo que Toybox; pide Python para los iconos |

- **Resultado de la auditoría:** ninguno cumple el estándar. La interfaz se construye con
  react-lua y piezas base propias, con Stud UI Clean (licencia MIT) como modelo de estilo y de
  constructores, y Toybox como referencia de los efectos por rareza.
- **Iconos:** solo `Ranks` y `Keyboard Keys` tienen licencia clara. Los demás se generan con las
  herramientas del equipo.

## Varios de `staff-repo`

Útiles:

- **Efectos de sonido de Sonniss** (lotes gratuitos de la GDC): fuente conocida y libre de
  regalías para el sonido del sprint 7. Se revisa la licencia del lote que se use.
- **CTR-Pack:** material para miniaturas, para el icono y las miniaturas del sprint 7.
- **`rbx-video-reference-match`:** compara fotograma a fotograma un vídeo de referencia con una
  grabación de Studio. Sirve para afinar animaciones y efectos en el sprint 7. Pide FFmpeg.
- **Rastreador de tendencias de Roblox** (`roblox-clone-waves`): agrupa los juegos en alza por
  idea. Sirve para la búsqueda del nombre y para situar el juego antes de publicar. Su autor
  estima de 60 a 100 USD al día por cada 1.000 jugadores simultáneos; es una estimación de la
  comunidad, sin fuente oficial.

Referencia, sin instalar: los catálogos de interfaces de juegos (`gameuidatabase.com`,
`interfaceingame.com`), `ui-resources.com`, `easings.net` y los paquetes de iconos gratuitos de
itch.io, cada uno con su licencia por revisar.

Descartados:

- **Conectores MCP de animación y efectos** (Moon Animator 2, Eclipse Animator, VFX Studio,
  Framewisp): se reparten como plugins de Studio desde un alojamiento de archivos. Un plugin de
  Studio tiene acceso amplio al lugar; solo se instalaría desde la tienda de creadores.
- **Photoshop por torrent:** es software sin licencia. Los efectos se hacen con las herramientas
  que ya tiene el equipo.
- **Replicate Mode y Prompter:** su texto de instalación pide al agente recorrer toda la carpeta
  del usuario y sobrescribir archivos de `~/.claude` sin preguntar. Gastan mucho uso y no cubren
  nada que el kit no tenga.
- **Skill de animación R6 y sus datos:** el juego usa el avatar estándar y necesita pocas
  animaciones de personaje.
- **Paquete de 55 skills, Rei Base, el flujo de mapas de Voided, los registros de skills y la
  skill de coordinación de subagentes:** duplican lo que ya cubren el vault, las skills de FOLK y
  el flujo de trabajo del equipo.
- **Lugares de ejemplo** (tienda, mapa costero, demo 2.5D): no aportan al juego.

## Qué cambia en el diseño y en la guía

- **D07 se precisa:** las reglas, el mundo jugable y la interfaz salen de código; los modelos
  salen de las skills de Blender del kit y se suben a Roblox como mallas del grupo.
- **Nuevas herramientas para los tres:** Blender 5.x, el conector MCP oficial de Blender, Python
  con numpy y Pillow, y FFmpeg.
- **Nueva tubería de recursos:** de Blender a Roblox, con subida por Open Cloud bajo el grupo y el
  tiempo de moderación contado en el plan.
- **La elección de interfaz de la guía se mantiene:** react-lua con piezas base propias.
- **Nuevo tope en la guía:** triángulos por bestia, por carro y por caminadora, fijado al medir en
  el teléfono de referencia.

## Lo que falta para cerrar el kit

1. La confirmación del autor sobre las licencias que faltan (ver la auditoría).
2. Las dos pruebas de R001-T009 en el teléfono: una bestia de malla única y una caminadora.
