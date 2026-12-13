# Generador de criaturas

Genera criaturas vóxel de tacos para Roblox a partir de una ficha. El diseño está en
[specs/002-generador-de-criaturas/spec.md](../specs/002-generador-de-criaturas/spec.md) y el plan,
en [plan.md](../specs/002-generador-de-criaturas/plan.md).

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

## Carpetas

| Ruta | Qué hay |
|---|---|
| `gen/` | El generador |
| `tests/` | Sus pruebas |
| `assets/` | Recursos propios, como la textura de taco |
| `out/` | Versiones intermedias; fuera de git |
