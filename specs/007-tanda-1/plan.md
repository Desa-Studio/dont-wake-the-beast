# 007 · Plan

**Meta:** avanzar a la vez en las 21 bestias que faltan, el juego, la página y el tráiler.
**Spec:** [spec.md](spec.md) · **Tareas:** [tasks.json](tasks.json) · **Decisiones:** [decisions.md](decisions.md) · **Evidencia:** [acceptance-evidence.md](acceptance-evidence.md)

Este plan se escribió con la tanda ya hecha, desde el registro del orquestador y los informes de cada línea.

## Reparto

Una sesión por línea, cada una en su worktree y rama, con sus archivos; un orquestador une en `tanda-1`, cortada de `main` en `d2cf15d6`.
Blender, pruebas en la nube y ventanas de Studio se piden por turno. Arrancaron B1 a B3, después V1, J1 a J4, B4, B5, L1 y Q1, y por
último G1, A1, W1, M1, P1, V2, I1 y X1.

## Orden de unión

1. Las bases que otros esperan: la forma nueva de `clips.py` (B1), la skill de VFX (V1) y `NightRules` (J1).
2. Las líneas de juego según llegaban en verde: J, G1, A1, W1, M1, P1, I1 y X1.
3. Las cinco ramas de bestias y, al final, la página (`97b34b8a`, L1 aplastada en un commit para no publicar versiones de imágenes).
4. Los arreglos de la revisión de la unión: G1, I1, J2, W1, J1, J3, X1, J4 (rendimiento), V2 y J1 otra vez (`291df82b`), A1 (`a9a327e9`), la Luna Dorada (`04c5a46b`), la medida de Q1 (`c017ce26`) y V2 (`a0c971c2`).
5. `main`: solo cuando el usuario lo pida.

## Linear

**Sin subir.** El 2026-12-24 Linear rechazó R007-T001 con «You've exceeded the free issue limit for this workspace». No se creó el hito
`007·S1 Tanda 1` para no dejarlo vacío. Quedan por subir R007-T001 a T022 (las terminadas, en Done; las demás, en Backlog; sin asignar y con sus
dependencias como bloqueos). Las claves `R007-…` que ya hay en Linear son de la spec 007 de Build an AI Lab: no se tocan.

| Hito | Identificador |
|---|---|
| `007·S1 Tanda 1` | pendiente |

| Tarea | Issue | Tarea | Issue |
|---|---|---|---|
| R007-T001 | pendiente | R007-T012 | pendiente |
| R007-T002 | pendiente | R007-T013 | pendiente |
| R007-T003 | pendiente | R007-T014 | pendiente |
| R007-T004 | pendiente | R007-T015 | pendiente |
| R007-T005 | pendiente | R007-T016 | pendiente |
| R007-T006 | pendiente | R007-T017 | pendiente |
| R007-T007 | pendiente | R007-T018 | pendiente |
| R007-T008 | pendiente | R007-T019 | pendiente |
| R007-T009 | pendiente | R007-T020 | pendiente |
| R007-T010 | pendiente | R007-T021 | pendiente |
| R007-T011 | pendiente | R007-T022 | pendiente |

## Fichas

### R007-T001 · B1 · Bestias de Swamp

- **Línea:** B1 · **Estado:** done · **Depende de:** —
- **Archivos:** `creatures/fichas/swamp_*.toml`, `creatures/gen/clips*.py`, `specs/002-generador-de-criaturas/bestiario.md`
- **Última unión citada:** `0e2e0d4a`
- **Aceptación:** Las cuatro de Swamp con su galería y en verde en las comprobaciones del generador; El usuario las aprueba; después se suben y se ven en el juego.
- **Cierre:** Aprobadas, subidas (`8564915c`), en el juego (`17d52d9d`) y con sus mutaciones (`290cccb5`). Sin comprobar: un teléfono de verdad.

### R007-T002 · B2 · Bestias de Canyon

- **Línea:** B2 · **Estado:** done · **Depende de:** R007-T001
- **Archivos:** `creatures/fichas/canyon_*.toml`, `creatures/gen/clips_biped.py`, `specs/002-generador-de-criaturas/bestiario.md`
- **Última unión citada:** `a064057f`
- **Aceptación:** Las cuatro de Canyon con su galería y en verde en las comprobaciones del generador; El usuario las aprueba; después se suben y se ven en el juego.
- **Cierre:** Aprobadas, subidas (`8564915c`), en el juego (`17d52d9d`) y con sus mutaciones (`290cccb5`). Sin comprobar: un teléfono de verdad.

