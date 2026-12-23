# 004 · Interfaz clara y con vida

| | |
|---|---|
| Estado | en curso; encargo del usuario del 2026-12-22 |
| Quién la construye | la rama `noche-2026-12-22` (tareas del sprint 7 de la [spec 001](../001-lanzamiento/)); el panel de biomas, la rama `r003-mapa-voxel` |

## Qué pide el usuario

Jugar y capturar cada pantalla en PC y en teléfono, ordenar los problemas por gravedad y corregir primero lo que
confunde o estorba al jugar. Nada plano: texturas, estados al pasar, pulsar y enfocar, animaciones y efectos. Botones
cómodos al tacto, texto legible y nada tapado.

## Cómo se miró

El 2026-12-23, jugando en Studio la rama `noche-2026-12-22` en `9eb154c`: en PC a 1436 × 821, y en el simulador de
dispositivos como iPhone 17 Pro y como iPhone 7 (667 × 375). El panel de biomas, en `r003-mapa-voxel`. Capturas en
[capturas/](capturas/).

## Problemas, por gravedad

Ninguna pantalla impide jugar. En los dos teléfonos ningún control del HUD queda tapado, y los controles que se midieron
a 667 × 375 miden 44 px o más.

| N.º | Gravedad | Dónde | Problema | Arreglo | Estado |
|---|---|---|---|---|---|
| U1 | alta | Colección, teléfono | Las cuatro pestañas llenan la altura; con Frost y Volcano son seis y no caben | que la columna de pestañas se desplace, o pestañas con solo el icono | resuelto en la otra rama: con más de cuatro biomas pasan a dos columnas de iconos (D119 de la 001); se mira al unir |
| U2 | alta | Todas las ventanas, PC | El fondo deja ver el mundo y al personaje detrás del texto: «Your pen is empty» se lee sobre el jugador | fondo casi opaco, con su textura | lo hace R001-T095, en la otra rama |
| U3 | media | Mejoras | Sin monedas, el botón sigue diciendo `Buy 400` en verde apagado | `Need 400`, como en biomas | lo hace R001-T095, en la otra rama |
| U4 | media | Corral vacío | El panel dice que está vacío, pero no lleva a ninguna parte | un botón que cierre y señale la bestia más cercana | lo hace R001-T095, en la otra rama |
| U5 | baja | Cabecera, PC | La tecla `X` sobre el botón `X` se lee como dos botones de cerrar | enseñar `Esc` o quitar la tecla en ese botón | lo hace R001-T095, en la otra rama |
| U6 | alta | Biomas | Las tarjetas enseñaban un icono que no decía qué hay detrás del portón | una vista real de cada etapa | hecho en `r003-mapa-voxel` |
| U7 | media | Rechazo de compra de bioma | `Unlock Swamp first.` también sale cuando falta otro bioma | texto sin nombre fijo | lo hace R001-T116 |

## Lo que ya mejoró

Colección con siluetas, rarezas y mutaciones; ajustes con sonido, música y detalle automático; teclas a la vista con
teclado y mando; foco visible; y en teléfono, un HUD compacto con «More».

## Falta

- Unir las dos ramas, que solo se hace cuando el usuario lo pida, y volver a mirar cada pantalla con cinco etapas.
- Tutorial completo, avisos y compra real: no se recorrieron en esta pasada.
