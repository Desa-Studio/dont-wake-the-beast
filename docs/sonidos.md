# Sonidos: el encargo

Para la persona que hace los sonidos de `Carry a Sleeping Beast`. La tabla de trabajo se hace **de arriba abajo**: lo primero es lo que más cambia el juego.
Todo lo que suena hoy es provisional, sacado de la tienda de Roblox, y nadie del equipo lo ha escuchado todavía con calma.

**El juego en una frase:** entras de puntillas donde duermen bestias enormes, coges una en brazos y la llevas a tu corral antes de que se despierte.
El tono es de dibujos animados: tierno y cómico, nunca de miedo. Juegan muchos niños, y muchos en teléfono.

## Cómo entregar

- **Un archivo por sonido,** en wav, flac, ogg o mp3, con el número de la tabla en el nombre: `03-a-punto-de-despertar.wav`. Menos de 20 MB.
- **Pico a −3 dB y sin silencio al principio.** No hace falta que ajustes el volumen de uno contra otro: lo medimos y lo igualamos al ponerlos.
- **Que se entienda en el altavoz de un teléfono,** que casi no da graves. Un golpe o un ronquido necesita algo de cuerpo por encima de 300 Hz.
- **Los bucles tienen que cerrar solos:** el final pega con el principio sin hueco ni chasquido.
- **Sin palabras,** para que valga en todos los idiomas. Sí a gruñidos, bostezos, `shhh` y risas.
- **De los que se repiten mucho,** cortos y suaves: si a la décima vez cansan, no sirven.
- Tienen que ser tuyos o con licencia para usarse en un juego que gana dinero. Lo comprobado sobre ElevenLabs y las descripciones para cuatro
  de ellos están en [assets/audio/README.md](../assets/audio/README.md).

**Los cinco volúmenes.** Son una propuesta; el número es lo fuerte que se oirá dentro del juego (cuanto más cerca de 0, más fuerte).

| Nivel | Para qué | Número |
|---|---|---|
| Muy alto | Pasa pocas veces y para a todo el mundo | −13 |
| Alto | Hay que hacer algo ya, o es un gran premio | −16 |
| Medio | Lo que haces y te sale bien | −19 |
| Bajo | Lo que se repite sin parar | −22 |
| Fondo | Bucles que están debajo de todo | −27 |

## Tabla de trabajo

En la última columna, **«Cambiar»** es que hoy suena uno provisional: basta con el archivo. **«Nuevo»** es que hoy no suena nada: además del archivo, nos
toca a nosotros engancharlo en el juego.

### 1. El corazón del juego

| Nº | Sonido | Cuándo suena | Qué tiene que transmitir | Dura | Volumen | ¿Se repite? | Hoy |
|---|---|---|---|---|---|---|---|
| 01 | Ronquido | Hay una bestia dormida cerca; más fuerte cuanto más te acercas | «Qué grande y qué a gusto duerme». Animal, no persona; que no dé asco | 4 a 6 s | Fondo; bajo al lado | Bucle, casi todo el viaje | Cambiar (`Snore`) |
| 02 | Shhh | Calmas a tu bestia, a la de un amigo o al Gigante | Susurro cariñoso que hace efecto. **Es el gesto que define el juego y hoy no suena** | 2 s | Medio | Una o dos veces por viaje | **Nuevo** |
| 03 | A punto de despertar | Quedan 6 segundos para que se despierte; la pantalla ya late en rojo | Prisa. Un latido o un gruñido que sube, sin susto | 1 s | Alto | Bucle, 6 s como mucho | **Nuevo** |
| 04 | Se remueve | La bestia que llevas empieza a dormir mal: le queda menos de un tercio del sueño | «Uy, cuidado». Gruñido corto, con sueño y con duda | 1 s | Medio | Una vez por bestia y susto | Cambiar (`Restless`) |
| 05 | Rabieta | Se despierta y se escapa | Un enfado enorme y gracioso. Se pierde, pero da risa | 1,2 a 2 s | Alto | Una vez por fuga | Cambiar (`Tantrum`) |
| 06 | Coger la bestia | La levantas en brazos o la subes a la carreta | Algo pesado y blandito que se deja coger. Gusto | 0,5 s | Medio | Cada viaje | Cambiar (`Capture`) |
| 07 | En casa | La bestia entra en tu corral | «¡Lo lograste!». Alegre y corto | 1,5 s | Alto | Cada viaje | Cambiar (`Deliver`) |
| 08 | Monedas | Recoges lo que han dado tus bestias | Lluvia de monedas pequeña y rica | 0,5 s | Medio | Mucho: cada visita al corral | Cambiar (`Coins`) |
| 09 | Tropiezo | Pisas un bache, das con una piedra o saltas con la bestia encima | Golpe cómico, de cuerpo, que dice «eso la ha molestado» | 0,4 s | Medio | Varias veces por viaje | Cambiar (`Bump`) |
| 10 | Embestida | Una bestia salvaje te arrolla | Mucho más gordo que un tropiezo: golpe y mareo | 1 s | Alto | De vez en cuando | **Nuevo** (hoy, el mismo tropiezo) |
| 11 | Te ha oído | Pasas corriendo junto a una dormida: abre un ojo y te mira 10 segundos | «¿Eh?». Una nota corta que te frena en seco | 0,5 s | Medio | A menudo si corres | **Nuevo** |

