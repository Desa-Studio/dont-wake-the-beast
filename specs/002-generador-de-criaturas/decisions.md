# Decisiones de la spec 002 · Generador de criaturas

Tomadas el 2026-12-13. D01 a D52 son del usuario: con sus palabras, o recomendaciones del agente
que aprobó en la entrevista de 46 preguntas (P1 a P46). D53 a D65 son del constructor; el usuario las
aprobó con la spec el 2026-12-13.

## Del usuario

| Decisión | Regla | Origen |
|---|---|---|
| D01 | Estilo: vóxel de tacos en la línea de los jefes del Stud Voxel Pack; nada infantil ni de dibujo animado. Las interfaces no cambian. Modifica D17 de la spec 001 para las bestias. | Sus palabras. Pidió primero «no vóxel, más realista»; lo fijó tras ver los ejemplos del pack. |
| D02 | El generador es propio. El pack es referencia de técnica y de aspecto. | Sus palabras: «Necesitamos nuestro generador propio». |
| D03 | Primero el generador: el trabajo de bestias del juego espera. Los otros dos desarrolladores siguen con lo del sprint 5 que no depende del aspecto. | Sus palabras y P32. |
| D04 | El generador hace solo bestias, animales o criaturas para Roblox. | Sus palabras. |
| D05 | Toda bestia tiene una animación de dormida o de reposo antes de que el jugador la agarre. | Sus palabras. |
| D06 | Dentro de una especie hay tamaños distintos: la grande pesa más, genera más monedas y cuesta más llevarla. | Sus palabras. |
| D07 | La común del prado es algo más pequeña que un personaje de Roblox. | Sus palabras. |
| D08 | La skill y el generador se mejoran poco a poco, con cada modelo. | Sus palabras. |
| D09 | Se construye para este juego, pero general por diseño: nada del juego vive dentro del generador salvo la exportación. | P1. |
| D10 | Lo maneja cualquier agente del equipo; la skill vive en el repositorio y no depende de una herramienta. | P2. |
| D11 | Una sola receta esculpida para todas las bestias; las pequeñas llevan menos ladrillos, no otro estilo. | P3. |
| D12 | Cuerpo serio, sueño gracioso: el humor sale de cómo duermen. | P4. |
| D13 | La base de una criatura puede ser cualquier cosa, no siempre un animal real. | P5, corregida por el usuario. |
| D14 | Un rasgo que brilla por bestia, más intenso cuanto más rara. Dormida, ojos cerrados; los ojos solo brillan al despertar. | P6. |
| D15 | El tamaño crece con la rareza, hasta unas dos veces y media un personaje en las Legendary. Cómo se lleva en brazos lo resuelve el agente y lo enseña. | P7. |
| D16 | Tres tamaños por especie: pequeña (−20 %), normal y grande (+25 %). | P8. |
| D17 | Cada mutación cambia la paleta y añade un rasgo de forma (Golden: placas doradas; Crystal: púas de cristal; Shadow: cuerpo oscuro con humo), desde la misma ficha. | P9. |
| D18 | Animaciones: dormir, inquieta, despierta, reposo y correr. D39 añade caminar. | P10. |
| D19 | Lo que pueda sobrecargar un dispositivo es un ajuste que se desactiva, para no afectar al rendimiento del jugador. | P11, corregida por el usuario. |
| D20 | Se revisa con una lámina de todas las vistas y un GIF por animación. La página interactiva queda para después. | P12. |
| D21 | El aspecto de cada criatura lo aprueba solo el usuario. | P13. |
| D22 | Los nombres de las especies de hoy se quedan; cada diseño interpreta el suyo. | P14. |
| D23 | El agente propone el bestiario de las 15 especies, una línea por criatura, y el usuario lo corrige antes de modelar. | P15. |
| D24 | Permisos permanentes dentro de esta spec: ejecutar Blender y el generador, hacer commits, integrar en `main`, subir modelos a Roblox y subir el plan a Linear, sin pedir permiso cada vez. Lo único que espera al usuario es la aprobación del aspecto. | P16 y P44, ampliada por el usuario: «Tienes la autorización para hacerlo todo tú». |
| D25 | Sin fecha para el generador: avanza por hitos de calidad. El lanzamiento se vuelve a planificar cuando las cuatro bestias de Meadow estén dentro del juego. | P17. |
| D26 | Formas de cuerpo de la primera versión: cuadrúpedo, bípedo, reptante y masa sin patas. Alas, tentáculos y varias cabezas llegan con las Legendary. | P18. |
| D27 | Un tema por bioma. Meadow: pasto y madriguera. Swamp: anfibios, reptiles y barro. Canyon: acorazadas, roca y hueso. Legendary: las míticas, una por bioma. | P19. |
| D28 | Colmillos, garras, púas, ojos que brillan y hueso a la vista, sí. Sangre, heridas y vísceras, no. | P20. |
| D29 | Ajuste «Beast effects» con Auto, High y Low. En Low se apagan partículas, halo del brillo y animación de las lejanas; el modelo es el mismo. Auto elige según el dispositivo. | P21. |
| D30 | Dormir: respira, ronca con una burbuja y a veces se sacude, en una de cuatro posturas (ovillo, panza arriba, cabeza sobre las patas, de pie). Sin «Zzz»: una bestia quieta duerme, es la lógica del juego. | P22, corregida por el usuario. |
| D31 | La rareza se nota por el tamaño y por cuánto brilla. Sin etiquetas flotantes ni auras. | P23. |
| D32 | Los tamaños se hacen estirando el modelo; se acepta que los tacos de la grande se vean algo mayores. | P24. |
| D33 | Tres mutaciones (Golden, Crystal, Shadow), visibles con la bestia dormida. | P25. |
| D34 | La primera criatura es la Meadow Snoozer. | P30. |
| D35 | Criterio de rendimiento mientras no haya teléfono real: Galaxy A06 simulado en Studio a 30 fotogramas por segundo con el peor caso a la vista. Se repite en un teléfono real cuando el equipo lo elija. | P31. |
| D36 | Sin contorno negro, ni en el juego ni en las láminas: la lámina enseña lo que verá el jugador. | P33. |
| D37 | Cuerpos de tonos naturales y algo apagados; el color vivo se reserva para el rasgo que brilla. | P34. |
| D38 | Ojos al despertar: hundidos, de un solo color brillante, con ceño, sin pupila ni destellos. Dormida, una línea cerrada. | P35. |
| D39 | En el corral las bestias están despiertas y caminan por todo el corral. Añade la animación de caminar. | P37, corregida por el usuario. |
| D40 | Un GIF más con la criatura dando la vuelta completa. | P38. |
| D41 | El usuario pide una criatura de dos formas: pide ideas al agente, o da una referencia mucho más completa que una línea. | P40, corregida por el usuario. |
| D42 | Tres puertas de aprobación por criatura: la línea del bestiario, la silueta esculpida en gris y la versión con color y animaciones. | P28. |
| D43 | Al usuario le llega solo la versión que el agente da por buena, junto a la anterior para comparar. | P29. |
| D44 | Una corrección general se escribe como regla en la skill y se le enseña al usuario en una línea; una particular se queda en la ficha. | P42. |
| D45 | Se registra cuántas rondas necesita cada criatura hasta la aprobación; la meta es que cada una necesite menos que la anterior. | P43. |
| D46 | Una criatura hasta aprobar la primera; después, hasta tres en paralelo. | P41. |
| D47 | Las reglas del tamaño en el juego (peso, monedas, frecuencia) se deciden en la spec 001 con la simulación de balance. | P45. |
| D48 | Sin variedad entre individuos en la primera versión. | P46. |
| D49 | Sin imágenes de concepto obligatorias: la silueta en gris hace ese papel. Una referencia del usuario manda sobre todo lo demás. | P39. |
| D50 | El generador saca un retrato por criatura y por mutación. Usarlo en la interfaz se decide después. | P26. |
| D51 | El sonido queda fuera del generador. | P27. |
| D52 | El contraste entre las bestias esculpidas y el mundo de bloques lisos se acepta por ahora. | P36. |

