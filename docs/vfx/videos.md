# Trece vídeos, mirados por fotogramas

Vistos el 2026-12-24 en YouTube, parando en 13 a 25 instantes de cada uno. Los tiempos son aproximados: entre dos
fotogramas pudo pasar algo que no se ve. «Cómo está hecho» es lo que el autor enseña o dice; si es una
suposición, se dice. Dos se leyeron también con su transcripción (marcados con T).

## Golpes, columnas y rayos

### [Beam, VinFX](https://www.youtube.com/watch?v=4D-xS7QJhmY) · 7 s · Unity
| Segundo | Qué se ve |
|---|---|
| 1,5 a 2,5 | Trazos que giran alrededor de un punto y un dibujo circular en el suelo |
| 3,2 | Casi nada: todo se encoge |
| 3,35 a 3,45 | Una estrella de cuatro puntas |
| 3,55 | Pedazos del anillo |
| **3,65** | **Nada. Un instante vacío** |
| 3,75 a 3,85 | La pantalla se va a negro y el rayo es una mancha blanca con dientes |
| 4 en adelante | Vuelve el escenario; el rayo se queda, con un aro en la boca y humo debajo |

**Nos sirve:** el vacío antes del golpe, unos 0,1 s. Es gratis y hace más por el golpe que otra capa.
**No nos sirve:** la pantalla en negro con blanco encima. Es un destello, y pasa de nuestro tope.

### [Chromatic Opus, Plebarae](https://www.youtube.com/watch?v=V-zNBHnx1kY) · Roblox
| Segundo | Qué se ve |
|---|---|
| 0,8 a 1,4 | Rayos finos y oscuros que crecen de un punto a otro, como raíces |
| 1,6 | Una bola blanca y unos aros que se enredan |
| 1,8 | Golpe: blanco en el centro y los colores separados solo en el borde |
| 2,3 | Se vacía: humo y chispas |
| 2,6 a 3,4 | Columna sobre el blanco, con aros que **suben** por ella, a distintas alturas |
| 3,8 a 4,2 | Se va la luz y queda el humo, que tarda medio segundo más |

**Nos sirve:** aros que suben por la columna, en vez de otro en el suelo; y que lo último en irse sea el humo.

### [Lightning beam, the beanman](https://www.youtube.com/watch?v=yLebnMhq0Mk) · Roblox
| Segundo | Qué se ve |
|---|---|
| 1 a 7 | De noche: aro arriba, rayo recto y bola de chispas abajo. Azul intenso, blanco solo en el centro |
| 10 a 13 | **El mismo efecto de día, contra el cielo:** pálido, sin borde, casi blanco |
| 16 | Los dos fondos, uno al lado del otro |
| 22 a 29 | Las capas en fila, separadas |

**Nos sirve:** la prueba de que un efecto hecho solo de luz se pierde sobre un fondo claro. En `Frost` y contra el
cielo hace falta el borde oscuro. Y enseñar las capas en fila para revisarlas.

### [Dark magic, the beanman](https://www.youtube.com/watch?v=o7JVBrux0aE) · Roblox
| Segundo | Qué se ve |
|---|---|
| 1 | Una mancha oscura y blanda, sin luz |
| 2 a 3 | Dentro se enciende una bola azul violeta con una estrella blanca |
| 11 a 15 | Entera: centro blanco, cuerpo saturado y **púas negras** por fuera |
| 21 | Las capas en fila: casi la mitad son oscuras |

**Nos sirve:** para `Shadow`. La sombra llega **antes** que la luz y es más ancha que ella. Se ve bien de día.

### [Lightning + breakdown, Gali](https://www.youtube.com/watch?v=hxZbz_pIUI8) · Roblox · visto hasta 0:28
| Segundo | Qué se ve |
|---|---|
| 1 | Una bola dorada que carga, con manchas negras alrededor y en el suelo |
| 2 a 2,9 | Rayos cortos a su lado, cada uno en su sitio; la carga sigue |
| 3,2 a 3,5 | Todo se apaga. Quedan brasas y marcas negras en el suelo |
| 26 a 28 | Las capas aparte: carga, estrella y mancha del suelo |

**Nos sirve:** el oro se lee de día porque va sobre negro. Para `Golden`, un poco de sombra debajo.

### [Pillar explosion, ghxstying](https://www.youtube.com/watch?v=_EciT4WQizk) · 16 min · de Blender a Roblox
A 1:15 enseña el resultado: un cilindro blanco con el borde amarillo y rosa, muy ancho, que tapa el cielo. Hasta
9:35 modela dos tubos, uno dentro de otro; desde 11:15, en Studio, les pone chispas cuadradas de colores (13:00) y
trazos verticales que suben (14:00).
**Nos sirve:** los trazos que suben junto a la columna, que dan movimiento sin moverla. Las mallas no hacen falta:
`Ribbons` da lo mismo con cintas.

### [Meteor strike, MedionDev](https://www.youtube.com/watch?v=m1cxIOPMgDs) · Roblox
| Segundo | Qué se ve |
|---|---|
| 1,7 a 2,5 | En el sitio donde va a caer: columna rosa, aro y pedazos negros que suben |
| 2,9 a 4 | La columna se afina y espera |
| 4 | **Las sombras de las rocas ya están en el suelo; las rocas, todavía no** |
| 4,3 a 4,6 | Entra por arriba, con un aro blanco alrededor |
| 5 a 5,8 | Golpe naranja, humo negro encima y piedras |
| 6,3 a 8 | El fuego se apaga primero, después el humo. Quedan las piedras |

