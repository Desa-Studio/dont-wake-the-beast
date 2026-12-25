# 009 · B Ayudar a un amigo, que se vea y se agradezca

## Qué se quería

Que jugar con amigos se note. Ya se podía calmar la bestia de otro, pero solo se sabía estando pegado a él, quien la llevaba seguía corriendo y la ayuda
se cortaba, y al acabar nadie decía nada.

## Criterios

| Id | Criterio |
|---|---|
| B-C01 | A 150 studs o menos, sobre quien lleva una bestia inquieta (30 de sueño o menos) sale `Help!`, si quien mira tiene las manos libres y un `Calm` |
| B-C02 | Con uno solo en el servidor, con las manos ocupadas, sin `Calm`, en el primer viaje del tutorial o en un bioma que no tiene abierto, no sale nada |
| B-C03 | Al empezar la ayuda, quien lleva la bestia lee al momento `Stand still!` y quién le ayuda, por delante de cualquier otra frase del viaje, y su orden de peligro se calla. Se repite cada 6 s como mucho |
| B-C04 | La ayuda se empieza a 8 studs o menos y aguanta hasta 20 |
| B-C05 | Al acabar, los dos leen `Thanks!` con el nombre visible del otro; a quien le quedaban 6 s o menos, `Saved it!` y el nombre |
| B-C06 | Calmar una bestia inquieta paga a quien ayuda 10 s de lo que da su corral, 20 monedas como poco; a la misma persona, una vez cada 5 minutos, y 3 veces cada 10 minutos en total |
| B-C07 | Salir y volver a entrar en el mismo servidor no borra esos topes. Sin premio, el `Thanks!` sale igual, sin monedas |

## Decisiones

Todas provisionales, tomadas el 2026-12-25 con la autonomía que el usuario dio al orquestador. Los números, en `Config/Help`.

- **B-D01 · La ayuda aguanta hasta 20 studs, no hasta 8.** Quien lleva la bestia va a 16 studs por segundo o más y no sabe que le ayudan: con 8 se salía
  antes de poder parar. Con 20 tiene cerca de un segundo. Matiza D23, que sigue valiendo para empezar. *Deshacerla:* `KeepStuds = 8`.
- **B-D02 · Se paga por la bestia inquieta, no por cualquiera.** Una ayuda a una bestia que duerme bien se agradece, pero no se paga.
- **B-D03 · El premio sale del corral de quien ayuda y no de la bestia.** Así vale lo mismo ayudar a un nuevo que a uno avanzado. Tres premios de 10 s cada
  10 minutos son, como mucho, un 5 % de lo que da el corral. *Deshacerla:* `RewardSeconds` y `RewardMin`.
- **B-D04 · La marca es azul, como el botón `Help`.** El rojo ya dice `Too heavy`. Se ve a través de las rocas, porque el amigo casi nunca está a la vista.
- **B-D05 · El «gracias» lo dice el juego solo.** No hay botón que pulsar ni texto que escribir: quien lleva una bestia no tiene manos para eso.
- **B-D06 · En el último momento, quien se salva sigue leyendo `Saved it!`, con el nombre debajo.** Es la misma frase de J2 y ahora dice gracias a quién.
- **B-D07 · Los topes viven en el servidor y no en el perfil.** En otro servidor empiezan de cero. Son 10 s de corral por ayuda y cambiar de servidor
  cuesta más tiempo que eso; guardarlos pediría otra versión del perfil. *Deshacerla:* `paid` en `Trip/Help`.
