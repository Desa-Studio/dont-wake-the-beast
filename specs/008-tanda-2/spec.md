# 008 · Tanda 2

Aprobada por el usuario el 2026-12-25 a las 00:20: «Sí, las nueve. Aprovechan lo que queda hasta las 03:00; nada se sube ni se publica».
Sale de lo leído en Oddblock y de la investigación del tráiler.

## Qué se quería

Nueve mejoras pequeñas e independientes sobre la [tanda 1](../007-tanda-1/spec.md), entregadas en una ventana de trabajo.

## Qué entra

T4 y T6 a T13, en la tabla de abajo.

## Qué no entra

- T1, T2 y T3 (tráiler, vídeo de la página e iconos con protagonista) y T5 (piel pixelada): no están entre las nueve.
- Publicar el juego. La tanda empezó con «nada se sube ni se publica»; después el usuario aprobó subir los iconos en privado (00:47) y llevar a `main`
  lo que pasara las pruebas (01:41).
- Cambiar una ficha de bestia: las 25 están aprobadas como están.
- La fiesta de la primera entrega (`faceada4`) y la portada de carga (`dde0881b`, con su arreglo `1f0f823f`) no estaban en el encargo: son propuestas
  de T6 que el usuario aprobó después («Si, únelo», 02:26). Unidas en `5322cafc`.

## Criterios de aceptación

| Id | Criterio |
|---|---|
| C01 | Se sabe qué bestias se confunden de lejos. Siluetas de las 25 medidas y las parejas más parecidas listadas, sin cambiar ninguna ficha. Lámina enseñada al usuario. |
| C02 | Un jugador nuevo entiende qué hacer en su primer minuto. Los criterios 1 a 5 de t6-primer-minuto.md. El texto nuevo entra solo con el sí del usuario. |
| C03 | Jugadores falsos no encuentran fallos ni atascos en el servidor. Cinco personajes contra el servidor de las pruebas, con semilla fija. Fallos, atascos y sobras comprobados, solos y los cinco a la vez. |
| C04 | De día, las caras lisas se leen por la luz. La proporción entre sol y sombra y el color de la sombra, medidos en Studio antes y después. La noche, la Luna Dorada, el Gigante y los climas conservan sus números. Entra solo con el sí del usuario. |
| C05 | Los iconos de la interfaz son dibujos propios. El usuario elige el estilo de los tres primeros. 49 iconos subidos en privado y puestos en el juego. Una prueba comprueba que todo nombre tiene su imagen. |
| C06 | El sonido tiene su encargo y los avisos no se pierden. El encargo para quien hace los sonidos, con medidas y prioridad. Los avisos tapados esperan su turno y el «no» suena en todas partes. Los temblores se enseñan al usuario. |
| C07 | La cara de cada bestia cuenta cómo está. Cuatro caras para las 25 bestias, sin tocar las mallas aprobadas ni subir nada. El coste por fotograma medido en Studio. Entran solo con el sí del usuario. |
| C08 | Se sabe si el Gigante gana con tacos en relieve. Lámina con las dos versiones frente a la de hoy y su coste en triángulos. No se cambia nada en src/ ni se sube nada. |
| C09 | Nada se pisa en el teléfono más pequeño. Nada se pisa ni se queda ilegible en 640 × 360 y en los tres idiomas. Reglas nuevas de solapes, textos fuera de pantalla y contraste en las pruebas. |

## Líneas

| Línea | Qué | Detalle |
|---|---|---|
| T4 | Qué bestias se confunden de lejos | [t4-siluetas.md](t4-siluetas.md) |
| T6 | El primer minuto de un jugador nuevo | [t6-primer-minuto.md](t6-primer-minuto.md) |
| T7 | Cinco jugadores falsos | [t7-jugadores.md](t7-jugadores.md) |
| T8 | Luz de día para caras lisas | [t8-luz.md](t8-luz.md) |
| T9 | Iconos de la interfaz | [t9-iconos.md](t9-iconos.md) |
| T10 | Sonido: el encargo y los arreglos | [t10-sonido.md](t10-sonido.md) |
| T11 | Caras de calma a furia | [t11-caras.md](t11-caras.md) |
| T12 | Un Gigante con tacos en relieve | [t12-gigante-tacos.md](t12-gigante-tacos.md) |
| T13 | Ventanas y avisos que se pisan | [t13-ventanas.md](t13-ventanas.md) |
