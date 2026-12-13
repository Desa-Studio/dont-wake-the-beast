# Ensayo P2 · El camino a Roblox

Prueba P2 de la [spec 002](../spec.md): un modelo de prueba de piezas rígidas llega a Roblox, se
anima desde el cliente y se mide. Tareas R002-T004 y R002-T005 del [plan](../plan.md).

## Estado

**Detenido en el paso 1 de R002-T004 el 2026-12-13**: faltan permisos que solo el usuario puede dar.

## Lo que se va a subir

`probe.glb`, generado con `py -m gen.probe` (R002-T003): 23 KB, siete mallas.

| Malla | Triángulos | Tamaño esperado en studs |
|---|---|---|
| `Body` | 12 | 3 × 2 × 4 |
| `Head` | 20 | 2 × 2 × 2 |
| `LegFL`, `LegFR`, `LegBL`, `LegBR` | 12 cada una | 1 × 1,5 × 1 |
| `Whole` (el modelo entero en una pieza) | 76 | 3 × 3,5 × 6 |

Un material, con la textura de taco (`stud_512.png`, incrustada) multiplicada por el color de los
vértices. Rasgo para comprobar la orientación: la nariz amarilla está en la cara delantera de la
cabeza, en −z, y la cabeza va delante del cuerpo.

## Paso 1 · Permisos (R002-T004)

La skill `rbx-import-asset` del MCP de Studio sube el archivo con la herramienta de Open Cloud del
MCP. La comprobación de permisos del 2026-12-13, en la copia `p2.rbxl`, dio:

- `asset:read`: no concedido («Scope 'asset:read' has not been granted»).
- `asset:write`: no concedido («Scope 'asset:write' has not been granted»).
- Carpeta de subida aprobada: no se puede comprobar desde aquí; hay que aprobar una.

Lo que tiene que hacer el usuario, en Studio, en los ajustes del Assistant, «MCP Permissions»:

1. En «Publish & manage assets», activar `asset:write` y `asset:read`.
2. Aprobar como carpeta de subida
   `C:\Users\xkodi\desa-studio\dont-wake-the-beast\creatures\out\upload`.

No se buscó otro camino para subir el archivo.

## Pasos siguientes

Pendientes: subida, llegada a Studio, comprobaciones y medición.