## Del constructor

| Decisión | Regla | Motivo | Coste si es un error |
|---|---|---|---|
| D53 | Dos niveles de dibujo: de cerca, piezas y animación; de lejos o en Low, una sola pieza con la pose congelada. | El peor caso son unas 120 bestias a la vista (cuatro corrales de 30 más las del campo). | Se ajusta la distancia de cambio o se quita el nivel lejano. |
| D54 | Presupuesto de partida: ocho piezas y 5.000 triángulos por criatura de cerca, una textura de taco de 512 px compartida y el color en los vértices. La prueba P2 lo mide y lo fija. | Regla 8 de rendimiento de la guía. | Se cambia la resolución de la rejilla y se regeneran las criaturas. |
| D55 | La ficha es la verdad: un archivo por criatura con medidas en studs, anatomía, paleta, huesos, postura de dormir y animaciones. Una imagen de referencia se traduce a la ficha. | Sin ficha numérica no hay generación repetible. | Ninguno. |
| D56 | El generador mide lo medible (altura frente al personaje, proporción cabeza/cuerpo, colores, triángulos, piezas) y no entrega una criatura que incumpla una regla de la skill. | Ahorra rondas al usuario. | Una regla mal escrita bloquea criaturas válidas; se corrige la regla. |
| D57 | `Stir` sustituye al giro de cuerpo entero de hoy. Todas las animaciones se repiten en bucle salvo `Awake`. El cambio entre dos se funde en 0,2 s. | Coherencia con el juego actual. | Bajo: son datos. |
| D58 | Las mutaciones son piezas añadidas a la criatura base más un cambio de color hecho en el cliente. Si el tinte no funciona sobre el color de los vértices, P2 decide la alternativa. | Evita triplicar las mallas subidas. | Hay que subir un juego de mallas por mutación. |
| D59 | El modelo nace centrado en el cuerpo del servidor y mirando al frente. El tamaño del cuerpo sale de la ficha; con el tamaño de la bestia se escalan juntos dibujo y cuerpo. | Evita rehacer fichas. | Se recolocan los modelos. |
| D60 | «Idéntica» significa misma rejilla de ladrillos y mismos datos exportados. Un cambio del generador que los altere es una regresión; cambiar de versión de Blender no. | Define qué protege la prueba de regresión. | Ninguno. |
| D61 | El dibujante de criaturas del cliente es de esta spec: Luau estricto, con pruebas y bajo `lune run tools/check`. | Sin él H1 no llega al juego. | Ninguno. |
| D62 | Las mallas las sube el agente por Open Cloud a la cuenta donde están los iconos, por tandas, cuando una criatura pasa su tercera puerta. | D24. | Una malla rechazada por moderación se regenera. |
| D63 | Sin código del pack: todo se escribe desde cero. Sus ejemplos se miran y no se redistribuyen. | El pack no trae licencia (auditoría, informe 03). | Ninguno. |
| D64 | Generador, fichas, skill y resultados aprobados viven en este repositorio. Las versiones intermedias se quedan fuera de git. | D09 y D10. | Ninguno. |
| D65 | Una criatura es un conjunto de piezas rígidas, una por hueso, que el cliente mueve con los datos de cada animación. Sin piel y sin `Humanoid`. | Regla 1 de rendimiento de la guía; es como el juego dibuja ya las bestias. | Las articulaciones se ven cortadas al doblarse mucho; la alternativa es malla con piel, que P2 puede medir. |

