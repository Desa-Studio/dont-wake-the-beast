# Texturas de efectos

## Las nuestras

`py vfxlab/textures.py <carpeta>` dibuja siete, siempre iguales, sin partir de ningún archivo ajeno:
solo distancias y ruido con semilla fija. Las aprobadas para usar están en `vfxlab/textures/`.
Hay **cuatro subidas** (privadas, el 2026-12-24, con el sí del usuario): las hojas de `star`, `shard`,
`smoke` y `ring`. Sus identificadores están en `Config/ParticleSheets`, y en ningún otro sitio.

| Archivo | Para qué | Hoja de 16 fotogramas | Cómo se emite |
|---|---|---|---|
| `glow` | Resplandor detrás de algo, luciérnagas | — | `FacingCamera` |
| `spark` | Chispas que vuelan, con la punta arriba | — | `VelocityParallel`; mira una vez hacia dónde apunta |
| `ring` | Onda a pincel que se rompe en tres trazos | Se adelgaza y suelta | `VelocityPerpendicular`, `Speed` 0,01, `EmissionDirection` `Top` |
| `smoke` | Humo con volumen, luz desde arriba | Se abre y se come por dentro | `FacingCamera`, `Rotation` entre −20 y 20 para no girar su luz |
| `bolt` | Chisporroteo alrededor de algo | Cada fotograma es otro rayo | `FlipbookMode` `Random` o `Loop` |
| `shard` | Esquirla de hielo con facetas | Gira sobre sí misma | `Loop`, con `FlipbookStartRandom` |
| `star` | Destello de oro o cristal | Se abre, gira un poco y se cierra | `OneShot` |

- Blanco y grises sobre transparente: `Color` las tiñe. Un tono más oscuro del dibujo da un tono más
  oscuro del color, así que no salen planas.
- Sueltas, 256 px. En hoja, 512 px con 4 × 4 (`Grid4x4`), 128 px por fotograma con 4 de aire a cada
  lado. El primer fotograma vale solo: Roblox apaga las hojas en teléfonos con poca memoria.
- Sin subir: `glow`, `spark` y `bolt`, y las siete sueltas. Hoy nada las necesita.

**Vistas en Studio, en PC,** a 26, 34 y 40 studs, de día, de noche y en la nieve. Sin ver en un teléfono.

## Las que trae Roblox

`rbxasset://textures/particles/` con `SquareParticle.png`, `smoke_main.dds` y `sparkles_main.dds`. Son
las de todo lo que no es de una mutación, y la reserva de las nuestras. Se notan: todo jugador de
Roblox las ha visto.

## Las del kit `kit-folk/`

Su licencia (`LihFolk Asset Pack/LICENSE.txt` y `LICENSE.md` del vault, octubre de 2026):

| Qué | ¿Se puede? |
|---|---|
| Usar sus texturas y mallas de `Asset Pack/VFX` dentro del juego, subidas como **privadas** | Sí, sin crédito |
| Guardarlas en este repositorio, que es público | **No**: es redistribuirlas |
| Usar en el juego lo de `Asset Pack/Dataset/vfx` | **No**: es solo para estudiar |
| Copiar sus notas, tal cual o retocadas, en una skill o una base de conocimiento | **No** |
| Usar lo que se aprende de ellas | Sí |

Decisión: hacemos las nuestras. Así todo puede vivir en el repositorio y nada depende de un permiso
ajeno. Por lo mismo, `roblox-vfx` y estas páginas no llevan texto ni tablas del kit.