### 2. Botones y noes

| Nº | Sonido | Cuándo suena | Qué tiene que transmitir | Dura | Volumen | ¿Se repite? | Hoy |
|---|---|---|---|---|---|---|---|
| 12 | Botón | Tocas cualquier botón | Toque limpio y de juguete | 0,1 s | Bajo | Sin parar | Cambiar (`Click`) |
| 13 | No se puede | Falta dinero, estás lejos, manos llenas… | «Eso no», sin regañar | 0,3 s | Bajo | A menudo | Cambiar (`Refused`) |

### 3. La noche, cada cinco minutos

Le pasa a todo el servidor a la vez, y hoy ocurre entera en silencio.

| Nº | Sonido | Cuándo suena | Qué tiene que transmitir | Dura | Volumen | ¿Se repite? | Hoy |
|---|---|---|---|---|---|---|---|
| 14 | Se acerca la noche | 15 segundos antes | «Corre, que viene algo bueno». Campanita y primeros grillos | 2 a 3 s | Medio | Cada 5 min | **Nuevo** |
| 15 | Cae la noche | La oscuridad cruza el mapa | Todo se calma: durante 20 segundos ninguna bestia se despierta | 3 s | Alto | Cada 5 min | **Nuevo** |
| 16 | De noche | Mientras dura | Nana, grillos, aire. Descanso | 20 s | Fondo | Bucle, 20 o 40 s | **Nuevo** |
| 17 | Amanece | Sale el sol y aparecen bestias nuevas | Salida de carrera, contento | 3 s | Alto | Cada 5 min | **Nuevo** |
| 18 | Luna Dorada | En vez del 15, una noche de cada cuatro | Lo mismo, pero mágico: más bestias raras | 3 s | Muy alto | Cada 20 min, más o menos | **Nuevo** |
| 19 | Siesta larga | En vez del 15, una de cada cinco | Un bostezo gigante y feliz: dura el doble | 3 s | Alto | Cada 25 min, más o menos | **Nuevo** |

### 4. Lo raro y lo enorme

