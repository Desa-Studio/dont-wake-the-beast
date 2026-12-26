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
| BA-D06 | Los tipos de Roblox, fijados en `types/` con la versión de `luau-lsp` en el nombre | GitHub se puso en rojo a los 60 s porque la descarga dio 503 tres veces. Pesan 851 KB y su licencia es MIT, que va al lado. No van en `vendor/`, que se monta en el juego | Volver a `Download` en `tools/check` |
| BA-D07 | Un aviso del analizador hace fallar la puerta | `Format.clock` estaba definida dos veces, ganaba la peor y el aviso pasaba sin verse. `ForRange` queda apagada: sus cuatro avisos eran bucles desde 0 a propósito | `lintErrors` y `lint` en `.luaurc` |
| BA-D08 | Un grupo que cae porque `apis.roblox.com` da 5xx, 429 o corta la conexión se repite a los 30, 60 y 120 s, tres veces como mucho en toda la suite | La décima murió a los 5 s con un 503 sin correr ninguna prueba. Un corte de más de tres minutos y medio hay que verlo | `SERVICE_WAITS` en `CloudSuite` |
| BA-D09 | No se repite más cuando lo perdido en grupos caídos y esperas pasaría de 12 minutos | La suite tarda 16 y GitHub corta a los 35. Así casi siempre sale rojo con su motivo y no por un corte mudo de GitHub; si además el último intento se cuelga diez minutos, puede cortar antes | `MOST_LOST_SECONDS` |

## Evidencia

- **Con una tarea de verdad:** una prueba que dormía 400 s. Roblox la cortó a los 331 s contados desde aquí, se repitió sola, pasó en 13 s y el código fue 0.
- **Pruebas de la herramienta:** 205 en verde. Seis de las del reintento estaban en rojo antes del cambio.
- **La suite entera en los 13 grupos nuevos, en la nube:** 6050 en verde y 37 saltadas; de 42 a 109 s por grupo, 957 s en total.
- **Con fotogramas lentos a propósito y el tope de 15 s:** 1692 en verde (interfaz, foco, bestias y `playtest`).
- Una revisión con contexto limpio: ninguna vía por la que una prueba que falla siempre acabe en verde.

## Lo que hay que saber

- **Lo que se pierde:** si una prueba falla solo a veces y falla justo en el intento que Roblox corta, no queda registro. Roblox no devuelve resultados
  de una tarea cortada.
- De paso: `Input.release` esperaba 10 s a que algo no pasara, desde que AR subió el tope de `Stage`. Ahora son diez fotogramas. `HudLayout` y
  `CleanScreen` tenían 20 s, poco para una máquina tres veces más lenta: ahora 60.

## Lo que la puerta baja por red (2026-12-26)

| Qué | ¿Red? | Qué se hace |
|---|---|---|
| Tipos de Roblox (`luau-lsp`) | Ya no | BA-D06. Si `rokit.toml` sube `luau-lsp` y el archivo no, falla en los tipos y da la orden que lo trae |
| API de Roblox (Selene) | No | `roblox.yml`, desde f5c57c05 |
| Tipos de Lune (`lune setup`) | No | Van dentro del binario de Lune |
| Rokit y las siete herramientas | Sí, en cada pasada de GitHub, unos 3 s | Se deja. La acción trae una caché (`cache: true`) para las herramientas, sin usar |
| Paquetes (`wally install`) | Sí, en cada pasada de GitHub, unos 5 s | Se deja |
| Pruebas en la nube | Sí | Es la propia prueba |

En las últimas 200 pasadas de GitHub hay 39 rojos, todos en el paso de la puerta: ninguno al instalar Rokit ni los paquetes.

Comprobado con `tools/check`, sin la suite: sin nada en `.cache/`, los tipos salen limpios; con `luau-lsp` cambiado a 1.71.0, falla
en los tipos en 3 s y dice qué archivo falta. El archivo es idéntico al de la etiqueta 1.70.1 (mismo hash de git).

## Cuando `apis.roblox.com` no contesta (2026-12-26)

- **No se repite nunca** si el grupo acabó con una prueba en rojo, si escribió cualquier resultado, aunque esté a medias, o si el error no
  se arregla solo (401, 404) o no se reconoce. Tampoco el grupo que Roblox pierde de vista (BA-D02).
- **La salida lo dice** al caer (`HTTP 503 from apis.roblox.com after 5 s, without a result of any test. Again in 30 s.`), en la línea del grupo
  y al final.
- **Los textos son los de verdad:** el de la pasada 51978214229 y los de `jest-roblox` 0.4.12 contra un servidor falso que daba 503, 500, 429,
  401 y 404 o cortaba la conexión, al subir el lugar, al crear la tarea y al preguntar por ella. Si se sube `jest-roblox`, hay que volver
  a mirarlos: un texto que cambie no se repite, sale rojo como antes.
- **De punta a punta:** con `jest-roblox` de verdad, un primer intento contra el servidor falso (503) y el segundo contra Roblox: 16 pruebas
  en verde, código 0, 50 s.
- **Lo que se pierde:** si el servicio falla cuando las pruebas ya habían corrido, su resultado no llega. Una que falla siempre
  vuelve a fallar; una que falla a veces puede no verse.
