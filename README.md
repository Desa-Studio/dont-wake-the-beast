# Don't Wake the Beast!

Juego de Roblox de Desa Studio. Capturas bestias dormidas y las llevas a tu corral antes de que
despierten.

- Norma técnica: [docs/guia-de-ingenieria.md](docs/guia-de-ingenieria.md).
- Contrato del lanzamiento: [specs/001-lanzamiento/spec.md](specs/001-lanzamiento/spec.md).
- Plan y tareas: [specs/001-lanzamiento/plan.md](specs/001-lanzamiento/plan.md).

## Arranque

Hace falta [Rokit](https://github.com/rojo-rbx/rokit) 1.2 o posterior. Desde la raíz del repo:

```sh
rokit install    # las siete herramientas, en las versiones de rokit.toml
wally install    # Packages/ y DevPackages/, según wally.lock
rojo serve       # sirve default.project.json a Studio
```

`rojo serve test.project.json` sirve además `tests/` y los paquetes de desarrollo.

## Estructura

| Ruta | Qué hay |
|---|---|
| `src/shared` | Tipos, configuración, reglas puras e infraestructura |
| `src/server` | Punto de entrada del servidor, servicios y módulos transversales |
| `src/client` | Punto de entrada del cliente, controladores, estado e interfaz |
| `tests` | Espejo de `src`, con dobles, fixtures, balance y seguridad |
| `tools` | Scripts de Lune del repositorio |
| `vendor` | Código de terceros fijado a un commit |
| `specs` | Una carpeta por spec, con su plan, sus decisiones y sus pruebas técnicas |

`Packages/`, `DevPackages/`, `build/` y `sourcemap.json` se generan y quedan fuera de git.