| Nº | Sonido | Cuándo suena | Qué tiene que transmitir | Dura | Volumen | ¿Se repite? | Hoy |
|---|---|---|---|---|---|---|---|
| 20 | Aparece una Legendaria | Sale el aviso para todos | «¡Deja lo que estés haciendo!» | 2,5 s | Muy alto | Cada 10 o 15 min | Cambiar (`Legendary`) |
| 21 | Aparece una Sombra | El cielo se pone violeta, cae un rayo y tiembla el suelo | Asombro: esto no pasa nunca. Un segundo de tensión, el rayo y un eco. Sin miedo | 3 s | Muy alto | Una vez por hora | **Nuevo** |
| 22 | Cae una estrella | Se anuncia; tarda 10 s en llegar | Silbido brillante que promete algo | 2 s | Medio | Cada 10 min | **Nuevo** |
| 23 | La estrella llega | Toca a una bestia dormida y la cambia | Golpe de magia, brillante | 1,5 s | Alto | Cada 10 min | **Nuevo** |
| 24 | Aparece una de Cristal | Brota del suelo con una luz azul | Cristal que crece y tintinea | 1 s | Medio | De vez en cuando | **Nuevo** |
| 25 | El Gigante se remueve | Empieza; el suelo late cada 2,4 s | Algo enorme se mueve ahí debajo. Un latido hondo con pájaros que salen | 2,4 s | Medio | Bucle, 15 s, cada media hora | **Nuevo** |
| 26 | El Gigante abre el ojo | Hay un minuto para calmarlo entre todos | «¡Ay, que se despierta!» | 2 s | Muy alto | Cada media hora | **Nuevo** |
| 27 | El Gigante se duerme | Lo lográis: bosteza y una ola tibia cruza el mapa | Bostezo inmenso y alivio | 5 s | Muy alto | Cada media hora | **Nuevo** |
| 28 | El Gigante estornuda | No lo lográis: coge aire 1,2 s, suelta un `¡achís!` y se ríe | Carcajada. Nadie pierde nada | 4 s | Muy alto | Cada media hora | **Nuevo** |

### 5. Casa, premios y compras

| Nº | Sonido | Cuándo suena | Qué tiene que transmitir | Dura | Volumen | ¿Se repite? | Hoy |
|---|---|---|---|---|---|---|---|
| 29 | Salvar a la bestia | Se escapa y se te ofrece recuperarla durante 10 s | Esperanza, sin meter prisa | 1 s | Medio | Bucle, 10 s | **Nuevo** |
| 30 | Salvada | Usas la segunda oportunidad | Uf. Alivio y alegría | 1,5 s | Alto | Pocas veces | Cambiar (`Rescue`) |
| 31 | Por los pelos | Llegas a casa, o la calmas, en el último momento | Suspiro y risa | 1 s | Medio | De vez en cuando | **Nuevo** |
| 32 | Renacer | Tus monedas vuelan, salen los premios y tu corral se levanta de nuevo | La mayor fiesta del juego. A los 3 s, un golpe para el corral | 5,8 s | Muy alto | Diez veces en toda la partida | Cambiar (`Rebirth`; hoy se acaba a la mitad) |
| 33 | Primera de su clase | Traes una bestia rara que nunca tuviste: primero su sombra, a los 0,8 s ella | Redoble corto y «¡tachán!» | 3 s | Alto | Pocas veces | **Nuevo** (hoy, el 07) |
| 34 | Sube una mejora | La compras | Subir un escalón | 0,4 s | Medio | A menudo | Cambiar (`Upgrade`) |
| 35 | Bioma abierto | Se abre un sitio nuevo | Puerta grande y aventura | 1,5 s | Alto | Cuatro veces en toda la partida | Cambiar (`Unlock`) |
| 36 | Compra | Llega algo de la tienda | Gracias, ya es tuyo | 0,6 s | Medio | Pocas veces | Cambiar (`Purchase`) |
| 37 | Colección completa | Cobras el premio de un bioma entero | Orgullo. Más grande que una mejora | 1,5 s | Alto | Pocas veces | Cambiar (`Reward`; hoy es flojo) |
| 38 | Premio pequeño | Cobras una especie nueva, un código de regalo o a un amigo invitado; o vendes una bestia | Regalito | 0,6 s | Medio | De vez en cuando | **Nuevo** |
| 39 | Meta de entrenar | Ya tienes fuerza para la siguiente bestia | «¡Ve a por ella!» | 0,8 s | Medio | De vez en cuando | **Nuevo** |

### 6. La carreta y la caminadora

