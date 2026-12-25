# 009 · B Ayudar a un amigo, que se vea y se agradezca

## Qué se quería

Que jugar con amigos se note. Ya se podía calmar la bestia de otro, pero solo se sabía estando pegado a él, quien la llevaba seguía corriendo y la ayuda
se cortaba, y al acabar nadie decía nada.

## Criterios

| Id | Criterio |
|---|---|
| B-C01 | A 150 studs o menos, sobre quien lleva una bestia inquieta (30 de sueño o menos) sale `Help!`, si quien mira tiene las manos libres y un `Calm` |
| B-C02 | Con uno solo en el servidor, con las manos ocupadas, sin `Calm`, en el primer viaje del tutorial o en un bioma que no tiene abierto, no sale nada |
| B-C03 | Al empezar la ayuda, quien lleva la bestia lee al momento `Stand still!` y quién le ayuda, por delante de cualquier otra frase del viaje, y su orden de peligro se calla. Sale cada vez que empieza una ayuda (Q-D07) |
| B-C04 | La ayuda se empieza a 8 studs o menos y aguanta hasta lo que corre en 2,5 s quien lleva la bestia, con 20 de mínimo (Q-D09) |
| B-C05 | Al acabar, los dos leen `Thanks!` con el nombre visible del otro; a quien le quedaban 6 s o menos, `Saved it!` y el nombre |
| B-C06 | Calmar una bestia inquieta paga a quien ayuda 10 s de lo que da su corral, 20 monedas como poco; a la misma persona, una vez cada 5 minutos, y 3 veces cada 10 minutos en total |
| B-C07 | Salir y volver a entrar en el mismo servidor no borra esos topes. Sin premio, el `Thanks!` sale igual, sin monedas |

## Decisiones

Todas provisionales, tomadas el 2026-12-25 con la autonomía que el usuario dio al orquestador. Los números, en `Config/Help`.

- **B-D01 · La ayuda aguanta hasta 20 studs, no hasta 8.** Quien lleva la bestia va a 16 studs por segundo o más y no sabe que le ayudan: con 8 se salía
  antes de poder parar. Con 20 tiene cerca de un segundo. Matiza D23, que sigue valiendo para empezar. *Deshacerla:* `KeepStuds = 8`. Ampliada por Q-D09 para quien corre más.
- **B-D02 · Se paga por la bestia inquieta, no por cualquiera.** Una ayuda a una bestia que duerme bien se agradece, pero no se paga.
- **B-D03 · El premio sale del corral de quien ayuda y no de la bestia.** Así vale lo mismo ayudar a un nuevo que a uno avanzado. Tres premios de 10 s cada
  10 minutos son, como mucho, un 5 % de lo que da el corral. *Deshacerla:* `RewardSeconds` y `RewardMin`.
- **B-D04 · La marca es azul, como el botón `Help`.** El rojo ya dice `Too heavy`. Se ve a través de las rocas, porque el amigo casi nunca está a la vista.
- **B-D05 · El «gracias» lo dice el juego solo.** No hay botón que pulsar ni texto que escribir: quien lleva una bestia no tiene manos para eso.
- **B-D06 · En el último momento, quien se salva sigue leyendo `Saved it!`, con el nombre debajo.** Es la misma frase de J2 y ahora dice gracias a quién.
- **B-D07 · Los topes viven en el servidor y no en el perfil.** En otro servidor empiezan de cero. Son 10 s de corral por ayuda y cambiar de servidor
  cuesta más tiempo que eso; guardarlos pediría otra versión del perfil. *Deshacerla:* `paid` en `Trip/Help`.
- **B-D08 · Pulsar `Calm` otra vez no la corta, ni la propia ni la de un amigo.** Un niño asustado pulsa cinco veces, y la segunda deshacía la primera: en una partida se perdieron cuatro bestias así, con calmas sin gastar. Para cortarla basta con andar, como antes. Cambia la parte de D58 y D59 que habla de pulsar para cancelar: el servidor aún entiende `CalmCancel`, pero el juego ya no lo manda. Tras una calma que termina bien, otra pulsación no cuenta durante 1 s (`CalmAgainSeconds`): quien sigue pulsando no gasta otra carga sin querer.
- **B-D09 · Pulsar antes de pararse también vale.** El servidor espera 1,8 s a que quien pidió la calma se pare (`CalmWaitSeconds`), y cada pulsación durante la espera la renueva. Con el botón mantenido se sigue pidiendo cada 0,6 s hasta que una calma termine bien, también si un paso la corta a medias, y ahí se para: no encadena otra. Un «no» del servidor se dice una vez y deja de pedirse. *Deshacerla:* `CalmRepeatSeconds`.
- **B-D10 · Empezar una ayuda es para terminarla.** Quien empieza a ayudar a la misma persona y lo deja a medias 3 veces en 30 s espera 30 s para volver a ayudarla. Su botón dice cuánto falta (`Help in 28s`), no ve la marca `Help!` sobre ella, y a quien lleva la bestia no le llega nada. No cuenta si se corta porque se movió quien lleva la bestia, ni si quien ayuda da un paso para seguirle (más de 4 studs, `RanStuds`), y a los demás se les puede ayudar igual. *Deshacerla:* `CutsAllowed`, `CutsSeconds` y `PauseSeconds`.
- **B-D11 · Si otro ya la dejó al máximo, la ayuda no gasta nada.** Con dos amigos a la vez, el segundo conserva su `Calm` y su ayuda gratis, y no hay `Thanks!`.
- **B-D12 · Con dos bestias, el segundo de margen no vale si la más baja está en 50 o menos.** El aviso puede pedir otra calma ahí, y tiene que responder.

## Evidencia (2026-12-25)

- **Nube, sobre la unión con `tanda-1`:** 1.767 en verde de 1.770, y 3 que ya se saltaban. Tipos limpios; arquitectura, 0 errores.
- **Studio, un cliente:** la marca a unos 70 studs, por delante de los arcos de `Meadow`, en PC. `Stand still!` y los dos `Thanks!`, en PC o en un iPhone 7
  simulado, con un nombre de 20 letras. La otra persona era un muñeco, y los avisos los mandaba a mano un guion del servidor.
- **Las capturas del MCP de Studio no pintan lo que va con `AlwaysOnTop`:** la marca solo sale en una captura de la ventana.

## Sin comprobar

- **Dos clientes de verdad.** Abren tres procesos más de Studio y quedaban menos de 8 GB. Falta ver la ayuda entera entre dos personas: si con 20 studs da
  tiempo a parar, y si la marca sigue bien a quien corre.
- La marca en teléfono, vista: solo medida (102 × 29 px, como las otras marcas).
- El ritmo con este premio: lo simula X1 con los números de `Config/Help`.

## Límite conocido

- Con carreta, si está abierta la oferta de `Second Chance`, los demás ven `Help!` esos segundos y el servidor les dice que no se puede.