## De la prueba P2

Medidas y decididas el 2026-12-13 en el [ensayo P2](trials/P2-camino-a-roblox.md) (R002-T004 y
R002-T005). Son del constructor.

| Decisión | Regla | Qué confirma o cambia | Evidencia |
|---|---|---|---|
| D66 | Las piezas rígidas siguen, sin confirmar todavía. Idea a probar con la primera criatura real: que la pieza hija repita una capa de ladrillos de su padre, para tapar la articulación. El usuario lo juzga en su segunda puerta. | Mantiene D65 como hipótesis | Pata a 60° y cabeza a 35°: no se abre hueco, pero asoma la esquina de una caja; con cajas simples no se puede juzgar más |
| D67 | Topes de partida, **no medidos**: hasta 8 piezas y 5.000 triángulos por criatura de cerca (los de D54), 2.000 en su versión de una pieza y 40 criaturas animadas a la vez. Se confirman o se cambian en S2, con la primera criatura real, y en un teléfono. | Mantiene los números de D54 como provisionales y cambia su razón: las llamadas de dibujo no son el límite | 720 piezas = 9 llamadas. La prueba usó un modelo de 6 piezas y 80 triángulos: no dice dónde está el límite |
| D68 | Dos niveles de dibujo, con el cambio a 60 studs de partida. El nivel lejano es una malla propia de una pieza. | Confirma D53 | A 60 studs se mueven 50 de 120 copias y el paso baja de 1,20 a 0,51 ms |
| D69 | Una mutación se hace con mallas propias para las piezas que cambian de paleta, más piezas añadidas. El recoloreado plano con `SurfaceAppearance` (un solo color, con tacos) queda como alternativa barata, que el usuario verá en S3. | Cambia D58: el tinte en el cliente no sirve | `MeshPart.Color` no actúa con textura; `SurfaceAppearance.Color` borra el color de los vértices |
| D70 | Hasta tener un teléfono real, una criatura «cabe» si cumple D67. Los fotogramas por segundo medidos en Studio no se usan. | Cambia D35: el simulador solo cambia el tamaño del visor, no la potencia | Los fotogramas por segundo no dependieron de la variante |
| D71 | Los modelos se suben al grupo `592844336`, dueño del laboratorio, no a la cuenta de los iconos. En S2 se comprueba que el juego de pruebas, que es de usuario, carga esas mallas. | Precisa D62 | La subida con `userId` da 403; con `groupId` se acepta |
| D72 | Reglas de exportación: color de los vértices guardado en bytes de la paleta, sin gamma; modelo girado media vuelta; una unidad = un stud; taco blanco que solo oscurece. Al llegar: anclar las piezas. El `Color` blanco y el material `SmoothPlastic` son los de las capturas, no una regla probada: al llegar el modelo pareció que el `Color` gris por defecto lo oscurecía, y en la prueba de tinte cambiar el `Color` no hizo nada. Se aclara en S2. | Nueva | Segunda subida, recurso `78291615357014` |

## Del plan de S2

Tomadas el 2026-12-13 al escribir [plan-s2.md](plan-s2.md) (R002-T006). Son del constructor.

