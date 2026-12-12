# Prueba técnica D39 · Publicar por Open Cloud en un universo del grupo, con una clave de usuario

- **Tarea:** R001-T006 · **Fecha:** 2026-12-12 · **Universo de pruebas:** `10785900567` · **Lugar:** `139512560352785`
- **Pasa si:** la versión aparece publicada en el universo de pruebas del grupo.
- **Resultado:** pasa, al tercer intento. La versión 4 quedó publicada con
  `lune run tools/publish -- staging`.

## Qué se corrió

La clave la generó el usuario con su cuenta (`dwtb-staging`) y vive en la variable de entorno
`ROBLOX_OPEN_CLOUD_API_KEY` de su terminal. Los tres intentos son suyos; la salida es la real.

### Intento 1: endpoint antiguo

`POST /universes/v1/{universo}/places/{lugar}/versions?versionType=Published`, con el permiso
`universe-places:write`:

```text
target: staging, universe 10785900567, place 139512560352785
publish: publish failed with HTTP 400: the place file is not a valid .rbxl. Server said: {"code":"InvalidRequest","message":"Save failed. Server is busy and unable to process your upload request. Please try again in a couple minutes."}
```

La clave fue aceptada (no hubo 401 ni 403). La frase «the place file is not a valid .rbxl» era una
suposición del script, y era falsa: se quitó.

### Intento 2: API de Assets, con el lugar abierto en Studio

La guía de Roblox «Usage guide for place publishing», actualizada el 2026-12-11, publica por la API
de Assets: `PATCH /assets/v1/assets/{lugar}` en `multipart/form-data`, con el campo
`request={"assetId": …, "assetType": "Place", "published": true}` y el archivo en `fileContent`.
Devuelve una operación que se consulta en `GET /assets/v1/operations/{id}` hasta que `done` es
`true`. Pide el permiso `universe:publish` en una clave de usuario; se añadió a la clave.

```text
target: staging, universe 10785900567, place 139512560352785
publish: Save failed. Server is busy and unable to process your upload request. Please try again in a couple minutes.
```

Esta vez Roblox aceptó la subida y el error vino de la operación, al procesar el archivo. El lugar
estaba abierto en Studio.

### Intento 3: API de Assets, con el lugar cerrado en Studio

Se cerró el lugar en Studio, se esperó un minuto y se repitió el mismo comando, sin tocar nada más:

```text
$ rojo build default.project.json -o build/publish.rbxl
Building project 'dont-wake-the-beast'
Built project to publish.rbxl
target: staging, universe 10785900567, place 139512560352785
publish: version 4 of place 139512560352785 is live in staging
```

## Versión antes y después

Historial del lugar en el Creator Dashboard, leído después del intento 3:

| Versión | Fecha | Publicada | Origen |
|---|---|---|---|
| 4 | 2026-12-12 11:57 | Sí | `tools/publish`, intento 3 |
| 3 | 2026-12-12 11:42 | No | Guardado de Studio |
| 2 | 2026-12-12 11:38 | No | Guardado de Studio |
| 1 | 2026-12-12 11:38 | No | Creación de la experiencia desde Studio |

Antes: versión 3. Después: versión 4, con la marca de publicada. Los intentos 1 y 2 no crearon
versión.

## Lo que se aprende

1. **El procedimiento vigente es el de la API de Assets**, asíncrono, con `universe:publish`. El
   permiso `universe-places:write` solo sirve para guardar una versión sin publicarla.
2. **Un lugar abierto en Studio bloquea la publicación.** La operación falla con «Server is busy»
   aunque la subida se acepte. Con el lugar cerrado, el mismo comando pasa. Un solo caso lo apoya:
   se cambió una sola cosa entre el intento 2 y el 3. `tools/publish` añade ahora ese aviso cuando
   el servidor responde así.
3. **La clave de usuario publica en un universo del grupo.** No hizo falta publicar a mano.
4. **Crear la experiencia no se puede automatizar del todo.** El primer guardado de un lugar nuevo
   pasa por el diálogo de Studio; lo hizo el usuario.

## Decisión que se anota al cierre (D39)

Se publica con `lune run tools/publish -- <staging|production>`, por la API de Assets y con una
clave de usuario limitada a la experiencia. Antes de publicar se cierra el lugar en Studio. La
publicación manual desde Studio queda como reserva.

## Lo que queda abierto

- El flujo `publish` de GitHub no se ha ejecutado: su archivo aún no está en `main` y el secreto
  del entorno `staging` está sin guardar.
- No se ha comprobado qué pasa si otro desarrollador tiene el lugar abierto en ese momento, ni si
  una sesión de pruebas con jugadores bloquea igual.