**Nos sirve:** es nuestra estrella fugaz. Primero el sitio, y la sombra en el suelo antes que el objeto: avisa a
quien mira abajo, que es quien está jugando.

### [Stylized explosion, Twist VFX](https://www.youtube.com/watch?v=J8uIGox3xfU) · 16 min · Roblox · T
Lo que explica mientras lo hace, resumido:
- **El destello del principio** dura de 0,03 a 0,05 s y es una textura llena por dentro. Con agujeros se nota.
- **Mucha velocidad y mucho `Drag`.** El fallo de quien empieza es soltar las partículas despacio: no hay golpe.
- **Velocidad al azar**, o llegan todas a la vez y dibujan una bola.
- **`VelocityParallel`** en lo que sale disparado: mirando a cámara queda plano.
- **El tamaño crece frenando**, igual que la velocidad.
- **El humo, negro y por debajo**, y dura un poco más que el fuego.
- **Si el tamaño late, reparte mucho los tiempos de vida**, o todas laten a la vez.
- **Un brillo por encima de todo**, casi transparente.

**Nos sirve** todo menos el destello corto: el nuestro sube en 0,12 s. **Cuidado:** él mismo quita capas al final.

### [Aprende VFX en Roblox Studio](https://www.youtube.com/watch?v=RdUMXGgEWxA) · 26 min
Recorre las propiedades una a una: color, transparencia, forma y hojas de fotogramas del emisor (2:30 a 14:00), el
haz (17:00) y, al final, un aura roja con su dibujo en el suelo (24:00). **Nos sirve** para quien no haya tocado nunca
un emisor. Su transcripción no explica nada: son bromas.

## Momentos de juegos

### [Steal an Egg: la noche](https://www.youtube.com/watch?v=N2-KjyeCZwQ) · 4:51 a 5:15
| Segundo | Qué se ve |
|---|---|
| 4:44 a 4:51 | Contador de la esquina en rojo, de 8 a 1. En el centro, además, su evento de Navidad |
| 4:52 | De golpe, en la base, ante un telón blanco. En él, una luna enorme y «10s» |
| 4:53 a 5:01 | Baja de uno en uno. El contador de la esquina ya es un sol |
| 5:02 a 5:03 | La luna y el número se borran. **Dos segundos sin nada** |
| 5:04 a 5:06 | «3», «2», «1», en negro. El telón se va poniendo rosa |
| 5:08 | Abierto, y todos corren. El cielo es rojo por el evento |

**Nos sirve:** confirma lo que medimos jugando ([noche-y-eventos.md](noche-y-eventos.md)). La cuenta final va aparte de la
primera, con un silencio en medio: otra vez el vacío antes del golpe.

### [Clima y mutaciones de Grow a Garden 2, Mirox](https://www.youtube.com/watch?v=M0u_btOSSlI) · 6 min · T
Día de 7 min y medio; noche de 2 min. Una de las noches puede ser luna de sangre, dorada o arcoíris. Cada clima reparte
**su** mutación: la nieve, la helada; los rayos, la eléctrica. En las lunas dorada y arcoíris caen rayos que cambian
plantas y aparecen semillas por el mapa. En pantalla, una barra arriba con el sol recorriéndola dice cuánto queda. A
3:05, la luna de sangre: aire y cielo rosa rojizo, y la barra con una luna roja.
**Nos sirve:** el color del cielo dice qué se puede ganar. Nuestra `Golden Moon` ya va así.

### [Los climas, en corto, BruhManGOD](https://www.youtube.com/watch?v=9MlR-ZveWow) · 1 min
Uno detrás de otro: lluvia, rayos y nieve cambian poco (cielo gris azulado). La lluvia de estrellas (0:43) pone el
cielo negro con líneas de colores; la luna de sangre (0:49), todo rojo sobre negro; la dorada (0:58), cielo negro con
una luna y un aro de oro **y el suelo verde de siempre**; la arcoíris (1:01), colores que giran.
**Nos sirve:** lo corriente cambia poco y lo raro, todo. Los números de mutación no coinciden con los del vídeo
anterior: ninguno de los dos vale como dato.

### [Luna de sangre en Steal a Brainrot](https://www.youtube.com/watch?v=75Tdn3lX1Qc) · 8 min
De día, cielo celeste (0:05). Con el evento, desde 1:06, cielo rojo muy oscuro y **el suelo sigue verde y claro**. Un
rótulo rojo en el mundo, sobre la tienda del evento, dice cuánto le queda. Otro cartel cuenta hacia atrás hasta la
próxima `Legendary` asegurada (6:11).
**Nos sirve:** tercer juego donde el evento es el cielo. Y una cuenta atrás hacia algo raro, a la vista de todos.

## Lo que se repite

1. **Un vacío antes del golpe**, de 0,1 s en un efecto a 2 s en una cuenta atrás (VinFX, Plebarae, Steal an Egg).
2. **Lo oscuro va con lo claro**, y a veces llega antes (los dos de the beanman, Gali, MedionDev).
3. **El sitio se marca antes** de que llegue nada (MedionDev, VinFX).
4. **La luz se va primero y el humo después** (Plebarae, MedionDev, Twist VFX).
5. **El evento es el cielo; el suelo se queda jugable** (los tres juegos).
