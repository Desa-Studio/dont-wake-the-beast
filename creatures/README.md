# Generador de criaturas

Genera criaturas vóxel de tacos para Roblox a partir de una ficha. El diseño está en
[specs/002-generador-de-criaturas/spec.md](../specs/002-generador-de-criaturas/spec.md) y el plan,
en [plan.md](../specs/002-generador-de-criaturas/plan.md) y
[plan-s2.md](../specs/002-generador-de-criaturas/plan-s2.md).

## Qué hace falta

- Python 3.13 o posterior, con numpy y Pillow.
- Blender 4.2 o posterior. Se busca la versión más alta bajo
  `C:\Program Files\Blender Foundation`; la variable `BLENDER_EXE` apunta a otro `blender.exe`.

Blender se ejecuta siempre sin interfaz y con `--factory-startup`.

## Pruebas

```powershell
py -m unittest discover -s creatures/tests -t creatures -v
```

Las pruebas que usan Blender se saltan si Blender no está instalado.

## Órdenes

Se lanzan desde `creatures/`. El identificador es el nombre de la ficha, como `meadow_common`.

| Orden | Qué hace |
|---|---|
| `py -m gen check <id>` | Construye la criatura y lista lo que incumple. Con `--all`, además avisa de toda criatura aprobada que haya cambiado |
| `py -m gen silhouette <id>` | Lámina y vuelta completa en gris: la segunda puerta |
| `py -m gen preview <id>` | Lámina, vuelta, un GIF por animación y retrato, en color: la tercera puerta |
| `py -m gen export <id>` | El `.glb` que se sube a Roblox, en `out/<id>/upload/` |
| `py -m gen approve <id>` | Copia la última versión en color a `approved/<id>/` y guarda su identidad |
| `py -m gen luau <id>` | Escribe los módulos de `src/shared/Config/Creatures/` con los identificadores de `approved/<id>/assets.json` |

- Nada se pinta ni se exporta mientras `check` dé problemas.
- Cada lámina va a una carpeta nueva, `out/<id>/v01`, `v02`…, y la anterior queda al lado.

## La ficha

Un archivo TOML por criatura en `fichas/`, con medidas en studs. El origen está en el suelo, bajo
el centro del cuerpo; x va a la derecha de la criatura, y hacia arriba y z hacia atrás, así que el
frente es −z y su lado izquierdo es −x.

- **Materiales:** un color `main`; `light` y `shade` se calculan si no se dan. Con `glow = true`
  el material brilla y tiene un solo color. Como mucho 16 colores en total.
- **Huesos** (`[[bone]]`): nombre, padre y pivote. Con `mirror = true` se desdobla en izquierdo
  (`…L`, tal como está escrito) y derecho (`…R`). Con `glow = true` es una pieza que brilla.
  Hasta 9 huesos y 2 piezas que brillan. `joint` es el radio, en studs, de la rótula del hueso:
  la pieza lleva además los ladrillos ocultos a esa distancia de su pivote, y al girar enseña
  una bola y no un corte plano. Conviene que el pivote esté en el centro del hombro o del anca.
  `glow_level`, de 0 a 1, es cuánto brilla en el juego una pieza que brilla (a 0 no brilla y se
  dibuja como las demás): las vistas
  previas no lo enseñan, se elige mirándolo en Studio, y cambiarlo no pide subir el modelo otra
  vez ni deshace la aprobación.
- **Volúmenes** (`[[volume]]`): `ellipsoid`, `capsule` o `box`, con su hueso y su material. Se
  funden entre sí en `blend` studs. Un ladrillo es del último volumen de la ficha que lo
  contiene. Con `cut = true` el volumen quita ladrillos; con `paint = true` solo cambia el color.
- **Postura de dormir** (`sleep`): `curl`, `belly_up`, `head_on_paws` o `standing`.
  `[sleep_pose.<Hueso>]` con `rx`, `ry` y `rz` gira ese hueso a su manera al dormir (hasta 75°);
  el cuerpo se asienta entonces sobre el punto más bajo de la pose.

[fichas/meadow_common.toml](fichas/meadow_common.toml) sirve de ejemplo.

## Subir una criatura a Roblox

Solo después de su tercera puerta. La hace el agente con el MCP de Studio:

1. `py -m gen export <id>` y copiar el `.glb` a la carpeta de subida aprobada,
   `creatures/out/upload/` del checkout principal.
2. Con el lugar «DWTB Creature Lab» abierto en Studio, seguir la skill `rbx-import-asset`: subir
   el `.glb` como modelo con `creator.groupId = 592844336` y esperar a la moderación.
3. Insertar el modelo y leer el `MeshId` y el `TextureID` de cada pieza.
4. Guardarlos en `approved/<id>/assets.json`:
   `{"texture": "rbxassetid://…", "meshes": {"Body": "rbxassetid://…", …, "FarSleep": "…", "FarStand": "…"}}`.
5. `py -m gen luau <id>` y la puerta del juego, `lune run tools/check`.

## Carpetas

| Ruta | Qué hay |
|---|---|
| `gen/` | El generador |
| `tests/` | Sus pruebas |
| `assets/` | Recursos propios, como la textura de taco |
| `fichas/` | Una ficha por criatura |
| `approved/` | Lo aprobado por el usuario: lámina, GIF, retrato, identidad e identificadores |
| `out/` | Versiones intermedias; fuera de git |
