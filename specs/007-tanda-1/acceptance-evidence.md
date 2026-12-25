# 007 · Evidencia

Todo del 2026-12-24. Las capturas, informes y registros de las puertas están fuera del repositorio.

## Puertas completas

| Commit | Hora | Resultado |
|---|---|---|
| `97b34b8a` (todo unido, con las fichas de las 21 bestias, la página y el nombre) | 22:15 | Seis pasos en verde: 4.496 pruebas, 0 en rojo, 37 saltadas |
| `7943fa62` (corrales con mallas) | 20:22 | 4.496 en verde, 0 en rojo, 37 saltadas |

Las anteriores, con sus rojos y arreglos, están en el registro del orquestador. Los arreglos de la revisión entraron **después** de `97b34b8a`: cada
uno pasó las pruebas de su alcance, no la puerta completa. La puerta sobre `291df82b` se lanzó a las 23:00 y seguía en marcha al escribir esto.

## Criterios

| Criterio | Estado | Con qué | Qué falta |
|---|---|---|---|
| C01 Bestias | En parte | Las 21 fichas y sus láminas, unidas; comprobaciones del generador en verde en cada rama | El sí del usuario; la batería del generador sobre lo unido; verlas en el juego |
| C02 Líneas de juego | En parte | La evidencia de cada archivo de línea | La regresión de la `Golden Moon` (J1) |
| C03 Ritmo | Cumplido en el simulador | `tests/balance`, con todo encendido | El sí del usuario a J3-D16 y J3-D17 |
| C04 El servidor decide | Cumplido en pruebas | `tests/security`, [x1-rojo.md](x1-rojo.md) y la revisión del servidor | Dos clientes de verdad atacando a la vez |
| C05 PC y teléfono | En parte, simulado | Cada línea en Studio; iPhone 7 simulado en varias | Un teléfono de verdad |
| C06 Coste | En parte | Medido sin pantalla sobre `69b2f424`: [rendimiento](../../docs/rendimiento.md), «Tanda 1» | La medida con pantalla y en teléfono |
| C07 Página y tráiler | En parte | Iconos, miniaturas y textos de L1; montajes y planos animados de V2 | Elegir icono, montaje y luz; acabar el tráiler |
| C08 Skill de VFX | Cumplido | Tres vueltas con y sin la skill; `docs/vfx/` | Las texturas en el mapa y en teléfono |
| C09 Revisión y puerta | En parte | Las tres revisiones de abajo | Arreglos de A1, `Golden Moon` y puerta final |
| C10 `main` | Sin hacer | — | Que el usuario lo pida |

## Jugado con dos clientes

Sobre `47e14dc9`, un servidor y dos clientes de Studio: ningún fallo grave. Los dos ven la noche, el clima, la estrella, el Gigante, el renacer, las
mascotas y las rabietas, y calmar entre dos funciona. Quedaron dos avisos de texto que pisaban el reloj.

## Revisiones de la unión

Tres revisores con contexto limpio, solo leyendo, sobre `d2cf15d6..97b34b8a`.

| Revisión | Veredicto | Arreglos |
|---|---|---|
| 1 · Cliente | Lista con arreglos; nada crítico, dos importantes y dos menores | J1 y G1, unidos |
| 2 · Servidor, datos y premios | Sí, lista para `main`; nada crítico ni importante, cuatro menores | J2, X1 e I1, unidos |
| 3 · Coste, specs y pruebas | Con arreglos; nada crítico | J3, W1, J1 e I1, unidos. **Faltan los de A1** |

## Falta

- La puerta final en verde sobre el commit que vaya a `main`.
- Unir los arreglos de A1 y devolver el oro a la `Golden Moon`.
- La medida con pantalla: fotogramas, llamadas de dibujo, el tirón y la memoria.
- Un teléfono real.
- Ver las bestias dentro del juego.
