# Exactitud de los hechos de plataforma en LihFolk Vault V2

Vault leído como dato no fiable. Hechos de referencia: verificados por el estudio el 2026-12-11. Todas las rutas son relativas a `LihFolk Vault V2/LihFolk Vault V2`. Casi todas las notas fijan "as of October 2026" (anterior a la verificación del estudio).

## Resultado

| # | Hecho | Clasificación | Nota y línea | Qué dice el vault | Etiqueta |
|---|---|---|---|---|---|
| 1 | UnreliableRemoteEvent >1.000 bytes se descarta, sin orden | Coincide | `03 Architecture and Networking/RemoteEvents RemoteFunctions and Unreliable Remotes.md:39,49` (orden: :27) | "payloads larger than 1,000 bytes are dropped"; "Not ordered" | Roblox docs; as of Oct 2026 (:30) |
| 2 | BindToClose: 30 s, funciones en paralelo | Coincide | `03 Architecture and Networking/Server Lifecycle and Shutdown.md:37-39` | "called in parallel"; "waits 30 seconds" | Roblox docs |
| 3 | Valor máx. 4.194.304; presupuesto 60+n×40 lectura y escritura; stores compartidos entre places | Coincide | `04 Data and Persistence/DataStore Fundamentals.md:27,35,116,155-156` | "4,194,304 characters per key"; "Every place in the universe reads and writes the same stores" | Roblox docs; as of Oct 2026 (:15) |
| 4 | ProcessReceipt: una vez, PurchaseGranted/NotProcessedYet, dedup por PurchaseId; BindReceiptHandler | Coincide (parcial) | `11 Monetization Publishing and Live Ops/Developer Products and ProcessReceipt.md:42-44,51,262-264` | Igual, y recoge BindReceiptHandler con `Enum.ReceiptDecision`. Disparador del reintento: solo "next time the user joins" (:43) | Docs; as of Oct 2026 (:20) |
| 5 | Game passes: GetPassOwnershipAsync (Owned/Active), pruebas gratuitas | No lo trata | `11 Monetization Publishing and Live Ops/Game Passes.md:47-50` solo usa `UserOwnsGamePassAsync` | Sin mención a GetPassOwnershipAsync ni a pruebas gratuitas | - |
| 6 | Aleatorios de pago: divulgar porcentajes (suman 100 %); ArePaidRandomItemsRestricted | Coincide | `10 Game Design and Genres/Ethical Design and Player Trust.md:78-79`; `10 Game Design and Genres/Genre Playbook - RNG and Collection Games.md:271,282` | "Disclose real odds as percentages... including luck boosts"; "sum to exactly 100" (`10 .../Balancing with Spreadsheets and Data.md:106`) | Docs "Paid random items" |
| 7 | Server Authority: pleno 2026-07-09, AuthorityMode=Server, fuerza ajustes, BindToSimulation | Coincide, con dos notas desfasadas | `49 Roblox Platform Features/Server Authority and Input Migration 2026.md:12,27,41`; `49 .../Roblox Changes 2025-2026.md:35` | "fully released (July 9, 2026)"; fuerza Streaming, Deferred, fixed simulation, NGR, IAS | Roblox docs; as of 2026-10-28 (:91) |
| 8 | Propiedad de red | Coincide | `03 Architecture and Networking/Network Ownership.md:26-27,30` | "server always owns anchored parts"; auto-asignación por cercanía; "`SetNetworkOwner(nil)` assigns the server" | Roblox docs |
| 9 | StreamingEnabled por defecto, no scriptable | Coincide | `49 Roblox Platform Features/Engine Limits, Quotas and Defaults - Cheat Sheet.md:118`; `03 Architecture and Networking/Instance Streaming.md:37` | "On for new places"; "Cannot be set from a script" | URL de docs en la fila |
| 10 | Lighting.Technology obsoleto; LightingStyle y PrioritizeLightingQuality | Coincide | `07 Lighting VFX and Audio/Lighting Technologies and Settings.md:28-33` | "marks `Lighting.Technology` as deprecated"; `Realistic`/`Soft` | Docs; as of Oct 2026 |
| 11 | AnalyticsService Log*; Fire* obsoletos | Coincide | `11 Monetization Publishing and Live Ops/Analytics and Funnels.md:44-52` | Lista Log*; "Deprecated: `FireEvent`, `FireCustomEvent`..." | Docs; as of Oct 2026 (:18) |
| 12 | Instance.new con parent desaconsejado | Coincide | `02 Luau Scripting/Instances Attributes and Tags.md:31-34`; `15 AI Tools/AI Code Assistants for Luau.md:104` | "Set `Parent` last"; "docs advise setting `Parent` last for performance" | Docs (:104) |
| 13 | Nuevo type solver GA (2025-11-20); strict sigue en el viejo salvo UseNewLuauTypeSolver; viejo hasta 2026 | Coincide (parcial) | `02 Luau Scripting/Luau Type System and Strict Mode.md:36-38` | "general release in November 2025"; strict no migrado; `UseNewLuauTypeSolver`. No dice que el viejo siga en 2026 | Docs; as of Oct 2026 |
| 14 | Knit archivado 2024-07-31; TestEZ archivado 2024-09-14 | Desfasado (solo TestEZ); Knit coincide | Knit: `03 Architecture and Networking/Frameworks - Knit Matter and Others.md:42`; TestEZ: `12 Performance Testing and Debugging/Automated Testing with TestEZ and Jest-Lua.md:260` y `03 .../Frameworks - Knit Matter and Others.md:87` | Knit: "archived on July 31, 2024" (marcado verified). TestEZ: "lowest-friction choice", sin mención al archivo | Knit verified; TestEZ sin etiqueta |
| 15 | Publicar place con Open Cloud: clave creada bajo usuario, no grupo | No lo trata | `01 Studio and Workflow/Git and Source Control for Roblox.md:196` | Pide clave con `universe-places` y Write; no dice usuario/grupo. `04 Data and Persistence/Open Cloud APIs.md:35` recomienda cuenta alterna para juegos de grupo (compatible, no equivale) | Docs |
| 16 | Sin presupuestos móviles oficiales; ejemplo <1.000 draw calls / 1M triángulos | Coincide (parcial) | `06 World Building and Art/Art Budgets - Triangles Draw Calls Memory.md:18,52`; `14 3D Modeling/Mesh Optimization for Mobile.md:50` | "Roblox does not publish hard per-scene budgets"; "no published scene triangle budget"; cifras propias (300k-600k) como rule of thumb. No cita el ejemplo de la doc | Rule of thumb |

