# Lo que cuenta el foro

Dieciséis hilos del DevForum, leídos el 2026-12-24 por su versión `.json`. Son experiencias de otros
creadores: lo que dice un empleado de Roblox va marcado, y lo que comprobamos, también.

## Partículas lejos y en teléfonos flojos

| Hilo | Qué dice | Qué hacemos |
|---|---|---|
| [Increase Particle Emitters View Distance](https://devforum.roblox.com/t/106704) (2018–2024, 85 respuestas) | El `Rate` baja con la distancia y con la calidad hasta llegar a cero. `Emit` lo esquiva, aunque en calidad 8 o más las partículas también desaparecen a cierta distancia. En 2018, una respuesta que suena a ingeniería de Roblox decía que lo pensaría | Nada que deba verse de lejos es una partícula |
| [Bypassing Particle LOD Rate Throttle](https://devforum.roblox.com/t/2446042) (2023) | Emitir a mano con `Emit` da siempre la cantidad pedida, en cualquier calidad | El reverso: **nuestros estallidos no se abaratan solos** en un teléfono flojo. Para eso está `Low` |
| [Particles not rendering from a far distance](https://devforum.roblox.com/t/2061572) (2022) | Un cohete pierde el fuego al alejarse; vuelve si la cámara lo sigue | Igual |
| [Particles disappearing at longer distances](https://devforum.roblox.com/t/2643099) (2023) | Para efectos enormes acaban usando mallas y estelas | Piezas, adornos y `Beam` |
| [Best way to manage custom particle rendering distance](https://devforum.roblox.com/t/102764) (2018) | Apagar emisores por celdas del mapa, no uno a uno | Mirar cada 0,25 s, no en cada fotograma |
| [I found a way to render particles… no matter where](https://devforum.roblox.com/t/3930460) (2025) | Un `Beam` invisible entre el jugador y el emisor lo mantiene dibujado | Curioso; sin comprobar y frágil. No se usa |
| [Culling distance… do not respect Camera.Focus](https://devforum.roblox.com/t/2079173) (2022) | Se mide desde la cámara, no desde el foco | Al alejar la cámara en una escena, las partículas se van |
| [Graphics Quality setting is too limiting](https://devforum.roblox.com/t/2824538) (2024) | Un guion no puede saber la calidad si está en automático | Por eso `EffectsRules` mide los fotogramas |

## Motor

| Hilo | Qué dice | Qué hacemos |
|---|---|---|
| [ParticleEmitter Detail, Warp and Alpha Erosion](https://devforum.roblox.com/t/5016333) (**Roblox**, 2026-12-04) | Beta de Studio: textura de detalle, deformación y disolución. En un juego publicado no se ven. `Warp` es lo más caro | No usarlo todavía. Cuando salga, el humo y las auras ganan mucho |
| [Particles' Flipbook Release](https://devforum.roblox.com/t/2029388) (**Roblox**, 2022) | Hojas cuadradas y potencia de dos, de 8 a 1024 px | Las nuestras son de 512 |
| [Highlights now support Outlines on Mobile](https://devforum.roblox.com/t/3059061) (**Roblox**, 2024) | El contorno llega a los teléfonos, y avisan de que cuesta | Solo `Beacons` los usa |
| [Neon effect doesn't seem to look normal](https://devforum.roblox.com/t/251398) (2019) | Una pieza translúcida delante de otra de Neon le apaga el resplandor si su transparencia baja de 0,62 | El cuerpo de la columna va a 0,75 y su corazón brilla (**visto**) |
| [Lightning Beams](https://devforum.roblox.com/t/843534) (2020, 1.100 me gusta) | Rayos con ruido en movimiento, sacados de una reserva de piezas | La misma idea, con nueve puntos fijos: dura 0,4 s |
| [Real world building and scripting optimization](https://devforum.roblox.com/t/3127146) (**artículo invitado**, 2024) | Contar llamadas de dibujo, medir en un teléfono de verdad y apagar lo lejano | Pendiente nuestro: el teléfono |

## Personas

| Hilo | Qué dice | Qué hacemos |
|---|---|---|
| [Making Accessible Games](https://devforum.roblox.com/t/1375919) (2021) | Poder quitar el temblor y las animaciones ayuda a personas con epilepsia, autismo, déficit de atención o mareo. Evitar los parpadeos vale más que avisar de ellos | `Beast effects`, menos movimiento, y un único destello con tope |
| [Roblox moderation fails to see epilepsy risks](https://devforum.roblox.com/t/4973435) (2026-11) | Un jugador denuncia un juego de poderes: cada uno destella en su color, varios a la vez, sin ajuste para quitarlo | Lo que pasa cuando cada efecto trae su destello. Aquí todos deben pasar por `Flash`; el rayo de `Shadow` aún no lo hacía del todo ese día |