| Decisión | Regla | Motivo | Coste si es un error |
|---|---|---|---|
| D73 | El tope de 8 es de huesos, que son las piezas que se mueven. Lo que brilla va en piezas aparte, hasta 2 por criatura: los ojos y el rasgo. En total, hasta 10 piezas. | El brillo de Roblox es un material de la pieza entera: lo que brilla no puede compartir pieza con lo que no. | Se baja a 8 juntando el rasgo con los ojos o quitando un hueso. |
| D74 | Un taco por ladrillo: las UV van en ladrillos y no en studs. | Con ladrillos de medio stud, un taco por stud se corta en las caras que no empiezan en un stud entero (visto en P2). | Ninguno: es un cambio de escala de las UV. |
| D75 | La ficha es un archivo TOML con volúmenes redondeados (`ellipsoid`, `capsule`, `box`) que se funden, cada uno con su hueso y su material. Un volumen puede restar o solo pintar, y un hueso o volumen con espejo se desdobla en izquierdo y derecho. | Es lo que una persona o un agente puede escribir y corregir a mano leyendo una lámina. | Se añade una forma nueva sin tocar las fichas hechas. |
| D76 | El nivel lejano se esculpe de nuevo desde la ficha con ladrillos del doble de lado, en dos poses fijas: dormida y de pie. | Girar piezas rígidas no da una malla de una pieza limpia; esculpir con la pose puesta, sí. Ladrillos del doble dan unas cuatro veces menos triángulos. | Dos mallas más por criatura. |
| D77 | Las animaciones se exportan con una clave cada 1/15 s y el cliente interpola. Los GIF de revisión van a 15 por segundo. Cambia la letra de la spec («a 30 fotogramas por segundo»). | A 30 claves por segundo, quince criaturas pesarían unos megas de datos sin que se note la diferencia. | Se sube `FPS` y se regenera. |
| D78 | En S2 solo se anima el cuadrúpedo. Las otras tres formas de cuerpo se validan en la ficha y se animan cuando llegue su primera criatura. | D08: el generador mejora con cada criatura. Animar una forma sin una criatura que la use es adivinar. | Ninguno: el orden del bestiario decide cuándo. |
| D79 | El servidor crea una plantilla por pieza al arrancar y el cliente las clona. Si una malla falla, esa especie se dibuja con sus bloques de siempre. | Un guion no puede poner el identificador de malla a una pieza ya creada, y crear las plantillas en el servidor no depende de cómo se sincronice el lugar. | Si crearlas en el cliente resulta posible y mejor, se cambia sin tocar los datos. |
| D80 | La subida la hace el agente con el MCP de Studio en el laboratorio; los identificadores de las mallas se leen del modelo insertado y se guardan en `assets.json`. | Ninguna clave pasa por el generador ni por el repositorio. | Si se quiere subir sin Studio, hace falta una clave de Open Cloud con permiso de recursos. |
| D81 | La burbuja del ronquido es una sola pieza del cliente que cambia de tamaño. Los ojos son una pieza que brilla y que se oculta mientras duerme: se ve el hueco hundido. | Las piezas de una criatura son rígidas y no cambian de tamaño. | Los ojos cerrados pueden no leerse; se juzga en la tercera puerta. |
| D82 | En S2 se animan las bestias sueltas en el mundo. En brazos y en el corral se ven en una pose fija. | La salida del hito es verla dormida dentro del juego; animar en brazos y en el corral toca las reglas de la spec 001. | Ninguno: es orden de trabajo. |

## De la construcción de S2

Tomadas el 2026-12-14 al construir el hito. Son del constructor.