### R007-T003 · B3 · Las tres míticas

- **Línea:** B3 · **Estado:** done · **Depende de:** R007-T001
- **Archivos:** `creatures/fichas/*_legendary.toml`, `creatures/gen/`, `specs/002-generador-de-criaturas/bestiario.md`
- **Última unión citada:** `9cbc3565`
- **Aceptación:** Las tres míticas con su galería y en verde en las comprobaciones del generador; El usuario las aprueba; después mutaciones, subida y vista en el juego.
- **Cierre:** Aprobadas, subidas (`8564915c`), en el juego (`17d52d9d`) y con sus mutaciones (`290cccb5`). Sin comprobar: un teléfono de verdad.

### R007-T004 · B4 · Bestias de Frost

- **Línea:** B4 · **Estado:** done · **Depende de:** R007-T001
- **Archivos:** `creatures/fichas/frost_*.toml`, `specs/002-generador-de-criaturas/bestiario.md`
- **Última unión citada:** `8b898d9d`
- **Aceptación:** Las cinco de Frost con su galería y en verde en las comprobaciones del generador; El usuario las aprueba; después se suben y se ven en el juego.
- **Cierre:** Aprobadas, subidas (`8564915c`), en el juego (`17d52d9d`) y con sus mutaciones (`290cccb5`). Sin comprobar: un teléfono de verdad.

### R007-T005 · B5 · Bestias de Volcano

- **Línea:** B5 · **Estado:** done · **Depende de:** R007-T002
- **Archivos:** `creatures/fichas/volcano_*.toml`, `specs/002-generador-de-criaturas/bestiario.md`
- **Última unión citada:** `1ea09949`
- **Aceptación:** Las cinco de Volcano con su galería y en verde en las comprobaciones del generador; El usuario las aprueba; después se suben y se ven en el juego.
- **Cierre:** Aprobadas, subidas (`8564915c`), en el juego (`17d52d9d`) y con sus mutaciones (`290cccb5`). Sin comprobar: un teléfono de verdad.

### R007-T006 · A1 · Despertares con carácter

- **Línea:** A1 · **Estado:** done · **Depende de:** —
- **Detalle:** [a1-despertares.md](a1-despertares.md)
- **Archivos:** `src/client/Controllers/Poses/`, `src/shared/Config/Tantrums.luau`, `src/shared/Rules/TantrumRules.luau`
- **Última unión citada:** `a9a327e9`
- **Aceptación:** Los criterios T1 a T5 de a1-despertares.md.
- **Sin comprobar o pendiente:** Ver desde otro cliente el forcejeo, y `Low` y menos movimiento en Studio. El recorte mayor de `Carry` (no cabe en 0,3 ms, como antes de la tanda) va aparte y entra después de `main`.

### R007-T007 · G1 · El Gigante despierta

- **Línea:** G1 · **Estado:** done · **Depende de:** R007-T008
- **Detalle:** [g1-gigante.md](g1-gigante.md)
- **Archivos:** `src/shared/Config/Giant.luau`, `src/shared/Rules/GiantRules.luau`, `src/server/Services/Giant/`, `src/client/Controllers/GiantView/`
- **Última unión citada:** `a8d11ae9`
- **Aceptación:** Los criterios T1 a T5 de g1-gigante.md.
- **Sin comprobar o pendiente:** Ocho jugadores a la vez y el aviso de quien carga (solo en pruebas).

### R007-T008 · J1 · La noche y los eventos con hora

- **Línea:** J1 · **Estado:** done · **Depende de:** R007-T016
- **Detalle:** [j1-noche.md](j1-noche.md)
- **Archivos:** `src/shared/Config/Night.luau`, `src/shared/Rules/NightRules.luau`, `src/server/Services/Night.luau`, `src/client/UI/Hud/NightClock.luau`
- **Última unión citada:** `04c5a46b`
- **Aceptación:** Los criterios T1 a T5 de j1-noche.md; La Golden Moon se ve dorada.
- **Sin comprobar o pendiente:** Varios jugadores a la vez y un teléfono de verdad.

