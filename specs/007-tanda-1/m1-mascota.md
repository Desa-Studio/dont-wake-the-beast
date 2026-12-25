# 007 · M1 Tu mejor bestia te sigue

## Qué verá el jugador

La mejor bestia de tu corral te sigue en pequeño por todo el mapa, con su mutación a la vista, y la ven todos. Anda y
corre a tu lado, se sienta si te paras, duerme a tu lado mientras entrenas y salta tres veces cuando entregas una
bestia. Si la tocas, da un saltito y suelta un corazón. En `My Pen`, el botón `Follow me` de cada tarjeta elige otra. No
da velocidad, monedas ni suerte.

## Criterios

**T1 · Reglas y servicio**
1. Sigue la más rara; entre iguales, la de mejor mutación; después, la que da más monedas.
2. Si llega una mejor, pasa a seguirte ella, salvo que hayas elegido otra.
3. Al vender la que te sigue, te sigue la mejor de las que quedan.
4. Lo que eliges se guarda en `companion`, del perfil 8, al salir; si ya no está en el corral, se olvida.
5. Pedir una que no tienes, que solo tiene el vecino o que no existe responde `no_such_beast` y no cambia nada.

**T2 · Que te siga**
1. Va a 4 studs, al lado de ti que le quede más cerca y un poco atrás, y nunca a más de 9 ni a menos de 2,2.
2. A paso constante, cada fotograma avanza lo mismo que el anterior (menos de 0,005 studs de diferencia).
3. Quieto o girando sobre ti mismo, no se mueve. Si andas hacia ella, se aparta y vuelve a tu lado.
4. Al teletransportarte aparece a tu lado en el mismo fotograma.
5. Se va al cargar, al sacar la carreta y con la cámara a menos de 6 studs de ti; vuelve al terminar.
6. Sus patas van más deprisa cuanto más corre, hasta 2,5 veces su clip; lo que falte lo cubre a saltitos más largos, para no patinar.
7. Mide un tercio de su bestia, entre 1,3 y 3 studs de alto.

**T3 · Que tenga vida:** se sienta a los 1,5 s, duerme al entrenar, salta al entregar a pie y responde al toque. Con la carreta
fuera no se ve, y no celebra tarde lo que no vio.

**T4 · El botón:** se lee y se pulsa en 667 × 375 y en PC; dice cuál te sigue, en todas las iguales a ella; la venta conserva sus dos pulsaciones.

**T5 · Coste:** ocho a la vista caben en 0,3 ms por fotograma; a más de 80 studs no se dibujan (30 en `Low`, salvo la tuya).

## Decisiones

- **M1-D01 · Los datos van en el `Player`, no en su personaje:** `Companion`, `CompanionMood` y `CompanionCheers`. Los ven
  igual todos los clientes y no hay que ponerlos otra vez al reaparecer. Es donde `Trip/Acts` ya escribe. Deshacerla: una función.
- **M1-D02 · Elegir la mejor es volver a lo automático.** Así una mejor que llegue después toma su sitio, y no hace falta otro
  botón. Coste: quien la elige por cariño la ve cambiar. Deshacerla: una línea de `Services/Companions`.
- **M1-D03 · Un mínimo de 1,3 studs de alto.** Un tercio de una `Meadow Snoozer` son 0,9 studs: en un teléfono no se ve su
  mutación. Deshacerla: `TallLeast` a 0.
- **M1-D04 · Corre a tu lado, a 60° de tu espalda.** A 25° y arrastrada, corriendo quedaba justo detrás: en un teléfono la
  cortaba el borde de abajo. Elige el lado que le queda más cerca, así no cruza por delante al girar. Deshacerla: `SideDegrees`.
- **M1-D05 · No busca el suelo: anda a la altura 0.** Todo el suelo del mapa es plano; los baches y el barro son marcas. Atraviesa
  rocas y vallas si corta una esquina. Coste de cambiarlo si llegan cuestas: un rayo por mascota y fotograma.
- **M1-D06 · El toque es solo para quien toca:** no pasa por el servidor.
- **M1-D07 · Todas son de tamaño normal,** aunque la bestia sea `Large` o `Small`: la clave guardada no lleva el tamaño.
- **M1-D08 · Se sienta sin clip nuevo:** se echa atrás sobre las patas delanteras y lo que baja del suelo no se ve.
- **M1-D09 · Un ritmo de clip en `BeastView`:** `paceDrawing`, 1 si nadie lo llama. A su tamaño las patas hacían de 4 a 6,5 studs/s y el
  jugador va a 16. El tope de 2,5 es para que sigan pareciendo patas; por encima, salta hasta el doble de largo y de alto (`LeapMost`).
- **M1-D10 · En `Low` solo se dibujan la tuya y las que están a menos de 30 studs de la cámara.** Una mascota quieta que se desplaza se ve
  peor que ninguna. Deshacerla: `LowReachStuds` a 80.

## Evidencia

- **Pruebas:** 397 de 397 en la nube sobre `90ee1f86` (la mascota y sus vecinas: `BeastView`, corral, carga y `App`). Antes, 444 de 444
  sobre `c45ed238`, con `tests/security` y la disposición en cuatro pantallas. Las de cada arreglo se vieron fallar antes.
- **Jugado en Studio** el 2026-12-24 de 17:46 a 17:57, un jugador, sobre `d8f3008e`. Bien: elegir otra en `My Pen` en PC y en 667 × 375; dormir
  junto a la caminadora, fuera de ella; irse al cargar y al sacar la carreta, y volver al aparcarla; tres saltos por entrega; saltito y
  corazón con un clic de verdad; irse con la cámara cerca y volver; botón de capturar libre en las dos pantallas.
- **Mal en ese turno, y corregido:** patinaba al correr, en el teléfono quedaba cortada por abajo y sentada apenas se notaba.
- **Vuelto a jugar** de 18:43 a 18:48 sobre `2522207f`: corriendo a 16 studs/s va a 3,5 studs a un lado y unos 3 atrás, entera en PC y en
  667 × 375; al dar la vuelta cambia de lado sin tirones; sentada se lee de perfil y de espaldas; la `Meadow Snoozer`, la más pequeña, va a
  saltitos de unos 0,4 studs, 2,8 por segundo. Sin medir cuánto resbalan aún sus patas en el suelo.
- **Dos jugadores de verdad:** lo mira Q1.

### Coste con ocho a la vista (T5)

`tests/perf/companions.luau` en Play, sobre `d8f3008e`, vista de 1218 × 791, calidad 14, i5-12500H con otros dos Studio abiertos. Segunda copia
de los dos módulos con reloj, porque en Studio no hay ocho jugadores. Una pasada de 10 s cada una, en milisegundos por fotograma:

| | `CompanionView`: media / p95 / p99 / máx. | Sus criaturas en `BeastView`: media / p95 / p99 / máx. | Los dos, media | Fotograma |
| --- | --- | --- | --- | --- |
| Andando | 0,248 / 0,382 / 0,627 / 0,913 | 0,552 / 0,867 / 1,174 / 3,449 | 0,800 | 21,3 |
| Paradas | 0,233 / 0,346 / 0,692 / 2,214 | 0,399 / 0,649 / 1,048 / 1,387 | 0,631 | 19,3 |

- **El criterio se cumple de media y no en el p95**, y solo para `CompanionView`: animar las ocho criaturas cuesta el doble que seguir.
- Son 155 instancias. Desde `90ee1f86` una mascota sentada ya no se reescribe y en `Low` se dibujan menos: el ahorro está sin medir.
- **Falta un teléfono.**
