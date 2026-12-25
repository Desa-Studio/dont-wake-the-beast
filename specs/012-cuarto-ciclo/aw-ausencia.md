# 012 · AW Lo que paga la ausencia

Rama `aw-ausencia`, línea de X1. Sale del [segundo día](an-segundo-dia.md) de J4, problema 1: dos horas fuera pagaron 2,6 renacimientos y a los cuatro minutos no quedaba nada que comprar.

## Qué cambia

La ausencia paga lo que hace el corral, 2 h como mucho, y nunca más que **la mitad de lo que cuesta el siguiente renacimiento**. Si 3 minutos de corral son más que esa mitad, paga esos 3 minutos. Tras el décimo renacimiento no hay tope, solo las 2 h.

| Caso | Antes, 2 h | Ahora: 30 min, 2 h o una noche |
|---|---|---|
| J4 al volver (1 renacimiento, 54,6/s; renacer cuesta 150.000) | 393.120 | 75.000 |
| J4 al irse (2 renacimientos, 2.070/s; renacer cuesta 500.000) | 14.904.000 | 372.600 |
| Sin renacer, 20/s (renacer cuesta 20.000) | 144.000 | 10.000 |
| Sin renacer, 200/s | 1.440.000 | 36.000 |
| 10 renacimientos, 500.000/s | 3.600 M | 900 M a los 30 min; 3.600 M después |

![Antes y después, por renacimiento](aw-ausencia.png)

- El cartel `Makes … while you're away!` dice ese número y cambia al renacer o al comprar `2x Coins`.
- El saludo pasa de `(2h max)` a `(max)`: ya no lo decide solo el tiempo. En español y portugués, `(máx.)`.
- La miniatura y la descripción de la página siguen siendo verdad: no dan ninguna cifra.

## Cómo se comparó

Treinta partidas simuladas por casilla, de 11 h 40 min de juego. Dos jugadores: **el que busca** (sale a por especies nuevas y mira su dinero cada 5 minutos) y **el que repite** (hace lo mismo sin mirar). El juego se reparte en una sesión de 45 minutos al día o en tres de 15.

Cada casilla dice: lo que se cobra, en veces el siguiente renacimiento · en minutos de corral · y en qué parte de las vueltas ese cobro deja todo pagado (renacer, mejoras y siguiente bioma) a quien no lo tenía ya. Son medianas entre los renacimientos 1 y 9.

**El que busca**

| Regla | Una al día, 30 min | Una al día, 2 h | Tres al día, 30 min | Tres al día, 2 h |
|---|---|---|---|---|
| La de antes | 7,7 · 30 · 93 % | 30,4 · 120 · 100 % | 8,0 · 30 · 71 % | 33,1 · 120 · 88 % |
| Tope: el siguiente renacimiento | 1,0 · 4 · 19 % | 1,0 · 4 · 19 % | 1,0 · 3 · 14 % | 1,0 · 3 · 14 % |
| Tope: la mitad | 0,5 · 1 · 5 % | 0,5 · 1 · 5 % | 0,5 · 1 · 5 % | 0,5 · 1 · 5 % |
| Se frena: la mitad cada 10 min | 3,2 · 12 · 52 % | 3,6 · 14 · 60 % | 3,2 · 12 · 48 % | 3,8 · 14 · 54 % |
| **Elegida: la mitad, y 3 min al menos** | 0,7 · 3 · 9 % | 0,7 · 3 · 9 % | 0,8 · 3 · 16 % | 0,8 · 3 · 16 % |

**El que repite**

| Regla | Una al día, 30 min | Una al día, 2 h | Tres al día, 30 min | Tres al día, 2 h |
|---|---|---|---|---|
| La de antes | 0,6 · 30 · 5 % | 1,7 · 120 · 39 % | 0,7 · 30 · 36 % | 1,8 · 120 · 45 % |
| Tope: el siguiente renacimiento | 0,6 · 30 · 0 % | 1,0 · 51 · 0 % | 0,7 · 30 · 21 % | 1,0 · 51 · 15 % |
| Tope: la mitad | 0,5 · 19 · 0 % | 0,5 · 19 · 0 % | 0,5 · 16 · 20 % | 0,5 · 16 · 20 % |
| Se frena: la mitad cada 10 min | 0,3 · 12 · 0 % | 0,4 · 14 · 0 % | 0,4 · 12 · 20 % | 0,4 · 14 · 22 % |
| **Elegida: la mitad, y 3 min al menos** | 0,5 · 19 · 0 % | 0,5 · 19 · 0 % | 0,5 · 16 · 20 % | 0,5 · 16 · 20 % |

Una noche paga lo mismo que 2 h con todas: ninguna cuenta más de 2 h. Los renacimientos 0 y 10 no entran en estas medianas; están en la primera tabla.

## Decisiones

