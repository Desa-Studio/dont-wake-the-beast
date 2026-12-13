# Evidencia de aceptación · 002-generador-de-criaturas

Una entrada por hito. Cada afirmación lleva la salida real o dice que falta.

## S1 · Pruebas de base

Cierre redactado el 2026-12-13 sobre la rama `r002-s1-pruebas`. Salida del hito según `tasks.md`:
Blender corre en este equipo; un modelo de prueba llega a Roblox y se anima desde el cliente;
presupuesto fijado con medidas.

| Salida | Estado |
| --- | --- |
| Blender corre en este equipo | Hecho (R002-T002): Blender 5.2 sin interfaz dibuja con EEVEE; `gen.blender.run` lo lanza y lo vigila |
| Un modelo de prueba llega a Roblox | Hecho (R002-T003 y R002-T004): recurso `78291615357014`, siete piezas con su nombre, tamaño, color y tacos. Detalle en el [ensayo P2](trials/P2-camino-a-roblox.md) |
| Se anima desde el cliente | Hecho (R002-T005): 120 copias, 600 piezas movidas con `BulkMoveTo`, 1,20 ms por fotograma en el PC |
| Presupuesto fijado con medidas | **A medias.** Medido: las llamadas de dibujo no crecen con las copias (9 con 720 piezas). No medido: el límite de piezas y triángulos, ni nada en un teléfono. Los topes de D67 son de partida y se confirman en S2 |

### Pruebas

`py -m unittest discover -s creatures/tests -t creatures`, el 2026-12-13:

```
Ran 27 tests in 28.870s

OK
```

### Revisión

Una revisión con contexto limpio de `main...r002-s1-pruebas`: ningún hallazgo crítico y cuatro
importantes, corregidos en `c7d1236`:

- Pruebas de geometría que fallan si la malla queda del revés, descolocada o con huecos.
- Prueba de la conversión de ejes completa al exportar.
- Un run de Blender que acaba bien sin escribir su archivo ahora falla, y el plazo agotado tiene
  su prueba.
- D66, D67 y D72 reescritas para decir solo lo medido.

Hallazgos menores sin corregir:

- Una variable `BLENDER_EXE` que apunta a un archivo que no existe se ignora sin avisar.
- La salida y los errores de Blender se juntan y pueden perder el orden.
- `probe.py` no limpia el `.npz` ni la imagen si Blender falla.
- Un índice de color o de hueso fuera de rango da un error sin contexto. Lo cubre R002-T008.
- `Mesh.normals` no se usa al exportar; los vértices no se sueldan.

### Pendiente

- Repetir la medición en un teléfono real.
- Aclarar si `MeshPart.Color` actúa sobre una pieza con textura (D72).
- Comprobar que el juego de pruebas, que es de usuario, carga mallas del grupo (D71).
