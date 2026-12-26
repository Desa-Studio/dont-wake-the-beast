# Sonidos del juego

El encargo para quien los hace, por prioridad y con lo que falta, está en [docs/sonidos.md](../../docs/sonidos.md).

Audios gratuitos de la Creator Store de Roblox. Según D102 son de la cuenta `Roblox` o de sus socios
con licencia (`ProSoundEffects`, `APMOfficial`); `Bump` es la excepción que D102 admite: el juego ya
lo usaba. No se ha subido ninguno.

- Los identificadores viven en `Assets.Sounds` de `src/client/UI/Assets.luau`, el único archivo del
  juego que los nombra.
- El volumen, el grupo y la espera de cada uno viven en `src/shared/Config/Sounds.luau`, con una fila
  por identificador.
- `Controllers/Audio` los toca con la API de audio actual de Roblox: un `AudioPlayer` por sonido, un
  `Wire` al `AudioFader` de su grupo (`Music` o `Effects`) y, tras un `AudioLimiter` común, al único
  `AudioDeviceOutput`.
  `Controllers/Audio/Cues` dice cuándo suena cada uno.

Mientras un identificador está vacío, ese sonido calla y `Audio` lo avisa una sola vez al
arrancar (`[Audio] the sound <nombre> has no asset id yet`). Hoy no hay ninguno vacío.

| Sonido | Cuándo suena | Identificador | Nombre en la tienda | Creador | Dura |
|---|---|---|---|---|---|
| `Snore` (bucle) | La bestia dormida más cercana, a menos de 40 studs; más fuerte cuanto más cerca | 9114663565 | Gross Snoring Cu Breathing Inhale Exhale 2 (SFX) | ProSoundEffects | 5,6 s |
| `Restless` | Una bestia cargada pasa de dormida a inquieta | 9125596077 | Growls Tiny Creature Cartoon Various Version (SFX) | ProSoundEffects | 0,9 s |
| `Bump` | Cada tropiezo del jugador (bache, piedra, embestida, salto) | 3765689841 | Cartoon Bonk | Phantomazing | 0,7 s |
| `Tantrum` | Una bestia cargada escapa despierta: la del jugador, o una cerca de la cámara | 9125475729 | Creature Vocal Spider Growl Belch Hiss Snarl (SFX) | ProSoundEffects | 1,4 s |
| `Capture` | El jugador captura una bestia, o revienta una burbuja de la caminadora | 15675055424 | Roblox_UI_Cute_Pop | Roblox | 2,7 s (se oyen 0,2) |
| `Deliver` | La bestia entra en el corral | 9040173538 | Teeny Tiny (sting) | APMOfficial | 2,9 s (se oyen 1,3) |
| `Coins` | El jugador cobra en su placa, o vende en la puerta; una vez por visita | 127645268874265 | CoinTransfer_01 | Roblox | 1,7 s (se oyen 0,4) |
| `CartOut` | El carro sale | 9116537308 | Metal Cart 1 (SFX) | ProSoundEffects | 2,6 s (empieza a los 0,4) |
| `CartPark` | El carro queda aparcado | 9113769181 | Chair Drop 2 (SFX) | ProSoundEffects | 1,3 s |
| `CageLow` | A la jaula le queda menos del 30 %; una vez por viaje | 9120826936 | Wood Cracks Multiple Variations 4 (SFX) | ProSoundEffects | 1,1 s |
| `CartBreak` | El carro se rompe | 9120957493 | Wood Roof Crash 3 (SFX) | ProSoundEffects | 0,9 s |
| `Treadmill` (bucle) | Mientras el jugador entrena | 9126137119 | Toy Projector Small Ratchety Plastic Motor T (SFX) | ProSoundEffects | 6,6 s |
| `Upgrade` | Sube una mejora | 9116421639 | Magic Transformation 8 (SFX) | ProSoundEffects | 1,5 s (se oyen 0,3) |
| `Rebirth` | El jugador renace | 1839894584 | Go for Gold (d) | APMOfficial | 4,9 s (se oyen 3,2) |
| `Purchase` | Llega una compra | 17208380755 | Roblox GUI - Purchase | Roblox | 0,9 s |
| `Rescue` | La segunda oportunidad salva la carga | 1839997962 | Right Answer | APMOfficial | 5,1 s (se oyen 1,7) |
| `Reward` | El jugador cobra el premio de una colección | 9048777613 | Enchanted Butterflies - Hit2 | APMOfficial | 3,1 s (se oye 1) |
| `Legendary` | Sale el aviso de una `Legendary` | 1841173394 | Magical (a) | APMOfficial | 5,6 s (se oyen 2,5) |
| `Unlock` | El jugador compra un bioma | 9040476898 | Early Bird - Hit1 | APMOfficial | 2,6 s |
| `Click` | El jugador pulsa un botón | 15675032796 | Roblox_UI_Small_Click | Roblox | 0,1 s |
| `Refused` | El juego dice que no a algo | 15675062723 | Roblox_UI_Whistle_Low | Roblox | 0,3 s |
| `Music` (bucle) | Siempre | 9040170935 | Play in the Garden (b) | APMOfficial | 132 s |

## Volumen y ganancia

