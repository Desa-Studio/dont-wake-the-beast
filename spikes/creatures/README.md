# Prueba P2 del generador de criaturas

`Crowd.client.luau` coloca 120 copias del modelo de prueba y mueve sus piezas desde el cliente,
para medir lo que cuestan. Es la prueba R002-T005 de la spec 002; sus resultados están en
[specs/002-generador-de-criaturas/trials/P2-camino-a-roblox.md](../../specs/002-generador-de-criaturas/trials/P2-camino-a-roblox.md).

## Cómo se usa

1. En el lugar de pruebas del generador (experiencia «DWTB Creature Lab»), dejar en
   `ReplicatedStorage.ProbeTemplate` un `Model` con un `MeshPart` por pieza (`Body`, `Head`,
   `LegFL`, `LegFR`, `LegBL`, `LegBR`) y el modelo entero en una pieza (`Whole`), con `Whole` como
   `PrimaryPart`.
2. Copiar el guion como `LocalScript` en `StarterPlayer.StarterPlayerScripts` y entrar en Play.
3. Elegir la variante con los atributos de `Workspace`:
   - `CrowdMode`: `none` (escenario vacío), `pieces` (todas en piezas y moviéndose), `levels`
     (piezas cerca, una pieza quieta lejos) o `whole` (todas en una pieza).
   - `CrowdSwitchStuds`: la distancia a la que `levels` cambia de nivel.
4. A los 33 s el resultado queda, en JSON, en el atributo `CrowdResult` de `Workspace`.

El guion sujeta la cámara en cada fotograma, porque el juego tiene su propio guion de cámara.
No pasa por `stylua`: lo que hay aquí es, byte a byte, lo que se midió.
