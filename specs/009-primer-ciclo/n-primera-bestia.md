# 009 · N La primera bestia, más cerca; y a quién cuenta `Meadow`

Rama `x1-rojo`. Dos cambios pequeños del servidor, cada uno en su commit.

## Qué se quería

1. Que unas cuentas quietas no multipliquen las bestias de otro en `Meadow`.
2. Que el primer viaje de un jugador nuevo se acorte unos 4 s por trayecto, sin mover los demás viajes ni la ruta de las flechas.

## Decisiones

| Id | Regla | Motivo | Deshacerla |
|---|---|---|---|
| N-D01 | Los 45 s que tarda en volver una bestia de `Meadow` se reparten entre quienes han cogido una bestia de `Meadow` en los últimos 3 minutos y siguen en el servidor; quien captura cuenta siempre. Sustituye a T7-D03, que contaba a todos | Una cuenta quieta no caza | `huntersAt` en `Beasts/Population`; `HunterSeconds` en `Config/Trip` |
| N-D02 | A cada jugador que aún no ha cogido ninguna bestia se le pone una `Common` propia en `Meadow`, a 40 studs de la entrada, normal y sin mutación. La flecha le lleva a ella | Aparte de los puestos de siempre, que no se mueven ni gastan otro azar | `layFirst` en `CrossCutting/Tutorial`; `FirstAlong` en `Config/Tutorial` |
| N-D03 | Cualquiera puede llevársela. Si pasa, no hay otra en ese servidor, aunque salga y vuelva: la flecha le lleva a la más cercana, como antes | Si se repusiera, una cuenta nueva serviría de despensa | `robbed` en `Tutorial` |
| N-D04 | Se quita si su dueño coge otra o se va, y la estrella no cae en ella | Una bestia mutada y anunciada a todos atraería a los demás | `laidFor` en `StarRules.canFall` |
| N-D05 | Está pasada la mitad de los baches, entre dos filas, y no antes de todos | Antes de los baches ahorra 6 s, y el jugador llegaría a la segunda bestia sin haber pisado uno | `FirstAlong` |

**Se acepta:** quien coge una bestia de `Meadow` cada 3 minutos cuenta, aunque la suelte. Ya no es una cuenta quieta.

## Medidas

El camino con las reglas de las flechas, media de 8 parcelas y 12 semillas: unos 59 studs menos por trayecto, 3,7 s andando a la velocidad de un jugador nuevo.

Jugadores activos, 45 minutos, en segundos:

| | T7-D03, antes | N-D01 solo | Con la primera bestia |
|---|---|---|---|
| Ocho: primer renacimiento, mediana (semillas 1 a 8) | 1.025 | 1.027 | 1.051 |
| Ocho: en plazo | 46 de 64 | 44 de 64 | 36 de 64 |
| Ocho: mediana (semillas 9 a 16) | — | 1.052 | 1.043 |
| Ocho: en plazo | — | 37 de 64 | 38 de 64 |
| Solo: mediana (semillas 1 a 8) | 958 (cinco semillas) | 965 | 972 |
| Uno activo y siete quietos | — | 965 | 969 |

- **Con siete cuentas quietas se juega como solo.**
- **La primera bestia no mueve el ritmo:** en un grupo de semillas sale algo más lento y en el otro algo más rápido. Es suerte de cada partida.
- **Tres, cinco y diez minutos dan lo mismo;** queda el más corto.
- **Bestias dormidas a la vez en `Meadow`:** 13 como mucho mientras se juega, y hasta 8 más en el instante en que entran ocho nuevos a la vez.

## Evidencia

- Pruebas nuevas, en rojo antes: `PopulationCrowd` y `TutorialFirst`.
- Revisión con contexto limpio: sus tres hallazgos importantes están arreglados (reponerla al volver, la estrella y esta nota).
- **Nube, con `tanda-1` unida (2026-12-25):** 1.062 pruebas en verde de tutorial, bestias, viaje, estrella, seguridad, objetivos, balance y jugadores falsos. Tipos y arquitectura limpios.
- **Studio, en PC, con un perfil nuevo en la parcela 1:** 164 studs y 9,9 s hasta la bestia, por los 248 que había hasta la más cercana. La coge con `E`, vuelve en 13,6 s y la entrega; en su
  sitio no aparece otra y las cinco de siempre siguen donde estaban. Sin errores del juego en la consola. El personaje lo movió un guion por la ruta de las flechas.

## Qué falta

- Verlo en el teléfono simulado y con varios jugadores nuevos a la vez. No cambia nada de la pantalla.
- En la parcela 1 la bestia duerme junto a una seta grande. Se ve al llegar; desde lejos la señala la flecha.
