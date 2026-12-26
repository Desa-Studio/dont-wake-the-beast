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

Una vez por máquina:

```sh
lune setup                             # tipos de Lune, para analizar tools/
git config core.hooksPath .githooks    # puerta rápida al commitear y completa al hacer push
```

## Puerta de calidad

```sh
lune run tools/check             # formato, linter, tipos, arquitectura, pruebas y construcción
lune run tools/check -- --fast   # solo formato y linter
```

Una tarea está terminada cuando `lune run tools/check` pasa completo. Se detiene en el primer paso
que falla y devuelve su código de salida.

- **Tipos.** `luau-lsp analyze` con el analizador nuevo, fijado en `.luau-analyze.json`. Las
  definiciones de Roblox están en `types/`, de la misma versión que `luau-lsp`; al subirla, la puerta
  falla y dice cómo traer las nuevas.
- **Pruebas.** `lune run tools/tests/arch.test` y `jest-roblox --backend studio-cli`, que abre
  Roblox Studio oculto: Studio tiene que estar instalado y con la sesión iniciada. `check` la corre
  en grupos de 70 archivos, cada uno en su Studio: entera no cabe en la memoria de uno solo. Para
  una sola prueba: `jest-roblox -t "<nombre>"`; para un archivo o una carpeta:
  `jest-roblox --testPathPattern <ruta>`, unos 20 s.
- **Otro backend.** `lune run tools/check -- --backend open-cloud` corre las pruebas por Open
  Cloud, como hace la integración continua.

## Publicación

```sh
lune run tools/publish -- staging             # construye y publica en el universo de pruebas
lune run tools/publish -- staging --dry-run   # construye y muestra el destino, sin subir nada
```

Cierra antes el lugar en Studio: con una sesión de edición abierta, Roblox acepta la subida y
después falla con «Server is busy».

Lee los identificadores de `docs/entorno.md` y la clave de la variable de entorno
`ROBLOX_OPEN_CLOUD_API_KEY`. `production` se rechaza mientras ese documento no tenga sus
identificadores. En GitHub, el flujo `publish` hace lo mismo a mano desde la pestaña Actions.

## Estructura

| Ruta | Qué hay |
|---|---|
| `src/shared` | Tipos, configuración, reglas puras e infraestructura |
| `src/server` | Punto de entrada del servidor, servicios y módulos transversales |
| `src/client` | Punto de entrada del cliente, controladores, estado e interfaz |
| `tests` | Espejo de `src`, con dobles, fixtures, balance y seguridad |
| `tools` | Scripts de Lune del repositorio |
| `vendor` | Código de terceros fijado a un commit |
| `types` | Definiciones de Roblox para el analizador, de `luau-lsp` (MIT) |
| `specs` | Una carpeta por spec, con su plan, sus decisiones y sus pruebas técnicas |

`Packages/`, `DevPackages/`, `build/`, `sourcemap.json`, `.cache/` y `.jest-roblox/` se generan y
quedan fuera de git.