Recuento: Coincide 13 (hechos 1-4, 6-13, 16; 4, 13 y 16 con matiz parcial), Desfasado 1 (hecho 14, parte TestEZ), No lo trata 2 (hechos 5 y 15), Contradice 0.

## Contradicciones y desfases

No encontré ninguna contradicción directa de un valor. Hallazgos que importan:

- **Hecho 14, TestEZ (Desfasado).** El vault presenta TestEZ como opción vigente: `12 .../Automated Testing with TestEZ and Jest-Lua.md:260` ("the lowest-friction choice"), `03 .../Frameworks - Knit Matter and Others.md:87` (lo lista en la tabla de testing) y `01 .../External Tooling - Rojo Wally Selene StyLua.md:161` (`roblox/testez@0.4.1`). Ninguna de las notas que leí menciona que el repo está archivado. Con Knit sí lo hace bien.
- **Hecho 7, notas que aún dicen "beta" (Desfasado interno).** El vault tiene el hecho correcto en tres notas, pero dos siguen describiendo el estado anterior con fecha "October 2026":
  - `03 Architecture and Networking/Client-Server Model.md:138`: "described... as in beta and 'will be released soon' (as of October 2026)".
  - `03 Architecture and Networking/Network Ownership.md:37`: "server authority model (a beta as of October 2026)".
  - `03 Architecture and Networking/Client Prediction and Reconciliation for Combat.md:260` reconoce que las notas anteriores del vault dicen beta y "now outdated"; esas dos no se corrigieron.
- **Hecho 4 (matiz).** El vault solo cita la reentrega "next time the user joins" (`11 .../Developer Products and ProcessReceipt.md:43`, :151). No recoge el reintento al comprar de nuevo en ese servidor ni al entrar a cualquier servidor. La nota admite (:47) que no hay calendario de reintentos publicado.
- **Hecho 13 (matiz).** No dice que el solver antiguo siga disponible durante 2026. `49 .../Engine and API Changes 2025-2026.md:96` marca la fecha exacta como Unverified (el hecho da 2025-11-20) y `15 AI Tools/AI Pitfalls - Stale APIs and Luau.md:94` dice "default since early 2026", algo distinto de "GA en noviembre 2025".
- **Hecho 16 (matiz).** El vault no cita el ejemplo de la doc (<1.000 draw calls, 1.000.000 triángulos). Sus cifras de móvil son propias y están marcadas como rule of thumb.
- **Hecho 1 (cautela, no contradicción).** `07 Lighting VFX and Audio/Replicating VFX - Server Validates, Clients Render.md:68` recomienda quedarse bajo 900 bytes porque "older versions said 900"; conserva el límite de 1.000 como oficial.