| Nº | Sonido | Cuándo suena | Qué tiene que transmitir | Dura | Volumen | ¿Se repite? | Hoy |
|---|---|---|---|---|---|---|---|
| 40 | Jaula a punto de romperse | Le queda menos de un tercio | Madera que cruje: «un golpe más y adiós» | 1 s | Alto | Una vez por viaje | Cambiar (`CageLow`) |
| 41 | Carreta rota | Se rompe y todo se escapa | Desastre de dibujos animados | 1 s | Alto | Pocas veces | Cambiar (`CartBreak`) |
| 42 | Sale la carreta | La sacas | Ruedas que arrancan, al instante | 0,8 s | Bajo | Cada viaje | Cambiar (`CartOut`; hoy tarda 0,2 s) |
| 43 | Aparcar la carreta | La guardas, o subes a entrenar | Dejar algo de madera en su sitio | 0,4 s | Bajo | Cada viaje | Cambiar (`CartPark`) |
| 44 | Caminadora | Mientras entrenas | Motor de juguete que da ritmo y no molesta en diez minutos | 5 a 8 s | Fondo | Bucle, lo que más rato suena | Cambiar (`Treadmill`) |
| 45 | Bebida de energía | La tomas; y otro, más apagado, cuando se acaba a los 5 min | Subidón, y bajón | 0,5 s cada uno | Medio | De vez en cuando | **Nuevo** |

### 7. El ambiente

| Nº | Sonido | Cuándo suena | Qué tiene que transmitir | Dura | Volumen | ¿Se repite? | Hoy |
|---|---|---|---|---|---|---|---|
| 46 | Música | Siempre | Tranquila, de puntillas. Que aguante una hora | 2 a 3 min | Fondo | Bucle | Cambiar (`Music`) |
| 47 | Lluvia | Un minuto cada siete en la pradera y el pantano. Entra y sale en 4 s | Lluvia blanda | 10 s | Fondo | Bucle | **Nuevo** |
| 48 | Viento | Igual, en el cañón (arena) y en la nieve (ventisca). Uno basta para los dos | Aire que empuja | 10 s | Fondo | Bucle | **Nuevo** |
| 49 | Ceniza | Igual, en el volcán | Brasas que crepitan, lejos | 10 s | Fondo | Bucle | **Nuevo** |
| 50 | Mascota | La tocas, o salta al llegar tú a casa | Ruidito de cría contenta | 0,4 s | Bajo | Cuando el jugador quiere | **Nuevo** |

**Si solo da tiempo a diez:** 02, 03, 01, 04, 05, 06, 07, 08, 15 y 17.

## Lo que suena hoy, medido

El 2026-12-25, en Studio, cada uno al volumen con el que sale en el juego. En los números, **más cerca de 0 es más fuerte**; una diferencia de 3 se nota y una de 10 suena al doble.
«En teléfono» quita los graves por debajo de 300 Hz, que es más o menos lo que pierde un altavoz pequeño. Es una aproximación, no un teléfono medido.

