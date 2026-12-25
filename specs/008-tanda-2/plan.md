# 008 · Plan

**Meta:** las nueve líneas entregadas, y en `main` lo que el usuario apruebe y pase las pruebas. [Contrato](spec.md) · [tareas](tasks.json) ·
[decisiones](decisions.md) · [evidencia](acceptance-evidence.md).

## Reparto

Cada línea la hizo una sesión de la tanda 1, en su rama y su worktree: T4 B5, T6 J3, T7 X1, T8 V1, T9 L1, T10 W1, T11 A1, T12 G1 y T13 J4. Solo el
orquestador escribe en `tanda-1`. Studio y Blender, por turnos.

## Orden de unión

T4, T10, T12, T13, T6 y T9; con el «Todo» del usuario, el texto de T6, T8 y T11; y después los temblores de T10, T7, el tope de los temblores y las
caras corregidas.

## Linear

**Sin subir.** El espacio de Linear está en su límite de issues. No se intentó ni se creó el hito `008·S1 Tanda 2`. Quedan por subir R008-T004 y
T006 a T013 (todas en Done, sin asignar).

| Hito | Identificador |
|---|---|
| `008·S1 Tanda 2` | pendiente |

## Fichas

### R008-T004 · T4 · Qué bestias se confunden de lejos

- **Línea:** T4, hecha por B5 · **Estado:** done · **Depende de:** —
- **Detalle:** [t4-siluetas.md](t4-siluetas.md)
- **Archivos:** `specs/008-tanda-2/t4-siluetas.md`
- **Uniones:** `e6cea30b`
- **Aceptación:** Siluetas de las 25 medidas y las parejas más parecidas listadas, sin cambiar ninguna ficha; Lámina enseñada al usuario.
- **Sin comprobar o pendiente:** De noche, con niebla y dentro del juego. Las dos propuestas de retoque no se hicieron.

### R008-T006 · T6 · El primer minuto de un jugador nuevo

- **Línea:** T6, hecha por J3 · **Estado:** done · **Depende de:** —
- **Detalle:** [t6-primer-minuto.md](t6-primer-minuto.md)
- **Archivos:** `src/client/UI/`, `src/client/Controllers/Carry/`, `src/server/CrossCutting/Tutorial.luau`, `src/shared/Config/Tutorial.luau`
- **Uniones:** `7e5285ee`, `688b5fce`, `5322cafc`
- **Aceptación:** Los criterios 1 a 5 de t6-primer-minuto.md; El texto nuevo entra solo con el sí del usuario.
- **Sin comprobar o pendiente:** La carga en un teléfono de verdad. En la fiesta, la bestia sale sin su cara nueva: lo lleva la spec 009.

### R008-T007 · T7 · Cinco jugadores falsos

- **Línea:** T7, hecha por X1 · **Estado:** done · **Depende de:** —
- **Detalle:** [t7-jugadores.md](t7-jugadores.md)
- **Archivos:** `tests/playtest/`
- **Uniones:** `530c8123`
- **Aceptación:** Cinco personajes contra el servidor de las pruebas, con semilla fija; Fallos, atascos y sobras comprobados, solos y los cinco a la vez.
- **Sin comprobar o pendiente:** Con el motor de verdad y varios clientes. El ritmo con el servidor lleno lo decide el usuario.

### R008-T008 · T8 · Luz de día para caras lisas

- **Línea:** T8, hecha por V1 · **Estado:** done · **Depende de:** —
- **Detalle:** [t8-luz.md](t8-luz.md)
- **Archivos:** `src/shared/Config/Ambience.luau`, `default.project.json`, `tests/shared/Config/Ambience.spec.luau`
- **Uniones:** `1b38fb67`
- **Aceptación:** La proporción entre sol y sombra y el color de la sombra, medidos en Studio antes y después; La noche, la Luna Dorada, el Gigante y los climas conservan sus números; Entra solo con el sí del usuario.
- **Sin comprobar o pendiente:** Un teléfono de verdad; ver en movimiento un clima y el Gigante sobre el día nuevo.

### R008-T009 · T9 · Iconos de la interfaz

- **Línea:** T9, hecha por L1 · **Estado:** done · **Depende de:** —
- **Detalle:** [t9-iconos.md](t9-iconos.md)
- **Archivos:** `assets/ui/iconos/`, `assets/ui/vector/`, `src/client/UI/Assets.luau`
- **Uniones:** `5b95a18f`
- **Aceptación:** El usuario elige el estilo de los tres primeros; 49 iconos subidos en privado y puestos en el juego; Una prueba comprueba que todo nombre tiene su imagen.
- **Sin comprobar o pendiente:** Que las imágenes privadas carguen en un juego publicado; algunos iconos no se vieron en su sitio.

### R008-T010 · T10 · Sonido: el encargo y los arreglos

- **Línea:** T10, hecha por W1 · **Estado:** done · **Depende de:** —
- **Detalle:** [t10-sonido.md](t10-sonido.md)
- **Archivos:** `docs/sonidos.md`, `src/client/UI/Hud/`
- **Uniones:** `b37dc7af`, `1045583b`, `7c1e3555`
- **Aceptación:** El encargo para quien hace los sonidos, con medidas y prioridad; Los avisos tapados esperan su turno y el «no» suena en todas partes; Los temblores se enseñan al usuario.
- **Sin comprobar o pendiente:** Que una persona escuche los sonidos; los temblores no se han mirado en teléfono.

### R008-T011 · T11 · Caras de calma a furia

- **Línea:** T11, hecha por A1 · **Estado:** done · **Depende de:** —
- **Detalle:** [t11-caras.md](t11-caras.md)
- **Archivos:** `creatures/gen/faces.py`, `src/shared/Config/Faces.luau`, `src/shared/Config/Expressions.luau`, `src/shared/Rules/ExpressionRules.luau`, `src/client/Controllers/BeastView/`
- **Uniones:** `5b12445f`, `7bc2b825`, `027b13f4`
- **Aceptación:** Cuatro caras para las 25 bestias, sin tocar las mallas aprobadas ni subir nada; El coste por fotograma medido en Studio; Entran solo con el sí del usuario.
- **Sin comprobar o pendiente:** Teléfono; las 60 mutaciones; el colmillo del Snorehorn le toca el ojo.

### R008-T012 · T12 · Un Gigante con tacos en relieve

- **Línea:** T12, hecha por G1 · **Estado:** done · **Depende de:** —
- **Detalle:** [t12-gigante-tacos.md](t12-gigante-tacos.md)
- **Archivos:** `specs/008-tanda-2/t12-gigante-tacos.md`
- **Uniones:** `ca987f2f`
- **Aceptación:** Lámina con las dos versiones frente a la de hoy y su coste en triángulos; No se cambia nada en src/ ni se sube nada.
- **Sin comprobar o pendiente:** Fotogramas por segundo y teléfonos.

### R008-T013 · T13 · Ventanas y avisos que se pisan

- **Línea:** T13, hecha por J4 · **Estado:** done · **Depende de:** —
- **Detalle:** [t13-ventanas.md](t13-ventanas.md)
- **Archivos:** `tests/client/`, `assets/page/locale/game.csv`, `src/client/UI/`
- **Uniones:** `0391e813`
- **Aceptación:** Nada se pisa ni se queda ilegible en 640 × 360 y en los tres idiomas; Reglas nuevas de solapes, textos fuera de pantalla y contraste en las pruebas.
- **Sin comprobar o pendiente:** Un teléfono de verdad; la traducción en Roblox; que alguien lea el portugués.