## Diez afirmaciones para comprobar

Todas con etiqueta "Docs" en el propio texto (salvo la 3, ver nota). Sin juicio.

1. `04 Data and Persistence/DataStore Fundamentals.md:115` y `:117-119`: nombre de key 50 caracteres; metadatos 250 y 300 caracteres (etiqueta Docs de la nota, :15).
2. `04 Data and Persistence/DataStore Fundamentals.md:129-130`: 25 MB/min lectura y 4 MB/min escritura por key, redondeo al KB.
3. `62 Engine Reference Cards/DataStoreService - Engine Reference Card.md:56-57`: caché de `GetAsync` 4 s; versiones superadas caducan a 30 días (la ficha cita docs en `:79` como Source; sin etiqueta en línea).
4. `11 Monetization Publishing and Live Ops/Developer Products and ProcessReceipt.md:27`: precio de producto 1 a 1.000.000.000 Robux (Docs).
5. `11 Monetization Publishing and Live Ops/Developer Products and ProcessReceipt.md:33`: `RecommendTopProductsAsync` hasta 50 ítems, con una compra en los últimos 28 días (Docs).
6. `11 Monetization Publishing and Live Ops/Publishing an Experience.md:26`: límite de 100 MB por place (Docs).
7. `11 Monetization Publishing and Live Ops/Publishing an Experience.md:43`: hasta 5 juegos nunca publicados por día y creador (Docs).
8. `11 Monetization Publishing and Live Ops/Publishing an Experience.md:37`: hasta 10 early testers (Docs).
9. `11 Monetization Publishing and Live Ops/Ads and Rewarded Video.md:28`: anuncios de 6 a 30 segundos (Docs).
10. `11 Monetization Publishing and Live Ops/Subscriptions and Premium Payouts.md:164`: hasta 100 Robux por suscriptor al mes; 70 % con tope de 100; 60+ minutos en 30 días (Docs, Oct 2026).

## Cómo busqué

Grep en todo el vault (con `grep -rnE` desde la carpeta del vault y la herramienta Grep): `UnreliableRemoteEvent`, `BindToClose`, `30 s`, `4,194,304|4 MB`, `60 + ...players`, `shared ... all places`, `BindReceiptHandler|ReceiptDecision`, `PurchaseGranted|NotProcessedYet`, `GetPassOwnership|free trial|PromptGamePassPurchaseFinished`, `ArePaidRandomItemsRestricted|paid random|luck boost`, `AuthorityMode|BindToSimulation`, `SetNetworkOwner(nil)|network ownership`, `StreamingEnabled ... default`, `LightingStyle|PrioritizeLightingQuality|Lighting.Technology`, `LogOnboardingFunnelStepEvent|LogFunnelStepEvent|LogEconomyEvent|LogCustomEvent|Fire*`, `Instance.new(...,...)|Parent last`, `UseNewLuauTypeSolver|new type solver|old solver`, `archived|TestEZ`, `universe-places|place publishing|group|user account`, `draw calls|1,000,000 triang|mobile budget`. Después leí con `sed -n` las secciones citadas y busqué las fechas "as of".

## Lo que no revisé

- No leí las 1.333 notas; solo las que devolvieron los términos anteriores. Una afirmación que use otras palabras puede haberse escapado.
- No verifiqué los "Docs" del vault contra la documentación oficial, solo contra los 16 hechos que me diste.
- No leí `Game Passes.md` entera, ni la nota 57 `Paid Random Items.md`, ni los índices (`INDEX.md`, `ROUTER.md`, `SYMPTOMS.md`) más allá de lo que salió en grep. Tampoco he buscado el hecho 15 con otras expresiones (por ejemplo "creator" o "owner" en notas de CI).
- No comprobé si el vault cubre las notas de `Open Questions - Whole Vault.md` que podrían corregir los desfases.
- No ejecuté nada del vault ni accedí a la red.
