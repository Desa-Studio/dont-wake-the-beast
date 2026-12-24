# La noche del 23 al 24 de diciembre

Siete sesiones y una más jugando a otros juegos, sobre `noche-2026-12-24`. **20 de 23 tareas**; faltan T004 (dos jugadores), T016 (subida) y T023 (CI). `main` no se tocó. Evidencia criterio por criterio, con
lo que falta en cada uno: [acceptance-evidence.md](acceptance-evidence.md). Decisiones por aprobar: D07 a D24 en [decisions.md](decisions.md).

## Lo que hay en el juego

- **Once caminadoras,** cada una con su bestia, montadas y en marcha. Al renacer, la cámara enseña la nueva.
- **Cinco carretas** con ruedas, asa que se agarra con las manos y daño por partes.
- **Posturas** al entrenar, tirar, cargar, capturar y entregar, en R15 y R6.
- **Pantalla despejada:** de siete botones a tres en casa. `Pen`, `Upgrades`, `Rebirth` y `Biomes` son carteles con su círculo en el suelo.
- **Cuatro ventanas nuevas** y avisos cortos, de uno en uno.
- **Arreglos:** la línea del tutorial, `Calm` al frenar, el corral lleno y un atasco de la carreta en las juntas del suelo que hacía perder el viaje.

## Lo que espera al usuario

1. **Subir a Roblox tres modelos** ya construidos en `D:\desa-studio-trabajo`: las caminadoras 5, 9 y 10 (T016). La `Neon Cruiser` recortada ya se subió, con
   su permiso (T019). Studio rechaza esa ruta; hace falta permiso para copiarlos al repositorio, o compartir esa carpeta con el asistente.
2. **El repositorio de GitHub es público** y `treadgen/` tiene 15 funciones derivadas del kit FOLK. El push está parado; en GitHub sigue `de6a21c`, y la CI no
   ha corrido sobre lo nuevo.
3. **Validar los 24 hallazgos** de otros juegos: `desa-studio/docs/referencias-juegos-2026-12-24/hallazgos.md`. Nada está implementado.
4. **Balance:** la carreta 5 llena perdió sus tres viajes a `Volcano`, jugados con guion; la simulación dice que llega el 72 % de las veces.
5. **Diseño:** el jugador atraviesa su carreta al dar media vuelta (D31; propuesta: que se aparte sola); se puede entrenar con la carreta enganchada; con seis
   bestias en teléfono salen siete barras; la tecla `}` confunde y se propone `F` (cambia D121).
6. **Probar con personas:** dos jugadores a la vez (T004), un teléfono, una tableta y un mando de verdad.

## Restos sin dueño

- Mapa: una farola de `Meadow` en (-21, -142) tapa al jugador; queda una rendija a la vista en `Swamp`; la placa de cobro brilla mucho.
- Cuatro tirones del jugador, de menos de un stud, cerca de la plaza. Sin explicar.
- `mapgen/` y `creatures/` no se han comparado enteros con el kit.
- Linear: faltan R005-T010 a T023, por el tope del plan gratuito.
