# AQ · De dónde salen 3 MB (a medias)

Rama `w1-memoria`, desde `tanda-1`. Arreglo en `855afde5`. Pausada el 25-12 porque se apagaba el PC.

**Lo que se sabe**

- Los 6,7 y 9,9 MB se leyeron con `gcinfo()` desde `execute_luau`, que lee la memoria del asistente de Studio y no la del juego: allí no se ve el `_G` del
  cliente, y cargar `Config/Creatures` desde esa herramienta la sube 2,97 MB. En esta medida da 9,69 con `5b8cdbe7` y 9,67 con la quinta.
- El mismo robot en las dos copias: ocho corrales de 30, rondas de 30 s. `gcinfo` leído desde el cliente en cada fotograma; «vivo» es `GetScriptMemoryAsync`.

| Versión | Minuto | Mínimo / media / máximo de 30 s (MB) | Vivo (MB) | Posturas guardadas |
|---|---|---|---|---|
| `5b8cdbe7` | 1,5 a 2 | 23,4 a 24,0 / 31,3 / 42,0 | 22,97 | 4.809 a 5.056 |
| `5b8cdbe7` | 10 | 24,9 / 33,4 / 43,8 | 24,48 | 5.700 (6,0 MB) |
| `5b8cdbe7` | 20 | 26,9 / 34,9 / 44,4 | 25,58 | 5.738 (6,0 MB) |
| `f018c8ab` | 1,5 a 2 | 24,8 / 32,4 / 43,2 | 23,37 | 5.157 (5,4 MB) |

- `5b8cdbe7` deja de crecer hacia el minuto 11: mínimos de 26,1 a 27,7 hasta el 20. No es una fuga.
- Lo más grande es la reserva de `CreaturePose`. Tope con las 25 especies: 8.625 posturas y 84.561 posiciones, de las que 34.957 solo repetían la del padre.
  `855afde5` las comparte. `BeastView`, 260 pruebas en verde; tipos y arquitectura, limpios.
- Se crean unos 5 MB por segundo de memoria de usar y tirar, que el recolector limpia: de ahí el sube y baja de 20 MB.

**Falta:** la quinta a los 10 minutos; el arreglo a los 2, 10 y 20 y mirar a las bestias moverse; quién crea esos 5 MB por segundo; revisión y aviso.

**Para seguir:** `D:\desa-studio-trabajo\tanda1\w1\mem\`: `quinta.rbxl`, `arreglada.rbxl`, `basura.rbxl` (apunta lo que crea cada etiqueta) y `copia.py <ref> <nombre>`.
Se abren con `w1\abrir.py`; las líneas `MEM` salen en la consola y con `workspace.MemRead:Invoke()` en el cliente.
