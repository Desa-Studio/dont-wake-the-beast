# Decisiones de la spec 005

## Del usuario (2026-12-23)

| Decisión | Regla | Origen |
|---|---|---|
| D01 | Siete sesiones en paralelo con un orquestador, toda la noche y sin preguntar. | «quiero que funcione como un orquestador de subsesiones […] sin mi intervencion que pueda dejar en loop toda la noche» |
| D02 | Las caminadoras se diseñan con la skill del kit FOLK. | «diseño 3d de la caminadoras usando la skill que hay en la carpeta de folk» |
| D03 | Hay animaciones propias al entrenar, tirar de la carreta y cargar una bestia. | «cuando el usuario está en la caminadora, llevando la carreta, cargando un bestia» |
| D04 | El estilo de los botones se queda; sobra cantidad. | «el diseño de los botones actual no es malo pero todo se ve sobrecargado en los dispositivos» |
| D05 | `Pen`, `Upgrades`, `Rebirth` y `Biomes` pasan a puestos del mundo. | «Mejoras a carteles del mundo» |
| D06 | Se pueden subir modelos, texturas y animaciones al grupo de Roblox y hacer push de `noche-2026-12-24`. `main` no se toca. | «subidas a Roblox y push nocturno; main no se toca» |
| D25 | El repositorio sigue público y lleva el código de `treadgen/` derivado del kit FOLK. `kit-folk/` sigue fuera de git. (2026-12-24) | Eligió «Dejarlo público», con la confirmación de que el autor permite publicar código derivado de su kit |
| D26 | Solo queda la rama `main`, aquí y en GitHub. (2026-12-24) | «necesito que unifiques todas las ramas y únicamente quede la rama de main actualizada» |

## Del orquestador, provisionales

| Decisión | Regla | Motivo |
|---|---|---|
| D07 | Once diseños propios. Si uno no convence tras tres intentos, se usa el del kit que propone la auditoría para ese nivel. | Un nivel vacío es peor que un modelo prestado, y hay permiso del autor |
| D08 | Hueco de 9 × 14 studs, centrado a 0,29 del fondo. | Es lo que cabe entre la entrada y la zona de entrega sin tocar la carreta aparcada; los modelos entran a media escala |
| D09 | El cliente dibuja la caminadora y la carreta; el servidor solo pone el cuerpo sólido, sin forma. | Es lo que ya hacen las criaturas y los carros |
| D10 | Las posturas del cuerpo se calculan en el cliente, sobre el avatar, como `Carry/Arms`; una animación subida solo si la postura calculada no llega. | Sirve igual en R15 y R6 y no depende de permisos de animación |
| D11 | El asa de la carreta es una malla fija a la raíz del personaje y acaba a ±1,25 a los lados, 0,4 por debajo y 0,6 por detrás de ella. | Las manos y el asa las hacen dos sesiones distintas. Medido en Studio: la primera cifra (±1,5 · -0,9 · 0,7) quedaba fuera del brazo de un R15 delgado |
| D12 | Los puestos los dibuja el cliente y solo para su dueño. Las reglas de compra no cambian. | No toca el servidor ni el dinero |

## De las líneas durante la noche, provisionales (2026-12-24)

Todas se deshacen con un cambio pequeño. Esperan el visto bueno del usuario, como D07 a D12.

| Decisión | Regla | Motivo |
|---|---|---|
| D13 | Un puesto abre su ventana a los 0,35 s de pararse dentro del círculo. No abre con bestia, con la carreta fuera ni entrenando, y tras cerrarla con la `X` hay que salir y volver a entrar. | Cruzarlo corriendo dura 0,31 s |
| D14 | En teléfono y en casa hay tres sitios de botón: `Shop`, el menú y un tercero que es de `Index` o de lo que se tenga al lado (carreta o caminadora). El arreglo de pago no acepta pulsaciones sus primeros 0,4 s. | El límite de la spec, sin perder acciones ni pagar por error |
| D15 | Un solo texto habla a la vez, arriba al centro: aviso, orden de peligro, anuncio de la `Legendary`, etapa y tutorial, por ese orden. | Era lo que más cargaba la pantalla |
| D16 | `Calm` sale solo con algo que calmar; `Sprint`, solo fuera de casa o cargando. Las teclas valen siempre. | Menos botones |
| D17 | La escena de la `Legendary` solo sale en casa, y nunca entrenando, en el tutorial ni con una ventana abierta. | En plena carrera giraría la cámara |
| D18 | `Rebirth` se cierra cuando el servidor confirma, y la cámara gira unos 2 s hacia la caminadora nueva. Quien se mueve recupera el control. | La ventana tapaba el premio |
| D19 | Las tarjetas de `Upgrades` van en un orden fijo, por su primer precio. | Quien empieza ve algo que puede pagar, y ninguna salta al comprar |
| D20 | Al tirar de la carreta la cámara se aleja de 17,5 a 21,5 studs según su tamaño, y vuelve en 0,3 s. | Con bestias grandes no se veía al jugador |
| D21 | La carreta se apoya en dos patines redondos invisibles que asoman 0,05 studs. Salvan escalones de unos 0,04: un suelo nuevo más alto volvería a frenarla. | El morro recto se enganchaba en las juntas del suelo |
| D22 | Las posturas no se dibujan a más de 170 studs, y a más de 70 van a media cadencia. | Coste |
| D23 | La cabeza de la bestia de la caminadora no es sólida. | Nada que enganche al subir o bajar |
| D24 | La carreta rota lejos de su sitio enseña `Fix it sooner` sobre ese sitio, solo a quien puede pagarlo. | No se sabía que se podía pagar |
