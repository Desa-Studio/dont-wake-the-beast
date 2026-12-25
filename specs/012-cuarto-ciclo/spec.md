# 012 · Cuarto ciclo: que apetezca volver

**En marcha** (sexta subida). Lo decidió el orquestador el 2026-12-25 con la autonomía del usuario. Mira el segundo día, una hora fija a la que merece la pena entrar y una tienda que no apriete a un niño.
Sale de la pasada de Q1 sobre la quinta, del estudio de tienda y pantalla (H31 a H36, en la carpeta contenedora) y de que el usuario pidió eventos cada cierto tiempo.

## Qué verá el jugador

- Gana el pijama de estrellas en su primer renacimiento y puede quitárselo ([AL](al-pijama.md), ya unida).
- La ayuda que no llega a completarse deja de repetir avisos a quien lleva la bestia (AM).
- En el tutorial no le llegan avisos del Gigante, no se le pide parar si va a llegar antes, y `Capture` funciona llegando corriendo (AO).
- Empieza con un `Second Chance` guardado y la tienda le habla con sus monedas, sin prisa ni latidos repetidos (AP).
- Una hora a la semana, el sábado, todas las noches traen sorpresa (AS).
- Su personaje pone caras: susto, alegría y sueño (AU).

## Criterios

| Id | Línea | Criterio |
|---|---|---|
| C01 | AL | Gratis, solo por renacer, con interruptor en `Settings`; no se pierde nada del avatar |
| C02 | AM | Las ayudas de buena fe se completan igual que hoy; la que se repite sin completarse no molesta |
| C03 | AN | 45 minutos como quien vuelve al día siguiente, con los cinco problemas y su arreglo propuesto, sin arreglar nada |
| C04 | AO | Las tres cosas, con prueba en rojo y jugadas a paso de nuevo y a 45 studs por segundo |
| C05 | AP | `Second Chance` de regalo a cada jugador nuevo y oferta de 10 s sin número; `2x Coins` con sus monedas; `Shop` late una visita; la meta del carro cuenta monedas (H32, H34 a H36) |
| C06 | AQ | La memoria de Luau del cliente, medida a los 2, 10 y 20 minutos; arreglado lo que sobre o explicado |
| C07 | AR | Ninguna espera de más de un fotograma sin motivo escrito; `tests/client` en verde en la nube y dos veces seguidas en Studio con el PC cargado |
| C08 | AS | Igual en todos los servidores, sin nada que comprar ni que perder; adelanta un 10 % como mucho de lo que falta para renacer; **apagada al subir** |
| C09 | AU | Vistas en seis avatares; sin coste apreciable con ocho; apagadas en `Low`. Si no se ven a la distancia de juego, no se hacen |

## Queda fuera

- Crear la tienda, encender la fiesta, abrir el juego y gastar: son del usuario.
- El precio por país (H33): lo decide el usuario.
- Volver a enseñar el vídeo con el pijama y las caras: después.

AP cambia D89, los 5 s de la [spec 001](../001-lanzamiento/spec.md) y el escenario E18: se anotará en `decisions.md` de esta spec.
