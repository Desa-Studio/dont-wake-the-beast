# U · Cómo aparece una bestia

Rama `a1-despertares`, con `tanda-1` hasta `177d3349`.

## Qué se quería

1. En `Meadow` las bestias vuelven antes cuantos más cazan ahí, y con ocho jugadores 3 de cada 120 salen a menos de 20 studs de alguien, de golpe. Que lleguen con gracia.
2. En la ficha de la caminadora se veían un momento los ojos antes que el cuerpo.

## Qué se hizo

- **Una bestia que nace delante de ti brota del suelo.** Crece en 0,4 s, se pasa un poco de su tamaño y vuelve, con un pop de tierra y dos colores de su bioma: pétalos en `Meadow`, hojas en `Swamp`, arena en `Canyon`, nieve en `Frost` y brasas en `Volcano`.
- **Con menos movimiento** aparece con un fundido de 0,3 s, sin pop. Con menos efectos crece, sin pop.
- **La que nace a más de 120 studs, detrás o fuera de la vista** se dibuja como siempre: ni crece ni suelta nada.
- **Los ojos y el cuerpo salen juntos** en todas las fichas y películas, y en la que brota.
- **La que acaba de nacer no choca con nadie** hasta que se ve entera y no queda nadie donde está.

El código está en `BeastView/Births`, `Rules/BirthRules` y `Config/Births`; los pops, en `Config/EffectLooks` (`MeadowSprout` y sus cuatro hermanos). `BeastView/Stature` es código que ya estaba en `BeastView`, que no tenía sitio para más.

## Por qué salían antes los ojos

La malla ya estaba bajada, pero el motor tarda de 0,2 a 0,35 s en pintar una que no ha pintado hace poco. Los ojos son piezas simples y salen al instante. Medido en vídeo, en una ventana de prueba con el dibujo que usan la colección, el corral, la película y la caminadora: pasaba la primera vez que se veía cada especie; la segunda, salían a la vez.

## Decisiones

- **U-D01 · El servidor dice cuándo nació.** Cada modelo lleva `BornAt`. Sin eso, el cliente no distingue la que nace de la que entra en su zona al acercarse, y todas brotarían al caminar.
- **U-D02 · Cada bestia brota una sola vez.** Ni al volver a dejarla en el suelo ni al cambiar de dibujo.
- **U-D03 · La cara de una ficha espera 0,5 s la primera vez que se ve esa malla**, y nada si se vio en los últimos 30 s. Mientras, la bestia lleva los ojos de su malla. Solo cuenta el tiempo en que la ficha está a la vista: la de la caminadora se prepara escondida durante el tutorial, y las del corral, fuera del desplazamiento (`BeastView/Sight`).
- **U-D04 · La que brota espera la misma señal**, 1,5 s como mucho: hasta entonces es un punto en el suelo. Ya se puede cargar, porque para el servidor existe.
- **U-D05 · Si pasas corriendo junto a una que brota, te oye al acabar de crecer.** Antes se quedaba medio hundida; lo encontró la revisión.
- **U-D06 · Solo espera la que se ve con su cuerpo.** De lejos se pinta otra malla, sin cara, y brota sin esperar.
- **U-D07 · Sin sonido.** Los sonidos los lleva otra persona.
- **U-D08 · El servidor la vuelve sólida a los 2,5 s de nacer**, y solo si no hay nadie a menos de 10 studs; si lo hay, espera a que se aparte (`Services/Beasts/Newborns`). Los 2,5 s son lo más que tarda en verse entera (1,9) y un margen para quien se entera tarde. Los 10 studs son lo que ocupan la bestia y el jugador, y lo que avanza quien corre entre dos miradas. Vale para todas, también las descarriadas y la del tutorial. Mientras, se puede cargar igual. Quien se queda a su lado la atraviesa: se prefirió eso a dejar a alguien dentro.

## Coste

En Studio, en PC: una bestia que crece cuesta unos 0,5 ms por fotograma durante 0,4 s, 1,3 ms el peor. Cuando no nace ninguna, nada.

## Comprobado

- En Studio, en vídeo, con el código final: la ficha de la caminadora al acabar el tutorial, y el corral con ocho bestias, abriéndolo y desplazándolo.
- En Studio, en vídeo: 15 especies brotando en `Meadow`, también las que ese cliente no había visto nunca, y el fundido de dos `Epic`.
- `D:\desa-studio-trabajo\autonomo\galeria\u-llegadas.gif` (antes y ahora) y `u-ojos.png`.
- En Studio, corriendo con la tecla W contra una recién nacida, a 16 y a 30 studs por segundo. Antes: el choque frenaba hasta 0,6 y 5,7, y el personaje se subía 2 studs encima. Ahora: la cruza sin frenar ni subir.
- En Studio: parado 5 s dentro de una, no se volvió sólida hasta que el personaje estuvo a 12 studs. A 45 studs por segundo, en cinco carreras cronometradas para llegar justo entonces, nunca se volvió sólida con él a menos de 15.
- Pruebas de lo afectado, en verde, en la nube.

## Qué falta

- Teléfono, real o simulado. Ahí la espera de los ojos podría ser más larga que los 0,5 s que se dan.
- La colección no se volvió a mirar con esto: usa el mismo dibujo que las otras dos.
- Si dejas de correr justo mientras una brota a tu lado, no te mira, aunque el servidor sí sabe que te oyó. Dura menos de un segundo.
- Con ocho jugadores de verdad cazando a la vez.
- Quien empieza a verla con más de 0,6 s de retraso, por un tirón de red, puede chocar con ella mientras le crece. Si está a menos de 10 studs, no.