| Decisión | Regla | Qué confirma o cambia | Evidencia |
|---|---|---|---|
| D83 | Las piezas que brillan van sin textura de tacos, en `Neon` y con `Color` blanco: brillan con el color de sus vértices. Las demás llevan la textura, y su `Color` no se toca. | Cierra la duda de D72 | Ensayo P2, comprobaciones del 2026-12-14: con textura, `Color` no actúa y `Neon` no brilla |
| D84 | Las plantillas de las piezas las crea el cliente al arrancar, con `CreateMeshPartAsync`, sin pasar por el servidor. Mientras una especie no tiene sus plantillas, o si una malla falla, se dibuja con sus bloques de siempre. | Cambia D79: no hace falta un servicio en el servidor | Un `LocalScript` lo llama sin error (1,6 s la primera vez) |
| D85 | El lugar de pruebas del juego es del grupo `592844336`, como las mallas: cargan allí sin más permisos. | Cierra la comprobación pendiente de D71 | `game.CreatorType` y `game.CreatorId` leídos en el lugar `139512560352785` |
| D86 | Un ladrillo es del último volumen de la ficha que lo contiene; si ninguno lo contiene, del más cercano. | Precisa D75 | Con «el más cercano», un volumen pequeño dentro de uno grande (ojos, hocico) nunca tenía ladrillos |
| D87 | `approve` y `luau` se niegan si la criatura incumple un tope o si su ficha cambió desde que se pintó o se aprobó. La identidad de una criatura cubre también pivotes, padres, capa repetida, cuerpo y tamaño. | Refuerza D56 y D60 | Hallazgos críticos de la revisión del 2026-12-14 |
| D88 | La Snoozer va sin capa repetida en las articulaciones (`joint_overlap = 0`). La capa no tapa lo que de verdad se ve al girar una pieza, que es su cara de corte plana, y duplica caras en reposo. Las articulaciones se juzgan en la vuelta dormida de la segunda puerta. | Descarta la idea de D66 para esta criatura; D65 sigue pendiente del juicio del usuario | Lámina de trabajo del 2026-12-14: con la capa y sin ella, las patas plegadas enseñan el mismo corte |
| D89 | La lámina: la figura de escala va solo en el frente y en el lado izquierdo; las otras cuatro vistas encuadran la criatura de cerca. Las vistas de lado miran 10° desde arriba. Sin sombras arrojadas. | Precisa D20 | A nivel, la criatura salía como un recorte plano; con sombras, la luz se colaba por las uniones de las piezas como motas |
| D90 | Rótulas: un hueso puede llevar una bola en su pivote (`joint`, su radio en studs). La pieza lleva además los ladrillos ocultos dentro de esa bola; al girar, la bola ocupa el hueco y la articulación se ve redonda. Sustituye a la capa repetida, que desaparece de la ficha. | Cambia D66 y D88; responde a la corrección del usuario del 2026-12-14 («las articulaciones y las patas se ven planas, parece un mob de Minecraft») | Vuelta dormida de la v04: hombros y ancas redondos donde la v02 enseñaba cortes planos |
| D91 | Más detalle, por corrección del usuario del 2026-12-14 («mayor nivel de detalle, polígonos, voxels»): la común del prado va a 0,075 studs por ladrillo (60 ladrillos de largo), y toda criatura mide al menos 50 ladrillos en su lado más largo. Los topes de partida suben a 16.000 triángulos de cerca y 2.500 en cada malla lejana. Siguen sin medir en un teléfono. | Cambia los topes de D67 | La Snoozer pasó de 3.398 ladrillos y 2.866 triángulos a 25.354 y 13.734; de lejos, 1.920 |
| D92 | De una criatura aprobada se guardan en el repositorio su lámina, su retrato, su identidad y los identificadores de sus mallas. Los GIF no: pesan unos 13 MB por criatura y salen otra vez de la ficha. | Precisa D64 | Carpeta `creatures/approved/meadow_common/` del 2026-12-14 |
| D93 | Tumbada, una criatura baja hasta apoyar la barriga, ni más ni menos. El generador lo comprueba (`sleeps_on_ground`) y los GIF llevan un suelo dibujado para que se vea. | Corrige D30 en su construcción | Vista en el juego el 2026-12-14: la Snoozer dormida se hundía unos 0,26 studs y las láminas, sin suelo, no lo enseñaban |
| D94 | La Meadow Snoozer aprobada es el recurso `74036466992747`. El `78434778794917` es la misma criatura antes de corregir la altura al dormir, y queda sin usar: Open Cloud no borra recursos. | Registro de la subida (D62, D71) | Las dos subidas pasaron la moderación al momento; Roblox reutilizó diez de las once mallas |

## Del plan de S3

Tomadas el 2026-12-14 al escribir [plan-s3.md](plan-s3.md) (R002-T020). Son del constructor.

