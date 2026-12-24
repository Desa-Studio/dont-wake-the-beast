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

## Del orquestador, provisionales

| Decisión | Regla | Motivo |
|---|---|---|
| D07 | Once diseños propios. Si uno no convence tras tres intentos, se usa el del kit que propone la auditoría para ese nivel. | Un nivel vacío es peor que un modelo prestado, y hay permiso del autor |
| D08 | Hueco de 9 × 14 studs, centrado a 0,29 del fondo. | Es lo que cabe entre la entrada y la zona de entrega sin tocar la carreta aparcada; los modelos entran a media escala |
| D09 | El cliente dibuja la caminadora y la carreta; el servidor solo pone el cuerpo sólido, sin forma. | Es lo que ya hacen las criaturas y los carros |
| D10 | Las posturas del cuerpo se calculan en el cliente, sobre el avatar, como `Carry/Arms`; una animación subida solo si la postura calculada no llega. | Sirve igual en R15 y R6 y no depende de permisos de animación |
| D11 | El asa de la carreta es una malla fija a la raíz del personaje y acaba a ±1,25 a los lados, 0,4 por debajo y 0,6 por detrás de ella. | Las manos y el asa las hacen dos sesiones distintas. Medido en Studio: la primera cifra (±1,5 · -0,9 · 0,7) quedaba fuera del brazo de un R15 delgado |
| D12 | Los puestos los dibuja el cliente y solo para su dueño. Las reglas de compra no cambian. | No toca el servidor ni el dinero |
