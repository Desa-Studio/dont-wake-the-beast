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
5. Lo que un cliente mande por un remoto que solo va del servidor al cliente se oye y se suelta (`Wire`).
6. En Studio, un cliente que se cambia la velocidad, la gravedad, el sitio o los muros no se mueve de donde dice el servidor.

## Decisiones

- **X1-D01 · `Net.over(make)` recibe quién crea los remotos,** como `Marketplace.over`: es la única forma de probar lo que hace el
  servidor cuando un cliente dispara un remoto al revés. Deshacerla: volver a crear los tres dentro de `Net.server`.
- **X1-D02 · El ataque al azar lleva semilla fija y exige que cada acción se cumpla alguna vez.** Sin eso, un azar que solo recoge
  negativas también saldría en verde; pasó en la primera corrida. Una acción nueva que el azar no consiga hacer pasar tumba esa prueba.