| Decisión | Regla | Motivo | Coste si es un error |
|---|---|---|---|
| D95 | **Asumida el 2026-12-14: el ladrillo crece con la bestia.** El usuario no la contestó al preguntársela, y su norma es responder solo a lo que quiera cambiar; puede revertirla al ver las siluetas de Snorehorn y Thundernap. La pregunta era: si todas las bestias usan el mismo ladrillo de 0,075 studs, o si el ladrillo crece con la bestia para que todas tengan unos 60 o 70 ladrillos de largo. El constructor recomienda lo segundo. | Con el mismo ladrillo, la Thundernap pasa de 50.000 triángulos; D11 se escribió antes de pedir más detalle. | Rehacer las fichas de las bestias grandes con otro ladrillo. |
| D96 | Una mutación es una variante de la ficha: materiales sustituidos y volúmenes añadidos a huesos que la base ya tiene. Sale con mallas propias para todas sus piezas y comparte las animaciones de la base. | D69: el tinte en el cliente no sirve. Compartir huesos evita otro juego de animaciones. | Si una mutación pide un hueso nuevo, se añade a la base, escondido. |
| D97 | La identidad de una criatura no mira sus mutaciones; cada mutación tiene su propia identidad. | Añadir mutaciones a una criatura aprobada no debe deshacer su aprobación. | Ninguno. |
| D98 | El tamaño lo aplica el cliente escalando el dibujo: 0,8 la pequeña y 1,25 la grande, según un atributo `Size` de la bestia. Poner ese atributo y lo que pesa o paga cada tamaño es de la spec 001. | D32: los tamaños se hacen estirando el modelo. | Ninguno: son dos números. |
| D99 | En brazos la criatura duerme o se revuelve (`Stir`), y en el corral está despierta y quieta (`Idle`). Pasear por el corral sigue siendo una regla de la spec 001. | Lo aplazado por D82. | Ninguno. |
| D100 | Una ficha puede decir cómo gira cada hueso al dormir (`[sleep_pose.<Hueso>]`), cuando la postura general no le sirve: orejas largas, cornamenta, cola pesada. Con eso, o panza arriba, el cuerpo se asienta sobre el punto más bajo de la pose. Las posturas de las criaturas ya aprobadas no cambian. | Añade a D30; la Dandy Dozer lo estrena con un hueso propio para las orejas | Panza arriba con la postura general, la Dandy Dozer quedaba apoyada en las orejas y la cornamenta, con el cuerpo en el aire |
| D101 | El tope de huesos sube de 8 a 9; con las 2 piezas que brillan, hasta 11 piezas por criatura. Sigue sin medir en un teléfono. | Cambia D73. Una criatura que duerme en ovillo necesita el lomo en tres piezas para curvarse (regla del usuario «Acurrucada es acurrucada de verdad»), además de cabeza, orejas y cuatro patas. | Una pieza más que dibujar por criatura de cerca. Se vuelve a 8 uniendo las orejas a la cabeza. |
| D102 | La Dandy Dozer aprobada es el recurso `84456516581840` del grupo 592844336, con 13 mallas y la textura de taco de la Snoozer. Sus mutaciones y tamaños tendrán puerta propia cuando el generador los tenga (R002-T021 y R002-T022). | El usuario aprobó la silueta v03 y el color v04 el 2026-12-14. En el plan, la tercera puerta juntaba color, mutaciones y tamaños, pero esa parte del generador aún no existe. | Ninguno: la base no cambia al añadir mutaciones (D97). |
| D103 | Cada pieza que brilla lleva un nivel de brillo (`glow_level` en la ficha, `GlowLevel` en los datos), de más de 0 a 1, y el juego la dibuja con sus colores multiplicados por él. No entra en la identidad de la criatura: las mallas no cambian. Los penachos de la Dandy Dozer van a 0,7. | Añade a D83. En el juego un Neon casi blanco se quema y tapa lo que tiene cerca; las vistas previas no lo enseñan. Probado en Studio con 0,5 (deja de brillar), 0,65, 0,75 y 1. | El nivel se elige a ojo en Studio y sin el efecto de luces definitivo del juego: habrá que repasarlo cuando exista. |
| D104 | El nivel de brillo admite 0: esa pieza no brilla en el juego y se dibuja como las demás, con la textura de taco. Los penachos de la Dandy Dozer van a 0 por orden del usuario; dormida no le brilla nada y despierta solo los ojos. | Cambia D103 y hace una excepción a D14 (un rasgo que brilla y se ve con la bestia dormida) para esta criatura. El usuario los vio al 100 % y al 70 % en el juego y pidió que dejaran de brillar. | La Dandy Dozer pierde la señal de rareza por brillo (D31); le queda el tamaño. Si el usuario lo quiere para todas, es una regla nueva y hay que rehacer el criterio de D14 y D31. |

## Del cambio de estilo a low poly

Del 2026-12-19. D105 y D107 son del usuario, con sus palabras. Las demás son del constructor; el
usuario aprobó las que van hasta D115 con el diseño ese mismo día («Apruebo»). D116 a D118 las
tomó el constructor después, al construir el generador.

