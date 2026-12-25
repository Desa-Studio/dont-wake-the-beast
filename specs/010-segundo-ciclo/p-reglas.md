# 010 · P La cama de los sueños: reglas, guardado, ventana y aviso al volver

Rama `j3-casa`, con la cama de P1 unida ([p-cama.md](p-cama.md)). Fichas H25 y H30.

## Qué se quería

Que un niño deje a su bestia preferida en su camita, se vaya, y mañana entre corriendo a ver cuánto ha crecido.

## Cómo se juega

1. En `My Pen`, cada bestia que puede crecer tiene `Grow!` junto a `Follow me`. Una pulsación y duerme: la ficha pasa a `Bigger in 10m`.
2. La cama, tras la valla del fondo, la enseña roncando con lo que falta, a todos.
3. Al cumplirse la hora, dentro o fuera del juego, es un tamaño más grande. Al volver, lo primero que se lee es `Your Snorehorn woke up BIG!`, y después las monedas.

## Decisiones

D156 a D158, en [decisions.md](decisions.md). Y estas, menores:

| Id | Regla | Motivo |
|---|---|---|
| P-D07 | Se llama `Dream Bed` | `Big Nap` se confundía con la noche `LONG NAP!` |
| P-D08 | La hora de despertar vive dentro de la bestia, en hora Unix; con el jugador dentro cuenta el reloj del servidor | Vender otra cambia los puestos del corral: un índice apuntaría a la que no es |
| P-D09 | Al cargar, nadie espera más de lo que dura su siesta, diga lo que diga lo guardado | Un reloj que retrocede dejaría a la bestia dormida para siempre |
| P-D10 | La ausencia se paga a lo que el corral daba al irse | La cama solo cambia eso si despierta en las dos primeras horas; son pocas monedas y no hay cuenta que explicar |
| P-D11 | Acostar es una pulsación; despertar antes de tiempo, dos | Lo primero se deshace sin perder nada. Lo segundo tira las horas dormidas |
| P-D12 | `Grow!` se queda en gris con la cama ocupada, pero se puede pulsar y dice por qué | Un botón apagado sin explicación parece roto |

## Evidencia

- **Jugado en Studio el 2026-12-25**, con las reglas, la ventana y la cama juntas y siestas de prueba más cortas.
  - PC: una `Golden Thundernap` se acostó con una pulsación, roncó en su cama a la vista y a los 45 s justos salió `It's BIG!`, el aviso, y saltó al corral.
  - Entrada con 3 h de ausencia y la siesta cumplida: primero `Your Thundernap woke up BIG!` durante 2,9 s, después
    `Welcome back! Your pen made 3.2M coins! (2h max)`.
  - Teléfono (Galaxy A06 simulado): los dos botones se leen y se pulsan; con la cama ocupada, `Someone's asleep in there!`; `Wake up` pide confirmar.
- **Con el juego cerrado**, en pruebas de servidor: a las 7 h queda 1 h; a las 8, es `BIG` y el aviso llega una vez; volver otra vez no la hace crecer más.
- **No la pierde nada:** vender otra, renacer, ser la mascota elegida, un reloj cambiado, un campo roto, pedir dos veces lo mismo. Y dos clientes que piden
  cualquier cosa a la vez no dejan dos dormidas (`Bed.spec`, `RebirthKeeps.spec`, `tests/security`).
- **Perfil:** la versión 11 añade `dreamsDone` y, en la bestia, `wakesAt`. Los perfiles de las versiones 1 a 10 llegan enteros (`ProfileRulesV11.spec`).
- **Ritmo:** cada renacer, entre un 0 y un 1 % antes (D157).
- **Dos revisiones con contexto limpio**, sin nada bloqueante. Arreglado: la cama no decía por qué se negaba; con dos bestias iguales cambiaba la ficha
  equivocada; el corral lleno no se enteraba de quién dormía; y el aviso podía perderse si había muchos en cola.
- Lámina: `D:\desa-studio-trabajo\autonomo\galeria\p-reglas.png`.

## Qué falta

- **Verlo con guardado de verdad.** La copia de Studio no guarda perfiles: la vuelta se jugó con un perfil preparado. Hay que acostar una bestia en el universo
  de pruebas, salir 10 minutos y volver.
- Las 8 horas enteras, con un niño que vuelva al día siguiente.
- Sin jugar: mando, y las traducciones en pantalla.
- Si la petición de acostar se queda sin respuesta 8 s, un rechazo posterior de otra compra puede sacudir esa ficha. Solo es un gesto.
