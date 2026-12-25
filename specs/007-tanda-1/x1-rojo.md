# 007 · X1 Equipo rojo

Atacamos nuestro propio juego, solo en local, como lo haría un cliente modificado, y cerramos lo que ceda antes de publicar.
Aquí llega cada agujero **ya cerrado**: uno abierto no se cuenta en este repositorio, que es público.

## Qué verá el jugador

Nada. Un tramposo tampoco: pida lo que pida, no gana nada ni estropea el viaje de otro.

## Criterios

1. Cada petición que acepta el servidor tiene su ataque, su límite de ritmo y su prueba de forma (`Attacks`, `Rates`, `Shapes`).
2. La misma petición, dos veces en el mismo fotograma, se cumple una vez (`SameFrame`).
3. Salir a mitad y volver no repite ni una bestia ni una moneda, y entrar y salir no da más que quedarse (`ComeAndGo`).
4. Dos clientes que piden cualquier cosa en cualquier momento dejan el servidor entero: ninguna bestia en dos brazos, ningún
   perfil que no se pueda volver a cargar, ningún fallo contado (`Mayhem`, doce semillas).
5. Un personaje que está en ningún sitio, con una bestia o sin ella, no gana nada ni rompe nada (`Nowhere`).
6. Lo que un cliente mande por un remoto que solo va del servidor al cliente se oye y se suelta (`Wire`).
7. En Studio, un cliente que se cambia la velocidad, la gravedad, el sitio o los muros no se mueve de donde dice el servidor.

## Decisiones

- **X1-D01 · `Net.over(make)` recibe quién crea los remotos,** como `Marketplace.over`: es la única forma de probar lo que hace el
  servidor cuando un cliente dispara un remoto al revés. Deshacerla: volver a crear los tres dentro de `Net.server`.
- **X1-D02 · El ataque al azar lleva semilla fija y exige que cada acción se cumpla alguna vez.** Sin eso, un azar que solo recoge
  negativas también saldría en verde; pasó en la primera corrida. Una acción nueva que el azar no consiga hacer pasar tumba esa prueba.
- **X1-D03 · Cada jugador dice por nuestra red que su aviso de compra de un producto se cerró** (`PromptClosed`), y el servidor ya no lo toma del
  motor. Vale para todos los productos, no solo para `Second Chance`, y no da nada: lo pagado llega con su recibo. Si nadie lo dice, la ventana de
  escape y la espera de la tienda acaban a su hora, como antes. Los pases siguen igual: su aviso trae el resultado final. Cambia el paso de D89 y D86 por el
  que el servidor se entera. Deshacerla: volver a escuchar `PromptProductPurchaseFinished` en `Infra/Marketplace`.
- **X1-D04 · Un `Second Chance` regalado con la ventana de escape abierta se gasta en ese momento,** como uno guardado de antes (precisa D89): lo da un
  amigo que cuenta o un código. Vale también con el aviso de Roblox en pantalla; si el jugador paga después, lo pagado se guarda para la próxima.
  Deshacerla: que `Escape.check` vuelva a mirar solo la hora, y `promptClosed` solo el cierre.

## Evidencia

- **Nube (2026-12-24):** `tests/security` e `Infra/Net`, 295 pruebas en verde antes de las compras. Con un fallo puesto a propósito en `Trip`, `Mayhem` salta en 11 de 12 semillas.
- **Studio, un jugador:** teletransporte, `WalkSpeed` a 300, empuje ×1000, `NaN`, gravedad 0, portones borrados y carreta lanzada. El servidor no pasó de 18,2 studs
  por segundo ni dejó cruzar el portón. 3.000 peticiones en 0,2 s: pasan 10. Sin oyente, 60 MB se quedaban esperando en el servidor; con él, se sueltan.
- **Compras (X1-D03):** `security`, `Shop`, `Codes`, `Marketplace` y `ShopControls`, 535 pruebas en verde, con los códigos ya unidos. En Studio, con un producto
  inventado: aviso abierto, segunda petición `busy`; al cerrarlo sin comprar, el servidor se entera y la tercera abre otro. Falta verlo con un producto real pagado.
- **Lo nuevo de la tanda:** la noche, la bestia perdida, la estrella, el Gigante, la mascota, las insignias, los códigos y las invitaciones, leídos como
  atacante. Los códigos traen sus propios ataques (`Codes`).
- **Regalo con la ventana abierta (X1-D04):** siete pruebas de `WindowSaved` en rojo antes del arreglo y las ocho en verde después; con `Trip`, `Shop`, `Codes`,
  `Invites`, el tutorial y `security`, 635 en verde en la nube. No se vio en Studio.
- **Falta:** dos clientes de verdad a la vez.
