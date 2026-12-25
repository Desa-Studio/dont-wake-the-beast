# 009 · M El hueco tras los puestos

Rama `p1-corral`. Punto 16 de los candidatos y propuesta 4 de `t6`.

## Qué se quería

Que nadie se quede atascado detrás de los puestos del mercado, sin malla nueva y con las rutas y las flechas como estaban.

## Qué pasaba

Entre los cuatro puestos y el muro de la plaza quedaba un pasillo de 6 studs, con entrada por los huecos de 6 entre puesto y puesto. Quien
entraba y empujaba hacia su corral chocaba con la espalda del puesto. Delante, entre los puestos y los barriles, había otra tira de 3,5
studs donde pasaba lo mismo.

## Criterios

1. Detrás de los puestos, y entre ellos, no cabe ni un personaje de un stud de ancho.
2. Desde cualquier punto del mercado se vuelve andando recto hacia los corrales sin chocar con el mercado.
3. Las rutas de `PathRules` y las flechas del tutorial no cambian.

## Decisiones

| Id | Regla | Motivo | Deshacerla |
|---|---|---|---|
| M-D01 | Los puestos van contra el muro, 6 studs más atrás | Quita el pasillo entero. Una valla o una caja lo habría tapado dejando a la vista un sitio al que no se llega | `landmarks` en `mapgen/scenes/base.py` y `py -m mapgen luau base` |
| M-D02 | Cuatro montones de sacos, de la pieza que ya hay, llenan los lados de los puestos | Miden justo lo que el hueco: 6 × 12. Quien salta se queda encima, no dentro, y sale andando | Lo mismo |
| M-D03 | Barriles, paja y sacos de delante se apoyan en los puestos | Quita la tira de 3,5 studs | Lo mismo |
| M-D04 | La prueba de las flechas en un sitio estrecho usa ahora el pasillo de detrás de las carretas en exposición | El de los puestos ya no existe | — |

## Evidencia

- **En rojo antes:** 1.789 puntos, en una cuadrícula de medio stud, donde cabía un personaje de 2 studs detrás o entre los puestos; y 322 en la tira
  de delante. Ahora, 0 y 0, con uno de un stud (`LandmarkRulesMarket.spec`).
- **Rutas:** 5.472, de las ocho parcelas a una cuadrícula de `Meadow` y vuelta. La longitud media y el número de giros de cada parcela son los mismos.
- **Studio, PC, antes:** detrás del puesto azul, cuatro segundos empujando hacia casa: el personaje no se mueve del sitio.
- **Studio, PC, ahora:** 21 paseos contra el mercado, uno cada 4 studs, y vuelta: todos llegan a la plaza (dos topan allí con una farola). Saltando con el
  teclado se acaba encima de los sacos, y se sale andando. En iPhone 7 simulado, solo mirado.
- Revisión con contexto limpio, antes de M-D03: nada bloqueante ni importante.
- Antes y ahora: `D:\desa-studio-trabajo\autonomo\galeria\m-hueco.png`.

## Qué queda

- Tras las carretas en exposición, al otro lado de la plaza, hay un pasillo parecido de 5,5 studs. No se ha tocado: miden 3 studs de alto y se
  saltan. Se arreglaría corriéndolas 5,5 studs hacia el muro.
- Los puestos parecen huecos por detrás, pero son una caja sólida, como antes: desde el lado este se ve el interior y no se entra.
