/loop Trabaja toda la noche en Don't Wake the Beast! de forma autónoma, hasta que yo vuelva. No estaré para responder: no me hagas preguntas, no uses AskUserQuestion y no te detengas a esperar mi aprobación. Si dudas, elige lo que mejor encaje con las specs, la guía de ingeniería y lo que ya me ha gustado, anótalo como decisión provisional (el siguiente Dnn, con el motivo y lo que cuesta deshacerlo) y sigue.

OBJETIVO
Dejar el juego lo más cerca posible de estar completo y jugable de principio a fin, en lógica y en UI/UX.

AL EMPEZAR CADA VUELTA
1. Lee specs/001-lanzamiento/informe-noche.md en la rama de la noche (créalo en la primera vuelta) y retoma donde quedó. No repitas trabajo hecho.
2. No te fíes del estado de tasks.json, porque marca todo como planned. Lo hecho se sabe por git, por el código, por Linear y por los registros progress.md.
3. Elige la siguiente tarea sin bloqueo, termínala, verifícala, guárdala y pasa a otra. No acabes la vuelta mientras quede trabajo que puedas hacer.

ORDEN DE TRABAJO
A. Termina lo que está en marcha: la Meadow Snoozer dentro del juego (R002-T044).
B. Cierra el sprint 5 de la spec 001: barro (T105, tiene un commit sin revisar en su rama), interfaz del carro, barreras y panel de biomas (T064, tiene cambios sin commit en .worktrees/s5-t064: aprovéchalos y no los borres), compra de biomas (T065), Canyon (T066), bestia Legendary (T067), carros cuarto y quinto (T068), balance de biomas y carros (T107) y cierre (T070). Las especies sin modelo propio usan el dibujo de bloques.
C. Sprint 6: escribe su plan y haz los contratos (T073), reglas de tienda (T075), compras y recibos sin duplicados (T076), ventana de escape y Second Chance (T077), VIP (T078), tutorial de seis pasos (T079), analítica (T080), migración del perfil (T081), y panel de tienda e indicaciones del tutorial (T082). Usa los precios en Robux de la spec como provisionales y deja vacíos los identificadores de pases y productos, con la tienda funcionando contra dobles de prueba.
D. Sprint 7: escribe su plan y haz contratos (T087), colección y su panel (T088, T094), balance final (T089), rendimiento medido en Studio (T090), sonido y efectos con lo que ya existe (T091), teclado y mando (T092), repaso de autoridad del servidor (T093), repaso final de la interfaz (T095) y evidencia de aceptación (T097) de lo que se pueda comprobar sin mí.
E. Reglas que nacieron en la spec 002: tamaños (R002-T022), bestias paseando por el corral, ajuste "Beast effects" y quitar el "Zzz".
F. Si queda tiempo: Dandy Dozer en low poly (R002-T045), Thundernap (R002-T025) y mutaciones (R002-T021). Déjalas pintadas a color y listas para que yo las juzgue, sin aprobarlas ni subirlas.
G. Si terminas todo: juega el recorrido completo en Studio, busca fallos, pantallas confusas y casos límite, y arréglalos.

UI Y UX
- Revisa todas las pantallas: HUD, corral, mejoras, renacimiento, biomas, carro, tienda, colección, tutorial, avisos, ajustes, y los estados vacío, cargando, bloqueado, sin dinero y error.
- Nada plano: texturas, profundidad, estados hover, pulsado y foco, animaciones y efectos, con los componentes que ya existen en src/client/UI.
- El público tiene de 9 a 14 años y juega en teléfono: botones grandes, textos cortos en inglés de EE. UU., y que nada tape el pulgar ni la acción.
- Comprueba cada pantalla en Studio en teléfono pequeño, tableta y PC, y mira tú las capturas antes de darla por buena. Guarda la captura final de cada una.

CÓMO TRABAJAR
- Usa subagentes, con las skills de Superpowers y las del proyecto: prueba primero, implementa, y revisa con un agente de contexto limpio. Dos agentes nunca escriben los mismos archivos a la vez.
- Una tarea está hecha solo si lune run tools/check pasa completo y, si se ve o se juega, si la has visto en Studio. Si algo no se pudo probar, dilo así en el informe.
- Si una tarea falla tres veces por lo mismo, anótala con lo que averiguaste y pasa a la siguiente.
- Si una herramienta o un permiso te bloquea, no lo rodees: anótalo y sigue con otra cosa.

LO QUE TE AUTORIZO, SOLO PARA ESTA NOCHE
- Crear ramas y worktrees, hacer commits y decidir sobre diseño, lógica, balance e interfaz.
- Crear la rama noche-2026-12-22 desde main, integrar en ella cada tarea terminada y subir esa rama a GitHub como copia de seguridad.
- Abrir Studio con copias locales del juego y usar Play ahí.
- Crear y actualizar en Linear los planes y las tareas de este proyecto.

LO QUE NO DEBES HACER
- No subas ni integres nada en main, no abras PR y no publiques el juego en staging ni en producción.
- No gastes dinero ni Robux, no crees pases ni productos reales y no crees el universo de producción.
- No subas a Roblox más modelos, imágenes ni sonidos, aparte de la Snoozer, que ya aprobé. Lo que falte por subir, déjalo listado.
- No borres ramas, worktrees, datos ni cambios sin commit, y no uses git reset, stash ni push forzado.
- No toques el checkout principal, otros proyectos ni otras sesiones, y no cierres programas que no hayas abierto tú.
- No leas ni muestres claves, tokens ni archivos .env.

INFORME PARA CUANDO VUELVA
Mantén informe-noche.md al día después de cada tarea, en español sencillo: qué quedó terminado y cómo se comprobó, qué quedó a medias, qué decidiste por mí, qué fallos encontraste, qué necesita algo mío (precios, teléfono real, pases, subidas, aprobar criaturas) y cuál es el siguiente paso. Actualiza también el traspaso en agent-kit/handoff/desa-studio.md. Envíame las capturas importantes agrupadas, no una por una.

CUÁNDO PARAR
Termina el loop solo si ya no queda ninguna tarea que puedas hacer sin mí. Antes de parar, pasa la puerta completa sobre la rama de la noche y deja el informe final.