| Decisión | Regla | Motivo | Coste si es un error |
|---|---|---|---|
| D105 | El estilo de las bestias es low poly: se leen como un animal de verdad, con caras planas a la vista, colores lisos y sin textura. Nada infantil. Cambia D01; las interfaces siguen sin cambiar. | Sus palabras, tras ver la Snorehorn en seis estilos: «Low Poly»; «el diseño es la mejor alternativa entre algo de "juego" y realista, es como un punto medio». | Volver a cambiar la etapa de malla del generador y rehacer las criaturas aprobadas. |
| D106 | El low poly es para todas las bestias: D11 sigue en pie, con triángulos donde decía ladrillos. La Meadow Snoozer y la Dandy Dozer se rehacen después de la Snorehorn y vuelven a pasar su segunda y su tercera puerta. | Una sola receta. Se le dijo al usuario antes del diseño y no lo corrigió. | Dos criaturas aprobadas pasan otra vez por sus puertas y se suben de nuevo; sus recursos de vóxel quedan en la cuenta sin usar. |
| D107 | La Snorehorn lleva la silueta C (joroba alta cubierta de púas cortas, barba y mechón en el pecho, cuartos traseros estrechos, colmillos más largos), el cuerno de ariete (nace de la frente, apunta hacia delante y sube en la punta) y 3.000 triángulos como máximo. Duerme de bruces, con la grupa algo levantada, para que el cuerno se clave en la hierba. | Sus palabras: «Silueta C, 3mil triangulos pero cambia el diseño del cuerno, se ve raro»; «2. de ariete». La postura es del constructor: con ese cuerno, «clavado en la hierba» pide bajar la cabeza. | Si la postura no queda bien al esculpirla, se le propone otra antes de la segunda puerta. |
| D108 | Sin textura: cada cara lleva el color principal de su material, en los vértices, y se ilumina entera con un solo tono. La textura de taco desaparece de las criaturas nuevas. Cambia D54 y deja sin uso, para ellas, lo que D83 y D104 dicen de la textura. | Es lo que se ve en las láminas que eligió. | Ninguno para el juego: una pieza sin textura es un caso que ya dibuja (las que brillan). |
| D109 | Cada criatura lleva en su ficha (`triangles`) su techo de triángulos de cerca. De partida: Common 2.000, Uncommon 2.500, Rare 3.000, Epic 4.000 y Legendary hasta 6.000. Tope de 8.000 de cerca y de 1.000 en cada malla lejana. `check` falla si la criatura pasa su techo o el tope. Cambia D91 y deja sin efecto D95. | El usuario preguntó por el límite y eligió 3.000 para una Rare; por encima de 8.000 la criatura deja de leerse como low poly. | Los números siguen sin medir en un teléfono. |
| D110 | El generador esculpe como hoy sobre una rejilla fina, saca de ella una pieza cerrada por hueso (sus celdas más las ocultas dentro de la bola de su articulación), lleva los vértices de su cara exterior a la superficie lisa de los volúmenes y Blender la reduce a su parte del techo, repartido por superficie. Las mallas salen con caras planas. Blender pasa a hacer falta para `check`, `silhouette`, `preview`, `approve` y `export`. | Es lo que produjo las láminas elegidas, cambia una sola etapa y usa un reductor probado. Un reductor propio sería código delicado; una primitiva por volumen parecería armada con bloques. | `check` es más lento y no corre sin Blender. Si la unión entre piezas no se ve limpia, D115. |
| D111 | En la ficha, una cápsula puede afilarse: lleva un radio en cada extremo. `studs_per_brick` deja de escribirse: la celda de la rejilla sale del tamaño de la criatura. | Cuernos, púas, colmillos y orejas acaban en punta; la rejilla ya no se ve. | Las fichas escritas cambian de formato. |
| D112 | «La misma criatura» es su ficha esculpida (rejilla fina, huesos, techo de triángulos y animaciones), no sus triángulos. `approve` guarda las mallas reducidas, y `export` y `luau` trabajan con las guardadas. Cambia D60 y lo que D87 dice de la identidad. | Lo aprobado y lo subido tienen que ser lo mismo, triángulo por triángulo, y una versión nueva de Blender no puede contar como regresión. | Las mallas guardadas ocupan sitio en el repositorio. |
| D113 | Mientras se rehacen, la Snoozer y la Dandy Dozer siguen en el juego en vóxel: sus módulos de datos y sus recursos no se tocan. En el generador quedan marcadas como aprobadas en el estilo anterior: `check --all` las nombra como pendientes de rehacer sin fallar, y `luau` no reescribe su módulo y las sigue listando en el índice. | El juego no puede dejar de dibujarlas. | Dos estilos conviven en el juego hasta que las dos pasen su tercera puerta. |
| D114 | La regla «Mucho detalle» de `creatures/rules.md` se reescribe: el detalle está en la silueta (púas, colmillos, pezuñas y articulaciones que se leen a la distancia de juego), no en cuántos ladrillos mide. La comprobación `detail` desaparece. Cambia la mitad de D91 que la creó. | Nació cuando el detalle se medía en ladrillos; a 3.000 triángulos no se puede cumplir. | Ninguno. |
| D115 | Antes de construir el generador nuevo, una prueba corta (P4) con una pata y la cabeza de la Snorehorn, reducidas, subidas al laboratorio y giradas en Studio: si la unión entre piezas se ve limpia en reposo y al girar, si Roblox respeta las caras planas y el color de los vértices sin textura, y cuánto tarda la reducción. Si alguna sale mal, el constructor se detiene y se lo cuenta al usuario; no cambia de enfoque por su cuenta. | Son las tres dudas que pueden tumbar D110. | Una subida de prueba más, que queda en la cuenta. |
| D116 | `approve` no ejecuta Blender: comprueba y copia las mallas guardadas con la versión pintada (`vNN/reduced.npz`). Corrige la última frase de D110: Blender hace falta para `check`, `silhouette`, `preview` y `export`. | D112: lo que se aprueba es lo que se pintó. | Ninguno. |
| D117 | `assets.json` lleva `identity`, la de la versión aprobada cuyas mallas se subieron, y `reduced`, la huella de esas mallas (el `meshes` de `identity.json`, que `approve`, `export` y `luau` comprueban contra las mallas guardadas); `luau` se niega si falta alguno de los dos o si es otro. Un `assets.json` con `texture` se rechaza, y el módulo sale siempre con `TextureId` vacío. | Cuando la Snoozer y la Dandy Dozer se rehagan, su `assets.json` anterior tendrá los identificadores de las mallas de vóxel, y un módulo con esos identificadores y las cajas de las mallas nuevas estaría mal. `identity` es de la ficha y no de las mallas (D112): si cambia la reducción y la criatura se aprueba de nuevo sin tocar la ficha, solo `reduced` distingue los identificadores viejos de las mallas nuevas. Ese `assets.json` anterior lleva `texture`, y editado en su sitio pondría la textura de taco sobre una criatura low poly (D108). | Quien sube escribe dos claves más y quita una. |
| D118 | Una pieza lisa es una malla en la que cada arista la comparten exactamente dos caras: donde dos celdas se tocan solo por una arista o por una esquina, sus vértices se parten. | El reductor de Blender no colapsa las aristas compartidas por cuatro caras, y el 15 % de los triángulos del cuerpo de la Snorehorn (224 de 1.454) quedaba fijado en caras del tamaño de una celda. | Ninguno conocido. |