| Sonido | Fuerza | En teléfono | Pico | Empieza a los | Se oye hasta | Archivo |
|---|---|---|---|---|---|---|
| Rabieta | −11,9 | −11,9 | −3,2 | 0,02 s | 1,1 s | 1,4 s |
| Salvada | −12,9 | −12,9 | −2,0 | 0,07 s | 1,8 s | 5,1 s |
| Legendaria | −13,4 | −13,4 | −3,5 | 0,13 s | 2,7 s | 5,6 s |
| Carreta rota | −13,5 | −13,7 | −4,9 | 0,04 s | 0,5 s | 0,9 s |
| Renacer | −13,8 | −15,2 | −2,2 | 0,05 s | 3,3 s | 4,9 s |
| Se remueve | −14,2 | −14,2 | −6,1 | 0,10 s | 0,7 s | 0,9 s |
| Bioma abierto | −15,0 | −17,4 | −3,3 | 0,07 s | 1,1 s | 2,6 s |
| Compra | −15,7 | −16,0 | −0,4 | 0,01 s | 0,5 s | 0,9 s |
| Jaula a punto de romperse | −15,9 | −16,0 | −10,7 | 0,05 s | 0,9 s | 1,1 s |
| En casa | −17,0 | −19,5 | −3,3 | 0,06 s | 1,5 s | 2,9 s |
| Colección completa | −17,3 | −21,3 | −4,2 | 0,07 s | 1,1 s | 3,1 s |
| Tropiezo | −17,4 | −19,2 | −5,0 | 0,04 s | 0,4 s | 0,7 s |
| Sale la carreta | −18,2 | −19,1 | −6,2 | 0,24 s | 2,2 s | 2,6 s |
| Sube una mejora | −19,5 | −20,9 | −8,2 | 0,03 s | 0,4 s | 1,5 s |
| Música, su momento más fuerte | −20,1 | −23,8 | −9,6 | | | 132 s |
| Coger la bestia | −20,8 | −25,6 | −5,0 | 0,01 s | 0,2 s | 2,7 s |
| Caminadora (bucle) | −21,0 | −21,0 | −2,5 | | | 6,6 s |
| Ronquido, al lado (bucle) | −21,2 | −23,5 | −8,0 | | | 5,6 s |
| Aparcar la carreta | −22,2 | −25,3 | −1,0 | 0,01 s | 0,4 s | 1,3 s |
| Monedas | −23,0 | −23,1 | −0,6 | 0,02 s | 0,4 s | 1,7 s |
| No se puede | −23,6 | −23,9 | −11,9 | 0,02 s | 0,2 s | 0,3 s |
| Botón | −47,6 | −47,7 | −16,4 | 0,01 s | 0,02 s | 0,1 s |

### Los desnivelados

1. **El botón no se oye.** Dura dos centésimas y queda 24 por debajo del «no se puede», que es el siguiente más flojo.
2. **Lo que más se repite de bueno es lo más flojo.** Coger la bestia y las monedas suenan de 7 a 9 por debajo de que la bestia se remueva. En un teléfono,
   coger la bestia pierde otros 5 y queda por debajo de la música.
3. **«Se remueve» suena tan fuerte como renacer.** Es un aviso, pero la mayor fiesta del juego no puede quedar igual que un gruñido.
4. **La colección completa es floja para lo que celebra:** igual que un tropiezo, y en teléfono, por debajo.
5. **La rabieta es la más fuerte de todas.** Hoy va subida cinco veces, porque la grabación es muy floja.
6. **La caminadora tose.** Al volver a empezar tiene un hueco de una décima y media cada 6,6 segundos.
7. **La música se calla** algo más de un segundo cada dos minutos y pico, al volver a empezar.

### Los que se pisan

- **En casa + monedas + música** pasan del máximo (+3,1) si coinciden, y **Legendaria + caminadora + música**, por poco (+0,6): ahí puede distorsionar. Pasa porque los
  picos de monedas, compra y aparcar ya rozan el tope solos. Con el pico a −3 dB de tu entrega tendremos sitio para arreglarlo.
  **Desde el 2026-12-25 hay un limitador a la salida** (`AudioLimiter`, tope 0): medidas otra vez, ahora dentro del juego, esas dos mezclas dan +2,2 y +0,5 sin él y 0,0 con él; otras tres que se pasaban, también 0,0.
  Los 23 sonidos sueltos y las demás mezclas salen idénticos. Solo quita la distorsión, no hace sitio: el pico a −3 dB sigue haciendo falta. Nadie lo ha escuchado.
- **La carreta que se rompe** junta tropiezo, crujido, rotura y rabieta en un segundo. No satura (−1,4), pero no se distingue nada. Que cada uno tenga su sitio: el tropiezo,
  grave; la madera, en medio; la bestia, arriba.
- **El botón va siempre justo antes** de mejora, compra, bioma abierto y «no se puede». Tiene que ser cortísimo, y pegar con todos.
- **Un sonido no se solapa consigo mismo:** si se repite antes de acabar, se corta y empieza otra vez. Le pasa al tropiezo, y a la rabieta cuando se
  escapan varias. Que lo importante esté al principio.
- **Al subir a entrenar con la carreta fuera** suenan a la vez aparcar y la caminadora.
- **El juego no baja la música** cuando habla algo importante. Es cosa nuestra; está abajo.

