# AL · El pijama se gana

Línea de M1, rama `al-pijama`. El del pijama azul de estrellas es la cara del juego (icono, miniaturas, tráiler, vídeo de la página), y dentro
del juego nadie puede llevarlo. Desde ahora se gana en el primer renacimiento.

## Diseño

1. **Quién lo lleva.** Quien ha renacido una vez y no lo ha apagado. «Ganado» no se guarda: sale de `rebirths >= 1`. Se guarda solo el
   interruptor, `settings.pajamas`, encendido de entrada: es la versión 12 del perfil. Quien ya había renacido lo encuentra puesto al entrar.
2. **Cómo lo ven los demás.** El servicio `Pajamas` escribe un atributo en el `Player`, como la mascota (`Services/Companions`), y cada cliente
   viste a quien lo tenga (`Controllers/PajamasView`). El servidor no toca el cuerpo de nadie: quitarlo es dejar de dibujarlo.
3. **De qué está hecho.** El cuerpo es una plantilla de ropa plana (`Shirt` y `Pants` con una textura nuestra), que Roblox ajusta sola a R6, R15 y
   cualquier talla. El gorro, su cola con borla y las dos zapatillas son cuatro mallas propias, soldadas a la cabeza y a los pies de cada cuerpo y
   con su tamaño. La cola se balancea al andar.
4. **Qué se aparta mientras se lleva.** La ropa de capas, los sombreros y los zapatos, sin borrarlos: se dejan de ver en cada cliente y vuelven
   al quitarlo. Pelo, cara, espalda y lo que cuelgue del cuello se quedan.
5. **Cuando no cabe.** Un pie o una cabeza fuera de lo normal se queda sin esa pieza, nunca con una rota. El gorro sube sobre el pelo grande.
6. **Dónde se cuenta.** En la escena del primer renacimiento, la cámara empieza en el jugador, que se viste con un estallido de estrellas, y sale
   su tarjeta. La ventana de renacer lo enseña antes, como lo que se gana. En `Settings`, un interruptor que solo sale cuando ya es suyo.

## Lo que descarto

| Idea | Por qué no |
|---|---|
| Ropa y accesorios de catálogo | Prohibido por el encargo, y se venderían fuera del juego |
| Cambiar el `HumanoidDescription` en el servidor | Rehace el cuerpo entero, exige accesorios de catálogo y hay que guardar el avatar para devolverlo |
| Ponerle al jugador el cuerpo del tráiler | Le quita su avatar: el encargo pide no perder nada |
| Las mallas del vídeo, cuerpo incluido, encima del avatar | Solo encajan en el R15 normal, y son 40.000 triángulos por persona |
| Ropa de capas nuestra (`WrapLayer`) | No funciona en R6, y ocho a la vez pesan más que una textura |
| La cara del protagonista | La cara es del jugador |
| Orejas de conejo que se mueven | Cuatro piezas más por persona para algo que apenas se ve desde la cámara del juego |
| Enseñarlo en `Settings` con candado antes de ganarlo | La promesa va en la ventana de renacer, que es donde se decide |

## Decisiones

- **AL-D01.** Gratis siempre, sin tienda y sin otra vía que renacer.
- **AL-D02.** El interruptor vive en `settings`, con lo que se elige, y no en un campo suelto: comparte acción, guardado y reintentos.
