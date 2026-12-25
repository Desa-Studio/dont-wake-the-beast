# 009 · Evidencia

Del 2026-12-25. El detalle de cada línea está en el apartado de evidencia de su nota. Las capturas y láminas están fuera del repositorio.

## Puertas y subidas

| Commit | Qué | Resultado |
|---|---|---|
| `396eb3d8` | Puerta en la nube | 4.947 en verde y 1 roja (un jugador falso; era del guion) |
| `9510032e` | Puerta en la nube y pasada de Q1 | En verde; Q1: «sube» |
| `67b3e846` | **Tercera subida** (`9510032e` más una prueba que esperaba por reloj) | En GitHub a las 06:06; 8 de 8 grupos en local y CI en verde. El primer intento lo rechazó esa prueba |
| `29adf278` / `177d3349` | Puerta con K, L y lo del ciclo 2 | 5.296 en verde y 4 rojas de una prueba mal montada, corregidas en `177d3349` (96 de 96) |
| `5b8cdbe7` | **Cuarta subida** (K, L y el [ciclo 2](../010-segundo-ciclo/acceptance-evidence.md)) | En GitHub a las 09:41, CI en verde |

El primer intento de la cuarta, sobre `6ad3f8bb`, lo rechazó una prueba que esperaba por reloj (1 roja de 4.788); `5b8cdbe7` la arregla.

Q1 jugó la unión del ciclo: primer viaje, metas, encargos, ayuda con dos clientes y rendimiento igual que `main` en un PC. Tres revisores con contexto limpio antes de la cuarta: «listo para main».

## Criterios

| Criterio | Estado | Con qué | Qué falta |
|---|---|---|---|
| C01 | Cumplido en Studio | Pruebas y partida en PC y teléfono simulado | Cuánto tarda un niño en un encargo |
| C02 | Cumplido en Studio | Dos clientes: parados y a paso de nuevo. Corriendo, arreglado en la quinta (10 de 10) | Ayuda con retardo de red de verdad |
| C03 | Cumplido en Studio | PC e iPhone 7 simulado | `Cage breaking! Run home!` en teléfono |
| C04 | Cumplido en Studio | Galaxy A06 y PC | Con mando |
| C05 | Cumplido en Studio | Ratón, `R` y toque | `R1` de un mando; si cansa |
| C06 | Cumplido en Studio | PC y teléfono; 0,1 ms por fotograma, más que la primera meta de 0,05 | Mando y menos movimiento |
| C07 | Cumplido en Studio | Portada y vigilancia de 20 s | La pantalla de carga de Roblox de verdad, que Studio no enseña |
| C08 | Cumplido en Studio | PC, teléfono y dos clientes | El coste en un teléfono de verdad |
| C09 | Cumplido en Studio | Los cinco biomas y 2.800 persecuciones al azar en revisión | Los sonidos; con mando |
| C10 | Cumplido | `tests/balance` | Personas |

## Sin comprobar por nadie

- Un teléfono de verdad y un mando de verdad.
- Un niño jugando: lo que hay son agentes y jugadores falsos.
- Los sonidos: nadie los ha escuchado.
- El guardado real de lo nuevo (perfil 9 a 11): pide el [ensayo de guardado](../011-tercer-ciclo/ensayo-guardado.md).
