# 007 · Evidencia

Del 2026-12-24 y el 25. Las capturas, informes y registros de las puertas están fuera del repositorio.

## Puertas completas

| Commit | Hora | Resultado |
|---|---|---|
| `ca987f2f` (2026-12-25, las 21 bestias con sus mallas) | 01:12 | **La última de esta tanda:** 4.557 en verde, 0 en rojo, 37 saltadas |
| `c017ce26` (todos los arreglos de la revisión y la Luna Dorada) | 23:36 | 4.535 pruebas en verde, 0 en rojo, 37 saltadas |
| `291df82b` | 23:11 | 4.530 en verde, 0 en rojo, 37 saltadas |
| `97b34b8a` (todo unido antes de la revisión) | 22:15 | 4.496 en verde, 0 en rojo, 37 saltadas |

Las anteriores, con sus rojos y arreglos, están en el registro del orquestador. Después de `c017ce26` se unió V2 (`a0c971c2`, solo `assets/trailer` y
documentos).

`main` se subió a GitHub en `7431023a` (2026-12-25, 00:39): puerta local en grupos y comprobación de GitHub en verde.

## Criterios

| Criterio | Estado | Con qué | Qué falta |
|---|---|---|---|
| C01 Bestias | Cumplido | 21 fichas aprobadas, subidas y en el juego; suite del generador sobre la unión, 507 en verde; 48 mutaciones | Un teléfono de verdad |
| C02 Líneas de juego | Cumplido en pruebas y Studio | La evidencia de cada archivo de línea | Un teléfono de verdad |
| C03 Ritmo | Cumplido en el simulador | `tests/balance`; J3-D16 y J3-D17 aprobadas por el usuario | — |
| C04 El servidor decide | Cumplido en pruebas | `tests/security`, [x1-rojo.md](x1-rojo.md) y la revisión del servidor | Dos clientes de verdad atacando a la vez |
| C05 PC y teléfono | En parte, simulado | Cada línea en Studio; iPhone 7 simulado en varias | Un teléfono de verdad |
| C06 Coste | Cumplido en PC | Medido con pantalla: [rendimiento](../../docs/rendimiento.md), «Tanda 1» | Un teléfono de verdad; el recorte de `Carry` |
| C07 Página y tráiler | En parte | Icono A y página cerrada (`7f22fe7b`); tráiler B elegido y enviado entero a 640 × 360 | El render a 1080p y el vertical |
| C08 Skill de VFX | Cumplido | Tres vueltas con y sin la skill; `docs/vfx/` | Las texturas en el mapa y en teléfono |
| C09 Revisión y puerta | Cumplido | Las tres revisiones de abajo, sus arreglos y la puerta sobre `c017ce26` | — |
| C10 `main` | Cumplido | `7431023a` en GitHub, en verde | — |

## Fluidez, con pantalla

Sobre `a69cd140`, en este PC y con la gráfica limitada: en la plaza con los corrales llenos, 77 fotogramas por segundo en `High` (una de cada seis
bestias mutada) y 100 en `Low`. El tirón de 185 ms no se repitió. La tabla entera está en [rendimiento](../../docs/rendimiento.md) (`b8572adc`).

## Jugado con dos clientes

Sobre `47e14dc9`, un servidor y dos clientes de Studio: ningún fallo grave. Los dos ven la noche, el clima, la estrella, el Gigante, el renacer, las
mascotas y las rabietas, y calmar entre dos funciona. Quedaron dos avisos de texto que pisaban el reloj.

## Revisiones de la unión

Tres revisores con contexto limpio, solo leyendo, sobre `d2cf15d6..97b34b8a`.

| Revisión | Veredicto | Arreglos |
|---|---|---|
| 1 · Cliente | Lista con arreglos; nada crítico, dos importantes y dos menores | J1 (`510481b7`) y G1 (`7bd47a9e`), unidos |
| 2 · Servidor, datos y premios | Sí, lista para `main`; nada crítico ni importante, cuatro menores | J2 (`14d38ff1`), X1 (`d342379c`) e I1 (`dd74e25e`), unidos |
| 3 · Coste, specs y pruebas | Con arreglos; nada crítico | J3 (`653739db`), W1 (`18875eba`), J1 (`1177c754`), I1 (`dd74e25e`) y A1 (`1fd49c72`), unidos |

Además entraron `b791fc23` (J4, las bestias salvajes) y `ada6ea43` (J1, la Luna Dorada recupera su color).

## Falta

- Un teléfono de verdad.
- El tráiler B a 1080p y el vertical.
- El recorte mayor de `Carry`.
