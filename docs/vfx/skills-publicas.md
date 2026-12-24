# Skills públicas de VFX para Roblox

Leídas el 2026-12-24, sin instalar ni ejecutar nada. Lo útil está reescrito en `roblox-vfx` con
nuestras palabras y, cuando se pudo, comprobado en el laboratorio.

| Skill | Licencia | Qué sirve | Qué no |
|---|---|---|---|
| [TwitchFizzyyyz/roblox-vfx-skill](https://github.com/TwitchFizzyyyz/roblox-vfx-skill) | MIT | La mejor de método: tabla de tiempos antes que texturas, fotografiar parado en cada instante, y **nunca un círculo que crece y se desvanece**. De ahí sale nuestro anillo que se rompe | Estilo anime de combate: corazones negros, golpes en ráfaga y fotogramas de impacto que nuestro tope de destellos prohíbe |
| [KanzeroG/roblox-vfx-animation](https://github.com/KanzeroG/roblox-vfx-animation) | MIT | Su lista de trampas del motor, medidas una a una: `ZOffset` agranda un `Beam`, el humo se corta a ras de suelo, `execute_luau` trae otra copia de los módulos (nos pasó) | Todo un sistema de plantillas con atributos; nosotros ya tenemos `Bursts` y `Figures` |
| [adnvli/vfxskill](https://github.com/adnvli/vfxskill) | MIT | Esqueletos de capas con números sacados de efectos publicados; el temblor de cámara que se deshace en cada fotograma | Pide el MCP de otra herramienta y dibujar en Blender |
| [lazyboy1234/roblox-vfx](https://github.com/lazyboy1234/roblox-vfx) | MIT | Medir la luz de una referencia fotograma a fotograma, y la pausa oscura antes del golpe | Se apoya en paquetes gratis de la Creator Store: licencia dudosa. Pico de luz de casi 3 veces, incompatible con nuestro tope |
| [nonlooped/roblox-suite](https://github.com/nonlooped/roblox-suite) (`roblox-vfx`) | MIT | Qué API está al día; insiste en el coste por píxeles tapados | Corta; poco sobre diseño |
| [TabooHarmony/roblox-brain](https://github.com/TabooHarmony/roblox-brain) (`roblox-animation-vfx`) | MIT | Resumen correcto de emisores, haces y estelas | Nada que no diga la documentación |
| [Frxctured/roblox-vfxmith](https://github.com/Frxctured/roblox-vfxmith) | MIT el código; los efectos de su paquete, **no** | La idea de estudiar por tipo de efecto | Su biblioteca es obra de otros: no se usa |
| [1nird/roblox-vfx-v2](https://github.com/1nird/roblox-vfx-v2) | Propia: uso libre, venta prohibida, al pasarla hay que decir de dónde viene | Simular el efecto en un navegador | 80 KB de instrucciones; no se copia nada, por la licencia |
| [SyphoDev-yt/roblox-ai-skills](https://github.com/SyphoDev-yt/roblox-ai-skills) | Propia: uso libre, venta prohibida, con enlace al autor | — | Igual: no se copia nada |
| [JLKunakorn/roblox-glow-vfx](https://github.com/JLKunakorn/roblox-glow-vfx) | MIT | Enseñar y esperar el visto bueno antes de subir | Muy corta |

El kit `kit-folk/` trae la suya, `lihfolk-vfx`. Su licencia prohíbe pasarla a otra skill, así que solo
se leyó ([texturas.md](texturas.md)).

**Por qué hacer la nuestra:** todas son para combate o para enseñar en un vídeo. Ninguna habla de ver
algo a 600 studs en un teléfono, de lo que queda en `Low`, de streaming ni de jugadores sensibles a la
luz, que son nuestros cuatro problemas.