Las grabaciones no vienen igual de fuertes: entre la más floja y la más fuerte hay unos 20 dB. Por eso
cada fila de `Config/Sounds` tiene dos números, y suena a su producto:

- `Volume`: cuánto importa el sonido en el juego. Es el de la ficha de R001-T091.
- `Gain`: lo que iguala esa grabación con las demás.

`Gain` se midió con `AudioPlayer:GetWaveformAsync` en un Studio local: lleva los 0,2 s más fuertes de
cada audio a un nivel parecido, sin que el pico sature. Es una medida, no un oído: si algo suena
fuerte o flojo, se toca `Gain`. Al cambiar un identificador hay que medir otra vez.

## Cómo elegir uno

1. Buscar en Studio con `AssetService:SearchAudioAsync` (`AudioSubType` es `SoundEffect` para los
   efectos, `Artist` es `Pro Sound Effects` o `Roblox`), o con la herramienta `search_asset` del MCP de
   Roblox Studio (`assetType = Audio`, `priceFilter = free`).
2. Quedarse solo con los de la cuenta `Roblox` o de sus socios con licencia.
3. Comprobar en un Studio local que carga y suena (`IsReady`, `TimeLength`, `IsPlaying`) y medir su
   ganancia.
4. Anotarlo aquí, en `Assets.Sounds` y en `Config/Sounds`: una prueba pide que las dos tablas tengan
   los mismos nombres.

Si ninguno sirve, el identificador queda vacío y se anota aquí. Subir un audio propio lo confirma el
usuario en el chat antes de hacerlo.

## Si se generan con ElevenLabs

Los sonidos los hace otra persona del equipo (dicho por el usuario el 2026-12-23). Esto es lo comprobado ese día en las páginas oficiales;
no se ha generado ninguno.

- **Licencia:** los [efectos](https://elevenlabs.io/sound-effects-terms) se pueden usar en juegos; el uso comercial empieza en el plan
  `Starter` (6 $ al mes). El gratis (10.000 créditos al mes) es para probar: lo hecho con él no entra en el juego.
  Sin comprobar: si lo generado conserva la licencia al cancelar el plan.
- **Música:** `Starter` la permite solo a personas, no a estudios, y ningún plan de pago normal cubre un juego que pase de 500.000 $
  ([condiciones](https://elevenlabs.io/eleven-music-model-specific-terms)). Mejor la de la tienda de Roblox.
- **Cómo:** modelo `eleven_text_to_sound_v3`, 40 créditos por segundo, con bucle si hace falta. MCP oficial:
  `https://api.elevenlabs.io/v1/mcp`, como conector personalizado; sus enlaces caducan a las dos horas.
- **En Roblox:** hasta 20 MB y 7 minutos, en mp3, ogg, wav o flac, con derechos sobre el audio, y pasa por moderación
  ([requisitos](https://create.roblox.com/docs/audio/assets)). Súbelo a nombre del grupo, para que el juego pueda usarlo.

Descripciones para empezar por los cuatro que más definen al juego:

| Sonido | Dura | Bucle | Descripción |
|---|---|---|---|
| `Snore` | 4 s | Sí | A big friendly cartoon beast sleeping deeply: one slow, low rumbling inhale, then a soft airy exhale with a tiny lip flutter. Animal, not human. Close, dry, no music, no background |
| `Restless` | 1,2 s | No | A sleepy cartoon beast stirring, half awake: a short, low, questioning grumble with a small snort. Cute, slightly worried. Close, dry, no music |
| `Tantrum` | 2 s | No | A cartoon beast wakes up furious: a sudden comedic roar that ends in an angry snort. Big but not scary, for a kids' game. Close, dry, no music |
| `Capture` | 1,2 s | No | Scooping up a heavy, soft, sleeping animal: a gentle cloth-like whump, then a small bouncy pop. Playful, satisfying, no voice, no music |

Al cambiar uno: su identificador en `Assets.Sounds`, su `Gain` medido de nuevo en `Config/Sounds` y su fila en la tabla de arriba.

## Estado

El 2026-12-22 (R001-T091) se eligieron todos menos `Bump`, `Tantrum` y `Unlock`, que ya estaban. Se
eligieron por nombre, creador, duración, categoría y forma de onda: **quien los eligió no puede
oírlos**. Todos cargan y arrancan en un Studio local. Falta que una persona los oiga; de más a menos
dudoso:

1. `Snore`: el nombre dice «gross»; puede sonar a persona y no a bestia, o dar asco.
2. `Music`: ¿cansa a los cinco minutos? ¿Se nota la vuelta a empezar?
3. `Treadmill`: el traqueteo de un motor de juguete en bucle puede molestar.
4. `Tantrum`: antes casi no se oía y ahora suena cinco veces más fuerte.
5. `CartOut`: tarda 0,4 s en empezar; puede parecer que llega tarde.
6. `Restless`: ¿se entiende que la bestia se inquieta?
7. `Rebirth` y `Capture`: ¿tienen gracia, o se quedan cortos?

Repuestos ya medidos, por si alguno no gusta: `Treadmill` 9112890980, `CartOut` 9119084817, `Capture`
9113854388 (Comic Boinks 3) y `Rebirth` 1841185157 (Up the Swanee).