## Si juegas sin sonido

Repasado leyendo el código, momento a momento, no jugándolo en silencio. **La partida entera se puede jugar sin sonido:** cada captura, entrega, fuga, noche, Legendaria y Gigante tiene su texto
o su dibujo. **Solo una cosa se sabe únicamente de oído,** y otras se ven tan poco que casi nadie las verá.

Las filas de la bestia que te oye, la jaula y el tropiezo tienen ya un temblor, por aprobar; la última columna dice lo que falta para que se entiendan del todo.

| Qué se pierde | Por qué | Qué lo arreglaría |
|---|---|---|
| **Una bestia dormida cerca que no sale en pantalla** | Solo la delata el ronquido. Y ni así dice de qué lado está | Una marca en el borde de la pantalla hacia la más cercana |
| **«Te ha oído»** | Solo abre un ojo y gira. Si no la miras, te enteras al ir a cogerla. Hoy tampoco suena: le falta a todo el mundo | Un `!` sobre ella durante esos 10 segundos |
| **La jaula casi rota** | Una barra pequeña se pone roja y late. No hay texto, y la carreta va detrás de ti | La misma orden grande que ya sale cuando la bestia va a despertarse |
| **Cuánto molesta un tropiezo** | La cámara tiembla un instante y la barra baja, sin decir cuánto | `-8` saltando de la barra |
| **La bestia salvaje que viene por detrás** | No avisa ni con sonido ni con dibujo | Lo mismo que «te ha oído» |
| **Se acaba la bebida de energía** | Su reloj desaparece y ya está | Un aviso corto |

- **En ordenador, con una ventana abierta por teclado** y una bestia encima, se van el borde rojo y la orden de calmarla; su barra sigue a la vista. En
  teléfono apenas puede pasar: con una bestia encima se van los botones que las abren.
- **Un «no» sin explicación:** si la oferta de salvar a la bestia caduca justo al pulsarla, suena el «no» sin una palabra.
- **Arreglado el 2026-12-25:** los carteles de la noche y de una Legendaria ya no se gastan tapados por otro aviso, y la mascota que no te puede seguir dice por qué.
- **Al contrario, se ve y no se oye:** los últimos seis segundos antes de despertarse tienen borde rojo y orden, pero ningún sonido. Es el 03.

## Lo que nos toca a nosotros

- **Enganchar los «Nuevo».** Un archivo nuevo no suena hasta que se pone en el juego.
- **Bajar la música** un momento en los «Muy alto».
- **Los pasos.** No los hemos tocado, así que deben de ser los de siempre de Roblox, también de puntillas. Sin escuchar. Si es así, tampoco los apaga el ajuste
  `Sound` del juego. Un juego de puntillas pide los suyos: se añaden a la tabla cuando lo confirmemos.
- **Subirlos a Roblox** lo aprueba el usuario cada vez. Hoy no se ha subido ninguno.

## Cómo se midió

- **Fuerza:** la sonoridad más alta en 0,4 s, con el filtro que imita al oído (el K de la norma BS.1770), sobre la grabación entera leída en Studio y multiplicada por su volumen
  en el juego. Es un solo canal: sirve para comparar unos con otros, no como cifra oficial de sonoridad.
- **Comprobado en vivo** con el medidor de Roblox en cinco de ellos: los picos coinciden en cuatro, con 0,3 de diferencia como mucho. En el botón, tan corto, el medidor se queda 6 por debajo.
- **Los que se pisan:** tres intentos por mezcla, todos empezando a la vez. Es el peor caso, no lo que pasa siempre.
- **«Empieza» y «se oye hasta»:** donde la grabación queda a menos de 30 de su punto más fuerte.
- **Falta lo principal: escucharlos.** Aquí nadie ha oído nada; un sonido puede medir bien y ser feo. Tampoco se han medido en un teléfono de verdad ni durante una partida.

Al cambiar uno, [assets/audio/README.md](../assets/audio/README.md) dice qué se toca. Las medidas crudas y la decisión de los cinco niveles, en
[la spec](../specs/008-tanda-2/t10-sonido.md).
