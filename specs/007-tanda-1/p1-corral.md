# 007 · P1 El corral que crece

Lo quinto de la lista que aprobó el usuario el 2026-12-24: que se note desde la plaza quién lleva diez renacimientos y quién acaba de llegar.

## Qué verá el jugador

| Aspecto | Renacimientos | Valla | Sobre la puerta | Detrás del corral |
|---|---|---|---|---|
| 1 | 0 | La de hoy | Lo de hoy | Nada |
| 2 · Madera nueva | 1 | Madera clara con pasamanos | Escudo con cuernos | Dos mástiles con banderolas del color de la parcela |
| 3 · Hueso | 2 y 3 | Hueso, con costillas que se cierran por encima | Cráneo de mamut | Costillar de mamut |
| 4 · Hueso tallado | 4 y 5 | Muro bajo con signos que brillan y tótems | Fósil en espiral | Cráneo gigante de tres cuernos |
| 5 · Cristal | 6, 7 y 8 | Piedra violeta con cristales en los postes | Cristales | Dos grupos de agujas tan altas como árboles |
| 6 · Oro | 9 y 10 | Oro, con brasas en los postes y colmillos anillados | Cráneo dorado | Alas abiertas de pterosaurio, doradas |

- Al renacer, el corral se levanta otra vez de delante atrás, en dos segundos, tras una línea de polvo. Lo ven todos.
- En el corral propio flota, apagada, una pieza del aspecto que viene, con `New pen at Rebirth 4`.
- No se compra y no da ventaja.

## Criterios

**T1 · Reglas y dato público**
1. Cada número de renacimientos, de 0 a 10, da el aspecto de la tabla. Sin dato, el primero.
2. La parcela lleva `Rebirths`, de su dueño, en el servidor; una libre no lleva nada.
3. El aspecto de 0 renacimientos no añade ninguna pieza al corral de hoy.

**T2 · Los seis aspectos**
1. Lo que choca (`World/Solids`) y las medidas de la parcela no cambian. Nada que parezca sólido queda por debajo de la cabeza
   fuera de lo que ya lo era.
2. Cada corral añade 70 piezas como mucho, y con el corral de siempre no pasa de 4.000 triángulos.
3. Se distinguen por la silueta desde la plaza, de día y de noche.

**T3 · La reconstrucción**
1. Un renacimiento más del mismo dueño la dispara. Entrar al servidor, cargar el perfil o cambiar de dueño, no.
2. El corral propio espera a `ctx.PlotView.grow()`; si nadie lo llama, se levanta solo a los 5 s.
3. Con `Beast effects` en `Low` o con menos movimiento pedido en Roblox, cambia de golpe.

## Decisiones

- **P1-D01 · Los aspectos van encima del corral de siempre, que no se quita.** La valla, el suelo y los colmillos son una sola malla
  (`Pen`); las piezas nuevas la cubren. Así el aspecto 1 es el de hoy por construcción. Deshacerla: con las mallas de la lámina, cada
  aspecto trae su corral entero y se quita la de debajo.
- **P1-D02 · Las piezas grandes van detrás del corral, sobre el talud,** donde nadie llega. No tapan a las bestias ni chocan.
- **P1-D03 · Las piezas del mapa se usan a otra escala** (de 0,2 a 0,95), contra la regla de un taco por stud (D20 de la 003). Es lo que
  permite montarlo sin subir nada. Lo arregla la lámina.
- **P1-D04 · También se reconstruye cuando el renacimiento no cambia de aspecto** (el 3, el 5, el 7, el 8 y el 10): renacer siempre se ve.
- **P1-D05 · Un renacimiento es «uno más y el mismo dueño».** El servidor no manda ninguna señal nueva. Quien entra con 1 renacimiento
  puede ver una vez su corral levantarse al cargar; no estorba.

## Evidencia

Pendiente.