## De «dormir como un animal de verdad»

Del 2026-12-19. D119 y D120 son del usuario, con sus palabras. Las demás son del constructor; el
usuario las aprobó con el diseño ese mismo día («Apruebo el diseño»).

| Decisión | Regla | Motivo | Coste si es un error |
|---|---|---|---|
| D119 | La postura y las animaciones de dormir de todas las bestias se ven reales: se copian de cómo duerme el animal real en que se basa cada una. Cambia la segunda mitad de D12 («sueño gracioso») y los cuatro moldes de postura de D30. | Sus palabras en la tercera puerta de la Snorehorn: «tienen que verse reales, las que has recomendado hasta el momento no se ven naturales, sino animaciones sin sentido forzadas»; «Usa el animal real». | Rehacer cómo duerme cada criatura ya hecha. |
| D120 | La Snorehorn duerme sobre el vientre, como un jabalí: patas recogidas por sus articulaciones, echada sobre una cadera, la mandíbula apoyada en el suelo. Cambia D107 en lo de dormir de bruces. | Sus palabras: «1. Sobre el vientre», entre las tres posturas de la prueba P5. | Otra postura es cambiar unos ángulos en su ficha y volver a su segunda puerta. |
| D121 | Dormida, la bestia se dibuja con un cuerpo propio: una malla esculpida entera en su postura, con lo que queda bajo el suelo cortado para que descanse sobre zonas planas, sin ojos, y con lo que brilla en una malla aparte. La ficha lleva para eso un esqueleto de esculpir, con más articulaciones que piezas, escrito a mano, y la postura con el animal que copia. Sale de cerca y de lejos; la de lejos sustituye a la malla lejana dormida de D76. | Con una pata de una sola pieza no hay postura real (prueba P5). Más articulaciones en las piezas sube de 9 a unas 20 por bestia, enseña uniones en codos y rodillas y no apoya el peso. | Una malla más por criatura que subir, y un cambio de malla al despertar (D123). |
| D122 | Dormida respira cambiando de tamaño, apoyada en el suelo: ciclo de 4 s, 2,5 % más alta y 1,5 % más ancha, 1,6 s inspirando y 2,4 s espirando. Nada más se mueve: desaparecen el cabeceo, el tirón de pata y el balanceo. La burbuja del ronquido se queda. `Stir` es la misma malla respirando en 1,6 s y con la mitad de recorrido. Cambia D57 en lo que dice de `Sleep` y `Stir`, y D99 en cómo se revuelve. | Es la respiración de un animal dormido, y cambiar el tamaño de una pieza es barato. El juego aún no usa `Stir`. | Si a ojos vista crecen la cabeza o el cuerno, D125. |
| D123 | Al despertar, en el primer fotograma de `Awake` el juego esconde el cuerpo dormido y enseña las piezas en su postura de levantarse; el gesto con que empieza `Awake` cubre el cambio. De despierta a dormida el cambio es seco. No hay fundido. `sleep` y `sleep_pose` de la ficha pasan a ser solo esa postura de levantarse. | Las piezas rígidas no llegan a la postura real, y la guía solo admite transparencia 0 o 1. | Es la parte menos segura: si se nota que una bestia sustituye a otra, la salida es dar más articulaciones a las piezas. El usuario lo ve en la tercera puerta. |
| D124 | Las dos formas de dormir conviven en el juego: una criatura sin cuerpo dormido se dibuja dormida como hasta ahora. Lo nuevo del tipo `Creature` es opcional. | La Snoozer y la Dandy Dozer siguen en vóxel hasta que se rehagan (D113). | Dos caminos en el dibujante hasta que las dos estén rehechas. |
| D125 | Antes de construir, la prueba P6 en Roblox con la Snorehorn de la prueba P5: cómo se ve la respiración por tamaño, cuánto cuesta con 40 bestias y cómo se ve el cambio al despertar. Pasa si a 12 studs no se nota que crezcan la cabeza o el cuerno ni que algo resbale por el suelo, y si 40 bestias respirando añaden como mucho 0,5 ms por fotograma en este PC. Si no pasa, se prueba partir el cuerpo dormido en un tronco que respira y el resto quieto; si tampoco, el constructor se detiene y se lo cuenta al usuario. Del despertar se le enseña un GIF, salga como salga. | Son las tres dudas que pueden tumbar D121 a D123. | Una subida de prueba más, que queda en la cuenta. |
| D126 | La columna «Duerme» del bestiario dice la postura y el animal que copia. De partida: Meadow Snoozer, en ovillo como un tejón; Dandy Dozer, acurrucada como el perro de la foto del usuario; Snorehorn, D120; Thundernap, echada sobre el vientre como un bisonte (antes, de pie cabeceando). Las de los otros biomas se reescriben al llegar a su segunda puerta. | D119. | El usuario corrige cada postura en su segunda puerta. |
