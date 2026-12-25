# Ensayo del guardado: un perfil antiguo en el juego de hoy

- **Sustituye a** D64, D74, D79, D92 y D97, que nadie llegó a hacer: el juego de hoy lleva un perfil de la versión 1 a la 11 en una sola carga, así que se miran juntos.
- **Juego de pruebas:** `10785900567`. **Cuenta:** la del usuario que jugó D41 (`BR899C` en Studio, `148009906`), en [entorno.md](../../docs/entorno.md).
- **Estado:** pendiente. Pide la clave de lanzamiento (paso 4 de [lanzamiento.md](../../docs/lanzamiento.md)).
- **Pasa si** `tools/rehearse -- --after` termina sin problemas.

`tools/rehearse` **solo lee**, con una clave que solo puede leer el almacén `PlayerProfiles` del juego de pruebas.

## Pasos

| # | Quién | Qué |
|---|---|---|
| 1 | Agente | `lune run tools/rehearse -- --before`: lee el perfil y sus copias, comprueba que el juego de hoy lo abre **sin quitarle nada** y guarda la lectura en la carpeta `.git` común, que nunca se sube. Commit de `tools/launch-record.json`. **La cuenta del ensayo no entra en el juego hasta el paso 3** |
| 2 | Agente | Con el sí del usuario para esa vez, `lune run tools/publish -- staging`. Después no puede quedar ningún servidor viejo: si hay alguien jugando, panel → **Configurations → Server management → Restart Servers** |
| 3 | Persona | Cinco minutos, con la cuenta del ensayo. **Mira** que están sus bestias; **lleva una** a casa; **pisa la placa** de cobro; **apaga la música** en los ajustes; **sale** y espera un minuto; **vuelve a entrar**, mira que todo sigue igual y la música apagada, y **sale**. Ni compra, ni vende, ni cobra premios, ni usa la cama |
| 4 | Agente | Un minuto después, `lune run tools/rehearse -- --after`: lee otra vez y compara |

## Qué se compara

Dos veces. **Antes de publicar:** el perfil tal como está guardado contra lo que el juego de hoy haría con él; si le quita o le cambia algo, se para ahí. **Después de jugar:** ese resultado contra el que quedó guardado: versión, fecha de creación, cada bestia en su orden, con su
mutación y su tamaño, monedas (también las de la placa), velocidad, renacimientos, mejoras, biomas, compras, códigos, colección, premios pendientes y cobrados, metas, vendedor, bebida, ajustes y que estén todos los campos nuevos. Además: una bestia más (si cabía), la
música apagada, dos entradas, ninguna sesión abierta, la copia de antes todavía en la lista y al menos una nueva.

## Qué no se ve aquí, y dónde se ve

| Qué pedían los ensayos viejos | Dónde |
|---|---|
| Una compra guardada y su efecto al volver | «Compra real», en el [bloque 4](../../docs/lanzamiento.md#4-probar-con-personas) |
| `Swamp` abierto al volver a otro servidor | «Salir y volver», en el mismo bloque |
| Un carro roto, si ya conoció a la madre, y el premio de un bioma cobrado una sola vez | Solo en las pruebas automáticas |
| Un perfil guardado por cada versión intermedia (2, 3…) | Ya no existe un juego que lo guarde. Las pruebas automáticas llevan un perfil de cada versión |

## Si algo sale mal

- **`--before` dice que el perfil ya es de la versión de hoy:** alguien entró con esa cuenta. Hace falta otra que no haya entrado desde antes; se cambia en `entorno.md`.
- **`--before` dice que se guardó en esta hora:** Roblox escribiría encima de esa copia. Se espera a la hora siguiente.
- **«We couldn't load your data»:** el perfil queda intacto. Se para y no se vuelve a entrar hasta saber la causa.
- **`--after` nombra algo perdido:** se para. Nadie escribe en el almacén para arreglarlo: reponer una copia lo decide el usuario.

## Resultados

Pendiente.
