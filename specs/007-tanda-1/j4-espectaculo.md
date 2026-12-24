# J4 · Espectáculo de mutaciones

Cuanto más rara es una bestia, más grande es lo que pasa. Base: H17 y H22 de los hallazgos del 2026-12-24.

## Qué verá el jugador

| Momento | `Golden` | `Crystal` | `Shadow` | `Legendary` |
|---|---|---|---|---|
| Aparece | destellos de cerca (60 studs) | columna azul hielo y una línea para todos | 3 s para todo el servidor: cielo oscuro, rayo, onda, temblor, cartel, y una columna que se queda | haz dorado y el doble de grande dormida |
| La capturan | estallido de su color | estallido mayor | estallido mayor aún | encoge a su tamaño en 0,3 s |
| La llevan | estela corta | estela corta | estela corta | — |
| En el corral | aura | aura | aura | — |

La estrella fugaz: cada 10 minutos, al amanecer, un aviso (`A star is falling on Swamp!`), diez segundos después cae sobre una bestia
dormida y la cambia delante de todos.

## Criterios

1. Nace una `Crystal` o una `Shadow` y todos los clientes saben cuál, dónde y desde cuándo, aunque estén lejos y su modelo no les haya
   llegado. Una `Golden` no lo cuenta a nadie.
2. Quien entra después ve la columna, pero ni el aviso ni la escena.
3. La columna se va en cuanto alguien captura a la bestia o ella desaparece.
4. La estrella cae cada 600 s de la hora del servidor, la misma en todos los servidores; avisa 10 s antes; elige un bioma que alguien tenga
   abierto; nunca cae sobre una `Legendary`, sobre una mutada ni sobre una que alguien esté capturando. Si su bestia deja de valer mientras
   cae, se desvía a la más cercana del mismo bioma. Sin ninguna, no cae.
5. La mutación de la estrella sale con 75 % `Golden`, 22 % `Crystal` y 3 % `Shadow`, y el cliente no la sabe hasta que cae.
6. A quien lleva una bestia, ningún aviso le tapa las barras.
7. Con `Beast effects` en `Low` o con menos movimiento pedido en Roblox quedan la luz y el texto: ni partículas, ni temblor.
8. Ningún destello pasa de la opacidad de `Config/EffectLooks.Flash`.
9. Ni la estrella ni las mutaciones adelantan los renacimientos más de un 5 % en `tests/balance`.