### R007-T009 · J2 · El viaje de vuelta y la carreta

- **Línea:** J2 · **Estado:** done · **Depende de:** —
- **Detalle:** [j2.md](j2.md)
- **Archivos:** `src/server/Services/Trip/`, `src/server/Services/Carts/`, `src/server/Services/Hazards.luau`, `src/client/Controllers/CartView/`
- **Última unión citada:** `ce8ed17f`
- **Aceptación:** Los criterios J2-C01 a J2-C11 de j2.md.
- **Sin comprobar o pendiente:** Un teléfono de verdad.

### R007-T010 · J3 · Casa y progreso

- **Línea:** J3 · **Estado:** done · **Depende de:** —
- **Detalle:** [j3.md](j3.md)
- **Archivos:** `src/server/Services/Treadmill/`, `src/server/Services/Rebirth.luau`, `src/server/Services/Collection.luau`, `src/shared/Rules/ProfileRules.luau`
- **Última unión citada:** `a69cd140`
- **Aceptación:** Los criterios T1 a T5 de j3.md (T6 no se hace, J3-D01).
- **Sin comprobar o pendiente:** El usuario revisa J3-D16 y J3-D17 antes de `main`.

### R007-T011 · J4 · Espectáculo de mutaciones

- **Línea:** J4 · **Estado:** done · **Depende de:** R007-T016
- **Detalle:** [j4-espectaculo.md](j4-espectaculo.md)
- **Archivos:** `src/client/Controllers/Effects/`, `src/shared/Config/Wonders.luau`, `src/shared/Rules/StarRules.luau`, `src/server/Services/Wonders.luau`
- **Última unión citada:** `e69ecf1e`
- **Aceptación:** Los criterios 1 a 11 de j4-espectaculo.md.
- **Sin comprobar o pendiente:** Un teléfono de verdad.

### R007-T012 · M1 · Tu mejor bestia te sigue

- **Línea:** M1 · **Estado:** done · **Depende de:** R007-T010
- **Detalle:** [m1-mascota.md](m1-mascota.md)
- **Archivos:** `src/server/Services/Companions.luau`, `src/client/Controllers/CompanionView/`, `src/shared/Rules/CompanionRules.luau`
- **Última unión citada:** `15e9321a`
- **Aceptación:** Los criterios T1 a T5 de m1-mascota.md.
- **Sin comprobar o pendiente:** El coste cumple de media y no en el p95; falta un teléfono.

### R007-T013 · P1 · El corral que crece

- **Línea:** P1 · **Estado:** done · **Depende de:** —
- **Detalle:** [p1-corral.md](p1-corral.md)
- **Archivos:** `src/shared/Config/PlotLooks/`, `src/shared/Rules/PlotLookRules.luau`, `src/client/Controllers/PlotView/`
- **Última unión citada:** `7943fa62`
- **Aceptación:** Los criterios T1 a T3 de p1-corral.md.
- **Sin comprobar o pendiente:** Teléfono de verdad, ocho jugadores y árboles que atraviesan el corral de oro en las parcelas 6 y 7.

### R007-T014 · W1 · El clima de cada bioma

- **Línea:** W1 · **Estado:** done · **Depende de:** R007-T008, R007-T007
- **Detalle:** [w1-clima.md](w1-clima.md)
- **Archivos:** `src/shared/Config/Weather.luau`, `src/shared/Rules/WeatherRules.luau`, `src/client/Controllers/WeatherView/`
- **Última unión citada:** `c4b2196b`
- **Aceptación:** Los criterios T1 a T5 de w1-clima.md.
- **Sin comprobar o pendiente:** Un teléfono de verdad y tres biomas en tamaño de teléfono.

### R007-T015 · I1 · Insignias, códigos e invitaciones

- **Línea:** I1 · **Estado:** done · **Depende de:** R007-T010
- **Detalle:** [i1-recompensas.md](i1-recompensas.md)
- **Archivos:** `src/server/Services/Badges.luau`, `src/server/Services/Codes.luau`, `src/server/Services/Invites.luau`, `docs/insignias.md`, `docs/lanzamiento.md`
- **Última unión citada:** `555af786`
- **Aceptación:** Los criterios T1 a T4 de i1-recompensas.md.
- **Sin comprobar o pendiente:** Con el juego publicado: configuración en vivo, invitación real y crear las insignias.

