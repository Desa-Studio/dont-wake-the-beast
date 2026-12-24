# 006 · Siguiente paso y barra de renacer

Aprobada por el usuario el 2026-12-24: «Guiar tras el tutorial. Hago H02 y H03: siguiente paso a la vista y barra de renacer».
Sale de los hallazgos H02 y H03 de `desa-studio/docs/referencias-juegos-2026-12-24/hallazgos.md`.

## Por qué

El tutorial guía seis pasos y se despide. Desde ahí, hacia el minuto 2, nadie propone nada, y el primer renacimiento llega sobre el 15.
El jugador nuevo tiene que saber siempre qué hacer ahora y cuánto le falta para lo grande.

## Qué se construye

**Línea de objetivo.** Un solo objetivo a la vez, arriba al centro, donde el tutorial daba sus instrucciones.

- Dice qué hacer, con icono, barra y cuánto lleva. Al tocarla, la flecha y las flechas del suelo llevan al sitio.
- Si el sitio es un puesto y el jugador ya está al lado, o lleva la carreta enganchada, tocarla abre la ventana.
- Cumplido, se vuelve un botón verde con su premio. Al tocarlo se cobra y sale el siguiente.
- Son trece, en orden, desde el final del tutorial hasta abrir `Canyon`. Lo que el jugador ya tiene cuenta.
- Premio: lo que hace el corral en 30 s, con 50 monedas como mínimo.
- Cuando el jugador puede renacer, y no tiene un premio por cobrar, la línea lo dice y lleva al puesto.

**Barra de renacer.** Bajo el contador de `Speed`: icono, barra y `Rebirth 74%`.

- La cifra es la peor de las dos partes que pide el renacimiento, `Speed` y monedas.
- Con todo cumplido dice `Ready!` y late. Tras el décimo renacimiento desaparece.

Las dos salen cuando termina el tutorial y se esconden con una bestia encima.

## Los trece objetivos

| N.º | Texto | Se cumple con | Lleva a |
|---|---|---|---|
| 1 | `Bring home 4 beasts` | 4 bestias en el corral | la bestia dormida más cercana |
| 2 | `Reach 300 Speed` | 300 de `Speed` | la caminadora |
| 3 | `Buy 3 upgrades` | 3 niveles de mejora | `Upgrades` |
| 4 | `Reach 1,000 Speed` | 1.000 de `Speed` | la caminadora |
| 5 | `Bring home an Epic` | una `Epic` o mejor en el índice | una `Epic` dormida |
| 6 | `Bring home 8 beasts` | 8 bestias en el corral | la bestia dormida más cercana |
| 7 | `Rebirth: new treadmill!` | 1 renacimiento | `Rebirth` |
| 8 | `Unlock Swamp` | `Swamp` abierto | `Biomes` |
| 9 | `Reach 800 Speed` | 800 de `Speed` | la caminadora |
| 10 | `Haul a Swamp beast home` | una especie de `Swamp` en el índice | una bestia de `Swamp` |
| 11 | `Rebirth again: a cart!` | 2 renacimientos | `Rebirth` |
| 12 | `Upgrade your cart` | un nivel de `Cage` o `Suspension` | `Upgrades` |
| 13 | `Unlock Canyon` | `Canyon` abierto | `Biomes` |

Un renacimiento quita `Speed` y mejoras. Los objetivos 1 a 6 cuentan como cumplidos desde el primero, el 9, desde el segundo, y
el 12, desde el tercero: nadie repite lo que ya pasó.

## Límites

- El servidor comprueba el objetivo al cobrar y calcula el premio. El cliente solo dice cuál cobra.
- En teléfono, en casa, la línea y la barra se suman a los tres botones y dos contadores de la spec 005. Nada más.
- Todo lo que se toca mide 44 px o más, y nada se monta con nada en los cuatro aparatos de `Layouts`.
- Quedan fuera las misiones diarias (D26 de la 001), los sonidos nuevos y los demás hallazgos.

## Criterios de aceptación

| Id | Criterio |
|---|---|
| C01 | Al acabar el sexto paso del tutorial, el primer objetivo sale en menos de 1 s (sin contar el aviso de despedida, que habla antes) |
| C02 | Quien ya tiene 300 de `Speed` cuando le toca ese objetivo lo ve cumplido y lo cobra |
| C03 | Con una bestia encima no se ven ni la línea ni la barra |
| C04 | Al salir y volver sigue en el mismo objetivo; un premio no se cobra dos veces |
| C05 | Con 1.000 de `Speed` y 20.000 monedas la barra dice `50%`; con 2.000 y 5.000, `25%`; gastar monedas la baja al momento |
| C06 | Tras el décimo renacimiento la barra desaparece |
| C07 | Tocar la línea lleva al sitio correcto, y la guía se va al llegar |
| C08 | Un perfil de la versión 6 entra con todo lo suyo y empieza en el objetivo 1 |
| C09 | Se ve y se toca bien en iPhone 7, iPhone 17 Pro, tableta y PC |