- **AW-D01.** Se elige la mitad porque el cobro acerca el renacimiento sin pagarlo, salvo a quien más produce (AW-D02). Con el tope entero de J4, volver ya paga el renacimiento y solo falta el `Speed`.
- **AW-D02.** Los 3 minutos están para quien mejor juega. Entre los renacimientos 2 y 6 su corral hace la mitad del renacimiento en dos minutos o menos, y cobrar eso tras una noche sería una burla. A cambio, ahí la ausencia aún paga entre 1 y 2,9 renacimientos (antes, entre 61 y 150), y a un corral de 200/s sin renacer, 1,8. En esos casos las monedas para renacer quedan pagadas y lo que falta es el `Speed`.
- **AW-D03.** El freno por tiempo se descarta: depende de la producción, que es lo que crece demasiado.
- **AW-D04.** `2x Coins` y `VIP` multiplican también el tope: quien tiene `2x Coins` cobra el doble siempre. Los paquetes de monedas no cambian.
- **AW-D05.** Nadie pierde lo guardado. Las monedas que ya estaban en el corral se quedan enteras; el tope solo mira lo que se hizo fuera. Vale desde la primera vuelta tras la subida, también para quien se fue leyendo la cifra antigua.
- **AW-D06.** Si un servidor se cae sin cerrar, lo que hizo el corral desde el último guardado (cada 5 minutos, o antes si pasa algo importante) vuelve como ausencia, y ahora con este tope. A quien más produce le puede costar unos 3 minutos de corral. Antes se recuperaba entero. Se acepta porque pasa pocas veces; lo ya guardado no se toca.
- **AW-D07.** El tope es por ausencia. Quien se va dos veces sin cobrar junta dos mitades, y sigue siendo menos que quedarse conectado.
- **AW-D08.** Si Roblox tarda en decir qué pases tiene el jugador, el saludo espera hasta 4 segundos (`WelcomeWaitSeconds`) y dice la cifra con el pase. Sin respuesta, dice lo que sabe, sin `(max)`; bajo la portada, lo que sepa cuando esta se vaya. La orden `Collect …!` y las flechas no esperan: salen enseguida y su cifra crece si llega el pase. Va en la séptima, rama `bc-saludo`.

## El fondo: las monedas sobran jugando

El orquestador tenía razón: la ausencia lo agrava, pero no es la causa. **Sin cobrar ninguna ausencia**, el que busca tiene todo pagado a los 2 minutos de empezar el camino al quinto renacimiento, que dura 53.

| Hacia el renacimiento | Dura | Monedas para renacer | Todo pagado | Lo que cuesta, en segundos de corral |
|---|---|---|---|---|
| 1 | 13 min | min 10 | min 13 | 92 |
| 2 | 25 min | min 11 | min 25 | 122 |
| 3 | 37 min | min 11 | min 18 | 46 |
| 4 | 42 min | min 3 | min 37 | 35 |
| 5 | 53 min | min 2 | min 2 | 34 |
| 6 | 64 min | min 2 | min 2 | 47 |
| 7 | 58 min | min 2 | min 2 | 105 |
| 8 | 65 min | min 4 | min 4 | 213 |
| 9 | 78 min | min 8 | min 8 | 391 |
| 10 | 105 min | min 15 | min 15 | 685 |

El freno es el `Speed`. Por eso cambiar la ausencia casi no mueve el décimo renacimiento del que busca (unas 9 h de juego con todas las reglas). El que repite sí lo nota: 10 h 2 min en vez de 9 h 24 min con una ausencia de 2 h al día.

Se probaron dos arreglos más, sin cobrar ausencias. **No están en el juego:**

| Prueba | Todo pagado, renacimientos 5, 6 y 7 | El que repite, los diez renacimientos |
|---|---|---|
| Como está | min 2, 2 y 2 | 10 h 23 min |
| `Canyon`, `Frost` y `Volcano` piden 3, 4 y 6 renacimientos | min 12, 16 y 10 | igual |
| Los renacimientos 3 a 8 cuestan de 2 a 8 veces más | min 10, 11 y 12 | 23 min más |

La primera es la mejor de las dos: frena al que se adelanta y no toca al que repite. Pero retrasa los biomas del que busca (`Volcano`, de 1 h 53 min a 3 h 58 min), y no basta: aun así, en esos tres tramos todo está pagado más de dos tercios del tiempo. Lo que falta es algo que comprar con monedas después de las mejoras.

## Lo que queda abierto

- El que busca sigue teniendo todo pagado pronto en los renacimientos 5 a 10. Eso lo arregla el fondo, no esta línea.
- `Collect 393.1K!` en la orden (problema 3 de J4) no es de esta línea.
- Son partidas simuladas. Falta que alguien juegue otro segundo día.

## Comprobado

- Prueba en rojo antes de construir: 14 fallos, los esperados.
- Con `tanda-1` unida (e6e4e377), en la nube y por tandas: 4.328 pruebas en verde y 37 saltadas. Son `shared`, `security`, la mayor parte de `client` y, del servidor, corral, tienda, VIP y guardado. Después solo cambiaron un comentario y documentos.
- Tipos, formato y arquitectura, limpios. La regla del juego da lo mismo que la simulada en 200 casos.
- Revisión con contexto limpio: ningún fallo grave. Corrigió AW-D02 y AW-D06.
- No se ha jugado en Studio ni se ha corrido la puerta completa.
