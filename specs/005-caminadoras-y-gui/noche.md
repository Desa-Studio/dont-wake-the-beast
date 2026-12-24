# La noche del 23 al 24 de diciembre

Siete sesiones y una más jugando a otros juegos, sobre `noche-2026-12-24`. **Las 23 tareas, hechas**; todo está en `main` desde el 24 a mediodía, con la CI de GitHub en verde. Evidencia criterio por criterio, con
lo que falta en cada uno: [acceptance-evidence.md](acceptance-evidence.md). Decisiones por aprobar: D07 a D24 en [decisions.md](decisions.md).

## Lo que hay en el juego

- **Once caminadoras,** cada una con su bestia, montadas y en marcha. Al renacer, la cámara enseña la nueva.
- **Cinco carretas** con ruedas, asa que se agarra con las manos y daño por partes.
- **Posturas** al entrenar, tirar, cargar, capturar y entregar, en R15 y R6.
- **Pantalla despejada:** de siete botones a tres en casa. `Pen`, `Upgrades`, `Rebirth` y `Biomes` son carteles con su círculo en el suelo.
- **Cuatro ventanas nuevas** y avisos cortos, de uno en uno.
- **Arreglos:** la línea del tutorial, `Calm` al frenar, el corral lleno y un atasco de la carreta en las juntas del suelo que hacía perder el viaje.

## Lo que espera al usuario

1. **Resuelto el 24 a mediodía:** las caminadoras 5, 9 y 10, subidas y jugadas (T016); las posturas, vistas entre dos clientes (T004).
2. **Resuelto:** el repositorio sigue público (D25) y solo queda `main` (D26). Las demás ramas, los informes y las capturas de cada noche
   están en `D:\desa-studio-trabajo\archivo-2026-12-24`.
3. **Validar los 24 hallazgos** de otros juegos: `desa-studio/docs/referencias-juegos-2026-12-24/hallazgos.md`. Nada está implementado.
4. **Balance:** la carreta 5 llena perdió sus tres viajes a `Volcano`, jugados con guion; la simulación dice que llega el 72 % de las veces.
5. **Diseño:** el jugador atraviesa su carreta al dar media vuelta (D31; propuesta: que se aparte sola); se puede entrenar con la carreta enganchada; con seis
   bestias en teléfono salen siete barras; la tecla `}` confunde y se propone `F` (cambia D121).
6. **Probar con personas:** dos cuentas en un servidor publicado, un teléfono, una tableta y un mando de verdad.
7. **Fallo raro, arreglado el 2026-12-24:** abrir y cerrar una ventana en el mismo fotograma, mientras aún se movía, la dejaba en pantalla o
   encogida. Cancelar las animaciones antes de repetirlas, como se proponía, lo empeora (medido). Ahora cada movimiento crea las suyas.

## Restos sin dueño

- **Resueltos el 2026-12-24 (Q1-T1):** la farola de `Meadow` y las otras 31 del camino cuelgan ahora a lo largo de él, y la placa de cobro es de
  studs dorados, sin neón.
- **Explicados (Q1-T1):** los tirones cerca de la plaza son fotogramas de más de 67 ms: la simulación avanza como mucho cuatro pasos (1,07 studs) en
  cada uno. Andando con teclas, 646 fotogramas: ninguna corrección del servidor.
- **Se queda:** la rendija de `Swamp`. El colmillo cuelga del cráneo y no toca la mandíbula; cerrarla pide subir otra malla.
- `mapgen/` y `creatures/` no se han comparado enteros con el kit.
- Linear: faltan R005-T010 a T023, por el tope del plan gratuito.