### R007-T016 · V1 · Skill y base de conocimiento de VFX

- **Línea:** V1 · **Estado:** done · **Depende de:** —
- **Archivos:** `.claude/skills/roblox-vfx/`, `docs/vfx/`, `vfxlab/`
- **Última unión citada:** `3f694dff`
- **Aceptación:** La skill probada con y sin ella, `docs/vfx/` con sus fuentes y el laboratorio en marcha.
- **Sin comprobar o pendiente:** Ver las texturas en el mapa y en un teléfono.

### R007-T017 · V2 · Tráiler y clips

- **Línea:** V2 · **Estado:** done · **Depende de:** R007-T018
- **Detalle:** [v2-trailer.md](v2-trailer.md)
- **Archivos:** `assets/trailer/`, `docs/trailer.md`
- **Última unión citada:** `a0c971c2`
- **Aceptación:** Los criterios T1 a T5 de v2-trailer.md.
- **Cierre:** El usuario eligió el tráiler B, de noche (2026-12-24). Cerrada por el orquestador con el B entero enviado a 640 × 360; siguen en curso el render a 1080p y el vertical, y no consta que los criterios T3 a T5 estén cumplidos.

### R007-T018 · L1 · Página, iconos y nombre

- **Línea:** L1 · **Estado:** done · **Depende de:** —
- **Archivos:** `assets/page/`, `docs/pagina.md`
- **Última unión citada:** `97b34b8a`
- **Aceptación:** Iconos, miniaturas, textos, cuestionario y tabla de traducción listos para pegar, con el nombre `Carry a Sleeping Beast` (D143).
- **Sin comprobar o pendiente:** El usuario elige icono; repintar la miniatura 3 si cambia la Slumberstag; registros de marcas antes de publicar.

### R007-T019 · Q1 · Repaso y rendimiento

- **Línea:** Q1 · **Estado:** done · **Depende de:** —
- **Archivos:** `docs/rendimiento.md`
- **Última unión citada:** `c017ce26`
- **Aceptación:** Cada unión jugada, con sus fallos repartidos; Rendimiento con todo dentro medido y qué recortar primero.
- **Sin comprobar o pendiente:** Un teléfono de verdad.

### R007-T020 · X1 · Equipo rojo

- **Línea:** X1 · **Estado:** done · **Depende de:** —
- **Detalle:** [x1-rojo.md](x1-rojo.md)
- **Archivos:** `tests/security/`, `src/server/Services/NetRouter.luau`, `src/server/Services/Movement/`
- **Última unión citada:** `67b751c3`
- **Aceptación:** Los criterios 1 a 7 de x1-rojo.md.
- **Sin comprobar o pendiente:** Dos clientes de verdad a la vez.

### R007-T021 · Revisión de la unión y sus arreglos

- **Línea:** Orquestador · **Estado:** done · **Depende de:** R007-T001, R007-T002, R007-T003, R007-T004, R007-T005, R007-T006, R007-T007, R007-T008, R007-T009, R007-T010, R007-T011, R007-T012, R007-T013, R007-T014, R007-T015, R007-T016, R007-T018, R007-T020
- **Archivos:** `specs/007-tanda-1/`, `src/`, `tests/`
- **Aceptación:** Tres revisiones con contexto limpio y sus hallazgos cerrados antes de `main`; Puerta completa en verde sobre el commit final.
- **Sin comprobar o pendiente:** Nada: arreglos unidos y puerta en verde sobre `c017ce26`.

### R007-T022 · Unión a `main`

- **Línea:** Orquestador · **Estado:** done · **Depende de:** R007-T021
- **Archivos:** `main`
- **Aceptación:** El usuario la pide en el chat tras ver J3-D16, J3-D17 y S5; `main` contiene la tanda y la puerta queda en verde.
- **Cierre:** Hecha: el usuario la pidió el 2026-12-24; `main` subida a GitHub en `7431023a`, con la puerta y la comprobación de GitHub en verde. S5 sigue sin contestar (detalle fuera del repositorio).
