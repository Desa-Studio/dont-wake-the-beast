# 010 · T Teléfono modesto

## Qué se quería

Que quien entra con un Android barato no se encuentre un juego a tirones. Primero medir y luego arreglar solo lo que más cuesta, sin que se note a la
vista.

## Cómo se midió

- **En Studio:** simulador de `samsung_galaxy_a06` (2 GB, carga alta, calidad 4), con una copia del juego que apunta desde el primer script cuándo está
  cada cosa. Tres entradas antes y dos o tres después. Ocho jugadores en `Meadow`: siete fingidos, cada uno con una bestia en brazos.
- **En la nube:** el mundo entero en una prueba, con el reloj de nuestro código seis veces más lento, para ver el orden en que se monta.
- **Lo que no dice:** el simulador imita la pantalla, la calidad y la memoria, no la CPU ni la gráfica. Los tiempos son de PC y sirven para comparar.

## Qué costaba más

**Al entrar** (del primer script a poder moverse, unos 4 s):

| | Tiempo | De quién es |
|---|---|---|
| Fotogramas parados mientras Roblox carga | 1,8–2 s en total | Del motor: con nuestro cliente apagado salen parecidos |
| Mallas del mapa, contadas desde que aparece el personaje | 0,4–0,5 s | Nuestro |
| Portada, desde que está el mapa hasta que se va | 1,2 s | Nuestro, a propósito |
| Lo que rodea al jugador, ya con las mallas | 0,7–1,2 s | Nuestro: se montaba al final |
| Leer los módulos y arrancarlos, con la interfaz | 0,37–0,46 s y 0,15–0,19 s | Nuestro |

**Por fotograma**, con ocho jugadores y efectos en `Low`: `MapReach` 0,330 ms, `Effects` 0,067, `Carry` 0,063, `Poses` 0,060, `BeastView` 0,047.
`MapReach` era el único por encima de los 0,3 ms por bucle.

## Qué se arregló

| Arreglo | Antes | Después |
|---|---|---|
| `MapReach` ya no vuelve a contar los biomas por cada pieza que mira | 0,330 ms por fotograma, p99 0,606 | 0,031 ms, p99 0,058 |
| El mapa se monta de lo más cercano a lo más lejano, y los biomas desde la plaza | La plaza, entre 0,7 y 1,2 s; `Meadow`, hasta 1,7 s | La plaza, entre 0 y 0,3 s; `Meadow`, hasta 0,4 s |
| Un teléfono entra con los efectos en `Low` y sube solo si va sobrado | 566 piezas dibujadas desde el principio | 457, y 564 desde el segundo 20 en este PC |

La segunda fila es de la nube, con el reloj seis veces más lento. En la nube, nuestros bucles suman 0,65 ms por fotograma en `High` y 0,42 en `Low`.

En `High` se ve igual: `autonomo\galeria\t-telefono.jpg`.

## Decisiones

Provisionales, tomadas el 2026-12-25 con la autonomía que el usuario dio al orquestador.

- **T-D01 · En `Auto`, un teléfono o una tableta empieza en `Low`.** Cambia D98, que empezaba en `High` y solo bajaba tras 15 s de carga y 5 s lentos: el
  teléfono barato pasaba lo peor justo al entrar. Sube a `High` una vez, si pasada la carga aguanta 5 s por encima de 50 fotogramas por segundo. Si
  después va lento, baja y se queda. A quien guardó una calidad en Roblox, o eligió `High` o `Low` en `Settings`, no le cambia nada.
  - Quien eligió `High` entra en `Low` hasta que llegan sus ajustes, a los 0,4–0,7 s en las medidas: la portada aún lo tapa, se va a los 3,7 s o después.
  - **Coste si es un error:** los números están en `Config/Effects`. Un teléfono que no pasa de 30 fotogramas se queda en `Low` aunque pudiera con más.
- **T-D02 · Las mallas no hacen cola.** Se probó a pedir antes las del mapa y luego las demás de 16 en 16 (`c56500b2`, revertido). El mapa llegaba igual, y
  las bestias tardaban más: las de `Meadow`, 0,5 s; todas, de 9 a 14 s. Con 48 a la vez daba lo mismo que sin cola.

## Sin comprobar

- **Un teléfono de verdad.** Es lo que falta para saber si entra bien: está en `docs/rendimiento.md`, con la tabla vacía.
- La primera entrada de todas, con las mallas sin descargar: en Studio ya estaban en el disco.
- La memoria no se volvió a medir.
