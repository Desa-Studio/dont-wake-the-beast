# 007 · M1 Tu mejor bestia te sigue

## Qué verá el jugador

La mejor bestia de tu corral te sigue en pequeño por todo el mapa, con su mutación a la vista, y la ven todos. Anda y
corre detrás de ti, se sienta si te paras, duerme a tu lado mientras entrenas y salta tres veces cuando entregas una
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
1. Va a 4 studs por detrás, un poco a un lado, y nunca a más de 9 ni a menos de 2,2.
2. A paso constante, cada fotograma avanza lo mismo que el anterior (menos de 0,005 studs de diferencia).
3. Quieto o girando sobre ti mismo, no se mueve. Si andas hacia ella, se aparta y vuelve a tu espalda.
4. Al teletransportarte aparece a tu lado en el mismo fotograma.
5. Se va al cargar, al sacar la carreta y con la cámara a menos de 6 studs de ti; vuelve al terminar.
6. Mide un tercio de su bestia, entre 1,3 y 3 studs de alto.

**T3 · Que tenga vida:** se sienta a los 1,5 s, duerme al entrenar, salta al entregar a pie y responde al toque. Con la carreta
fuera no se ve, y no celebra tarde lo que no vio.

**T4 · El botón:** se lee y se pulsa en 667 × 375 y en PC; dice cuál te sigue, en todas las iguales a ella; la venta conserva sus dos pulsaciones.

**T5 · Coste:** ocho a la vista caben en 0,3 ms por fotograma; a más de 80 studs no se dibujan.

## Decisiones

- **M1-D01 · Los datos van en el `Player`, no en su personaje:** `Companion`, `CompanionMood` y `CompanionCheers`. Los ven
  igual todos los clientes y no hay que ponerlos otra vez al reaparecer. Es donde `Trip/Acts` ya escribe. Deshacerla: una función.
- **M1-D02 · Elegir la mejor es volver a lo automático.** Así una mejor que llegue después toma su sitio, y no hace falta otro
  botón. Coste: quien la elige por cariño la ve cambiar. Deshacerla: una línea de `Services/Companions`.
- **M1-D03 · Un mínimo de 1,3 studs de alto.** Un tercio de una `Meadow Snoozer` son 0,9 studs: en un teléfono no se ve su
  mutación. Deshacerla: `TallLeast` a 0.
- **M1-D04 · Anda 25° a un lado de tu espalda.** Justo detrás queda entre la cámara y tú. Deshacerla: `SideDegrees` a 0.
- **M1-D05 · No busca el suelo: anda a la altura 0.** Todo el suelo del mapa es plano; los baches y el barro son marcas. Atraviesa
  rocas y vallas si corta una esquina. Coste de cambiarlo si llegan cuestas: un rayo por mascota y fotograma.
- **M1-D06 · El toque es solo para quien toca:** no pasa por el servidor.
- **M1-D07 · Todas son de tamaño normal,** aunque la bestia sea `Large` o `Small`: la clave guardada no lleva el tamaño.
- **M1-D08 · Se sienta sin clip nuevo:** se echa atrás sobre las patas delanteras y lo que baja del suelo no se ve.

## Evidencia

- **Pruebas:** 444 de 444 en la nube sobre `c45ed238` (la mascota, `tests/security`, la disposición en cuatro pantallas, `App` y la red).
  Las seis de la revisión y de la elección guardada se vieron fallar antes.
- **En Studio y el coste (T5):** pendiente.
