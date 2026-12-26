# BA · La puerta y los grupos que Roblox corta por tiempo

Línea de P1, rama `p1-puerta`. La sexta (e641759d) salió en rojo en GitHub porque una máquina lenta de Roblox pasó de los 300 s que deja por tarea.
El segundo intento, con el mismo commit, salió en verde.

## Cómo es

- Si Roblox corta un grupo por tiempo (`Error: Roblox task failed (DEADLINE_EXCEEDED)`), ese grupo corre una vez más y la suite sigue.
- La salida lo dice tres veces: al ocurrir, en la línea del grupo (`96 s, SECOND TRY: Roblox ended the first after 304 s`) y al final.
- No se repite nunca un grupo con una prueba en rojo, ni uno que falla por otra cosa.

## Decisiones

| Id | Regla | Motivo | Deshacerla |
|---|---|---|---|
| BA-D01 | Un solo reintento por suite | Dos máquinas lentas seguidas ya no son mala suerte: hay que verlo. El trabajo de GitHub pasa de 25 a 35 minutos, porque la suite (17) y un reintento (7) se quedaban a uno del corte | `MOST_AGAIN` en `CloudSuite` |
| BA-D02 | El grupo que Roblox pierde de vista (600 s) no se repite | No se sabe si sigue corriendo, y su espera ya gasta diez minutos | `TIME_UP` en `CloudSuite` |
| BA-D03 | Grupos de 50 archivos: 13 en vez de 9 | El peor baja de 206 a 109 s. La suite entera tarda 16 minutos, uno o dos más. Con grupos aún menores, el reintento no cabría | `FILES_PER_GROUP` |
| BA-D04 | `Layouts` y `LayoutsPanels`, en dos mitades cada uno | Eran 69 s en un archivo, y un archivo no se puede repartir. Una prueba comprueba que no se pierde ningún plano | `LayoutRun.half` |
| BA-D05 | 15 s por prueba, no 30 | Con 30, seis pruebas colgadas mataban un grupo sin decir cuáles. Con 15 hacen falta doce. La más lenta sin tope propio tarda 3,7 s, y 7,2 en una máquina a tirones | `testTimeout` |

## Evidencia

- **Con una tarea de verdad:** una prueba que dormía 400 s. Roblox la cortó a los 331 s contados desde aquí, se repitió sola, pasó en 13 s y el código fue 0.
- **Pruebas de la herramienta:** 205 en verde. Seis de las del reintento estaban en rojo antes del cambio.
- **La suite entera en los 13 grupos nuevos, en la nube:** 6050 en verde y 37 saltadas; de 42 a 109 s por grupo, 957 s en total.
- **Con fotogramas lentos a propósito y el tope de 15 s:** 1692 en verde (interfaz, foco, bestias y `playtest`).
- Una revisión con contexto limpio: ninguna vía por la que una prueba que falla siempre acabe en verde.

## Lo que hay que saber

- **Lo que se pierde:** si una prueba falla solo a veces y falla justo en el intento que Roblox corta, no queda registro. Roblox no devuelve resultados
  de una tarea cortada.
- **El tiempo va justo:** puerta de unos 17 minutos más un reintento de 7 son 24, y el flujo se corta a los 25. Conviene subirlo a 35 en `ci.yml`. No se ha tocado.
- De paso: `Input.release` esperaba 10 s a que algo no pasara, desde que AR subió el tope de `Stage`. Ahora son diez fotogramas. `HudLayout` y
  `CleanScreen` tenían 20 s, poco para una máquina tres veces más lenta: ahora 60.
