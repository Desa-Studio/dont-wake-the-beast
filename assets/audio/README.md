# Sonidos del viaje

Audios gratuitos de la Creator Store de Roblox, o subidos por el equipo bajo el grupo Desa Studio.
Sus identificadores viven en `Assets.Sounds` de `src/client/UI/Assets.luau`, el único archivo del
juego que los nombra. `Controllers/Audio` los toca con la API de audio actual de Roblox: un
`AudioPlayer` por sonido, conectado con un `Wire` a un `AudioDeviceOutput`.

Mientras un identificador está vacío, ese sonido calla y `Audio` lo avisa una sola vez al
arrancar (`[Audio] the sound <nombre> has no asset id yet`).

| Sonido | Cuándo suena | Identificador | Nombre en la tienda | Creador |
|---|---|---|---|---|
| `Bump` | Cada tropiezo del jugador (bache, piedra, embestida, salto) | 3765689841 | Cartoon Bonk (0,7 s) | Phantomazing |
| `Tantrum` | Cada bestia cargada que escapa despierta | 9125475729 | Creature Vocal Spider Growl Belch Hiss Snarl (SFX) (1,4 s) | ProSoundEffects |
| `Unlock` | El jugador compra un bioma | 9040476898 | Early Bird - Hit1 (2,6 s) | APMOfficial |

## Cómo elegir uno

1. Buscar en la Creator Store con la herramienta `search_asset` del MCP de Roblox Studio
   (`assetType = Audio`, `priceFilter = free`, duración corta): para `Bump`, un golpe cómico de
   menos de 2 s; para `Tantrum`, una rabieta o un gruñido cómico de menos de 4 s.
2. Comprobar en Studio con `insert_asset` que suena y que no es de un creador con nombre de marca.
3. Anotar aquí el identificador, el nombre en la tienda y el creador, y ponerlo en
   `Assets.Sounds`.

Si ninguno sirve y hay que subir un audio propio, la subida la confirma el usuario en el chat
antes de hacerla.

## Estado

El 2026-12-13 (R001-T032) no había ningún Studio conectado al MCP mientras se hacía la tarea:
los dos identificadores quedan vacíos y el juego calla esos sonidos hasta que alguien los elija.

El 2026-12-13, después de R001-T032, se eligieron los dos con `search_asset` (gratis, cortos) y se
comprobó en Studio con `insert_asset` que cargan (`IsLoaded`, 0,73 s y 1,39 s).

El 2026-12-22 (R001-T065) se eligió `Unlock` igual: gratis, corto y sin subir nada; carga en Studio
(`IsReady`, 2,64 s) y suena al comprar `Swamp` en Play. Falta que una persona lo oiga y lo apruebe.
