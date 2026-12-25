# Ensayo del guardado: un perfil antiguo en el juego de hoy

- **Sustituye a** D64, D74, D79, D92 y D97, que nadie llegó a hacer: el juego de hoy lleva un perfil de la versión 1 a la 11 en una sola carga, así que se miran juntos.
- **Juego de pruebas:** `10785900567`. **Cuenta:** la de D41, en [entorno.md](../../docs/entorno.md) («Cuenta del ensayo»).
- **Estado:** pendiente. Pide la clave de lanzamiento (paso 4 de [lanzamiento.md](../../docs/lanzamiento.md)).
- **Pasa si** `tools/rehearse -- --after` termina sin problemas.

`tools/rehearse` **solo lee**, con una clave que solo puede leer el almacén `PlayerProfiles` del juego de pruebas.

## Pasos

| # | Quién | Qué |
|---|---|---|
| 1 | Agente | `lune run tools/rehearse -- --before`: lee el perfil y sus copias, comprueba que el juego de hoy lo abriría y guarda la lectura en `build/`. Commit de `tools/launch-record.json`. **La cuenta del ensayo no entra en el juego hasta el paso 3** |
| 2 | Agente | Con el sí del usuario para esa vez, `lune run tools/publish -- staging`. Después no puede quedar ningún servidor viejo: si hay alguien jugando, panel → **Configurations → Server management → Restart Servers** |
| 3 | Persona | Cinco minutos, con la cuenta del ensayo. **Mira** que están sus bestias; **lleva una** a casa; **pisa la placa** de cobro; **apaga la música** en los ajustes; **sale** y espera un minuto; **vuelve a entrar**, mira que todo sigue igual y la música apagada, y **sale**. Ni compra, ni vende, ni usa la cama |
| 4 | Agente | Un minuto después, `lune run tools/rehearse -- --after`: lee otra vez y compara |

## Qué se compara

El perfil de antes, pasado por las reglas del juego (`ProfileRules.migrate`), contra el que quedó guardado: versión, fecha de creación, cada bestia en su orden y con su
mutación, monedas, velocidad, renacimientos, mejoras, biomas, compras, códigos, colección, premios, ajustes y que estén todos los campos nuevos. Además: una bestia más, la
música apagada, dos entradas, ninguna sesión abierta, las copias de antes todavía en la lista y al menos una nueva.

## Qué no se ve aquí, y dónde se ve

| Qué pedían los ensayos viejos | Dónde |
|---|---|
| Una compra guardada y su efecto al volver | «Compra real», en el [bloque 4](../../docs/lanzamiento.md#4-probar-con-personas) |
| `Swamp` abierto al volver a otro servidor | «Salir y volver», en el mismo bloque |
| La bebida, el carro aparcado y el premio de un bioma cobrado una sola vez | Solo en las pruebas automáticas |
| Un perfil guardado por cada versión intermedia (2, 3…) | Ya no existe un juego que lo guarde. Las pruebas automáticas llevan un perfil de cada versión |

## Si algo sale mal

- **`--before` dice que el perfil ya es de la versión de hoy:** alguien entró con esa cuenta. Hace falta otra que no haya entrado desde antes; se cambia en `entorno.md`.
- **«We couldn't load your data»:** el perfil queda intacto. Se para y no se vuelve a entrar hasta saber la causa.
- **`--after` nombra algo perdido:** se para. Nadie escribe en el almacén para arreglarlo: reponer una copia lo decide el usuario.

## Resultados

Pendiente.
