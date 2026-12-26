# 014 · DM Hasta dónde se te oye

Línea de A1, rama `a1-onda-ruido`, desde `tanda-1` (`23881eb8`). 25-12. No se une hasta que la séptima esté en `main`.

## La regla, tal como es

La idea encaja, con tres matices que salen del código (`Services/Beasts/Loose`):

- **Solo hace ruido el `Sprint`.** Andar, saltar o cargar no se oye.
- **Que te oiga no la despierta.** Esa bestia no se deja cargar por ti durante 10 s; por los demás, sí.
- **Cuenta el botón, no los pies.** Quieto con `Sprint` pulsado también se te oye.

Nada de eso cambia.

## Qué se hizo

- **Una onda en el suelo.** Nace en los pies, llega en 0,35 s justo hasta donde se oye (`Config/Trip.NoticeDistance`, 12 studs) y se borra antes del segundo. Se repite mientras
  corres y va contigo.
- **Raya blanca, fina y entera:** hay una dormida cerca y no te oye. **Naranja, gruesa y rota en diez trozos:** alguna te oye. Se distinguen sin ver el color.
- **La primera vez que una te oye, una vez en la vida:** `Running is loud!` · `Walk near sleeping beasts!`. En español, «¡Correr hace ruido!» · «¡Camina cerca de las dormidas!»;
  en portugués, «Correr faz barulho!» · «Ande perto das feras dormindo!».
- **Arreglo de paso:** quieto con `Sprint` pulsado, el servidor no te dejaba cargar la bestia y su cartel seguía diciendo `Easy`. Ahora dice `It heard you!`.

El código: `Controllers/NoiseView`, `Rules/NoiseRules` y `Config/Noise`. La frase va por `CrossCutting/HazardTips`, como la de los hoyos.

## Cuándo no sale

- Sin una dormida a menos de 24 studs, el doble de lo que se oye.
- **Sin sitio para otra bestia:** de vuelta a casa hay que correr, que te oigan no cambia nada y mandan los avisos de peligro. Por lo mismo, la frase solo se dice con las manos libres.

## Decisiones

- **DM-D01 · La onda va con el jugador** y no se queda donde nació: a 45 studs por segundo, el sitio donde nació ya no dice nada.
- **DM-D02 · Con menos movimiento es una raya quieta,** del tamaño entero, mientras dura el ruido.
- **DM-D03 · La frase la decide el servidor,** con una señal nueva, `Beasts.Heard`, que solo avisa. Se guarda en `metHazards`, sin versión nueva del perfil. Quien ya jugaba la verá una vez.
- **DM-D04 · Naranja, y no el morado de `It heard you!`,** porque en el suelo se confundiría con las flechas del tutorial.
- **DM-D05 · No usa nada de `Effects`:** lo rehace V1 y espera al usuario.
- **DM-D06 · `Infra/Preload`** es código que estaba en `Main.client`, que con 400 líneas no admitía otro controlador.

- **DM-D07 · La raya blanca lleva un borde oscuro a cada lado,** de 0,14 studs. En la nieve de `Frost`, de día, casi no se veía. De noche ya se veía, y la naranja se ve siempre: no lleva.
- **DM-D08 · El borde, de 0,08 en pantalla grande y de 0,14 en el teléfono** (26-12, `NoiseRules.edgeOn`). En PC el de 0,14 parecía una vía. En un `iphone_7` simulado, el de 0,08 mide menos de un
  píxel: se rompe en puntitos y en la nieve casi se pierde. El corte está en 560 px de alto: las tabletas llevan el fino. Fotos: `dm-borde-fino-pc.png` y `dm-borde-fino-telefono.png`.

## Coste

En `samsung_galaxy_a06` simulado, calidad 3, `Low`, con 55 bestias alrededor: `NoiseView` cuesta 0,03 ms por fotograma mientras corres (0,17 el peor), con las mismas llamadas de dibujo
(168). El tiempo de dibujo se movió entre 7,8 y 9,1 ms, con la onda y sin ella. Sin correr, solo pregunta diez veces por segundo si corres.

## Comprobado

- **Studio, `samsung_galaxy_a06` simulado:** corriendo entre bestias, la blanca con una a 19 studs, la naranja al acercarse a otra, la frase, `It heard you!` y la bestia mirando. En la misma
  partida, la segunda vez que me oyeron no hubo frase.
- **Studio, PC:** las dos ondas, quieto con `Sprint` pulsado. El naranja se cambió después por uno más vivo, visto ya en el teléfono.
- **Imágenes:** `D:\desa-studio-trabajo\autonomo\galeria\dm-onda-ruido.gif` y `.png`.
- **Pruebas:** las del comportamiento nuevo, en rojo antes que el código; las de los textos y la de morir corriendo se escribieron con él. Un revisor con contexto limpio: nada que bloquee.
  Arreglado lo que encontró: con la cámara a más de unos 68 studs, la onda podía decir «nadie te oye» cuando sí; al cartel le pasaba lo mismo.

## Qué falta

- Con menos movimiento no se ha mirado en Studio.
- **El borde** se vio en PC, en `Frost` de día, y en `samsung_galaxy_a06` simulado, en `Frost` de noche. En el teléfono, de día, no. Lo grueso que se veía en PC, en DM-D08. Su coste no se midió: son dos adornos más mientras la blanca se ve.
- Un teléfono de verdad, y ver la frase en español y portugués en pantalla. La tabla de textos hay que volver a subirla.
- Rozando una bestia a 11 o 12 studs a mucha velocidad, el servidor puede oírte sin que salga la naranja: él mira el tramo recorrido, y la onda, el sitio de cada instante.
- Al alejarte, la naranja termina su onda antes de volver a blanca: hasta 1,1 s.
- Quieto con `Sprint` pulsado, la frase habla de correr. Es la regla la que cuenta el botón.
