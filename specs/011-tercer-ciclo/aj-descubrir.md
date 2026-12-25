# AJ · Que la cama se descubra pronto

Sale del problema 3 de `af-una-hora.md`: J4 jugó una hora desde cero y tardó 49 minutos en saber qué era la cama, que es la mejor razón para volver
mañana. También arregla sus «tres `Claim 546!` seguidos».

## Qué ve ahora el jugador

1. **Una meta que lleva a la cama.** Cobrada `Bring home 4 beasts`, si alguna bestia puede crecer, la línea dice `Tuck a beast in bed!`. Un toque abre
   `My Pen` desde cualquier sitio, ya en la primera bestia que puede crecer y con `Grow!` latiendo. Otro toque y duerme.
2. **Un cartel que dice qué se gana.** La cama vacía dice `Grow BIG beasts here!`, con el mismo verbo que el botón.
3. **Cada premio dice de qué es.** Una meta cumplida conserva su nombre y su icono, en verde; debajo, en dorado, `Claim 546!`.

## Decisiones

- **AJ-D01 · La meta va en `Goals.Big`, con `From = 1`, y no en la lista.** De la lista se guarda cuántas van hechas: una en medio descolocaría a todos
  los que ya jugaron. Las de `Big` se guardan por su `Id`. `From` dice cuántas de la lista van delante. El perfil no cambia de versión.
- **AJ-D02 · Cuenta al acostar, no al despertar.** La marca `tucked` la escribe el servidor, también si se la despierta antes. Paga una vez.
- **AJ-D03 · A quien ya usó la cama no se le pide: se le paga.** Al entrar tiene la marca y ve un premio más. Es un toque y no tapa nada.
- **AJ-D04 · No se pide si nadie puede crecer, ni con la cama cerrada** (el interruptor de AD).
- **AJ-D05 · Mientras se pide, ocupa el sitio de la siguiente meta, y a los 3 minutos a la vista lo cede.** Lo que se cumpla entretanto se cobra igual.
  Solo cuenta mientras la línea la enseña entera: ni plegada en el teléfono, ni con una bestia en brazos, una ventana u otro aviso encima. Lo recuerda la visita, no el perfil: en la siguiente vuelve a salir otros
  3 minutos. Acostar a una más tarde se paga igual. *Deshacerla:* `NapSeconds` en `Config/Goals`.
- **AJ-D06 · `Grow BIG beasts here!` y no `Sleep here, wake up BIGGER!`.** Con 27 letras el cartel las encoge de 21 a 12 puntos; con 21, quedan en 17, y
  la cuenta atrás ya va a 15. Además, «sleep here» parece hablar del jugador.
- **AJ-D07 · El premio, en dorado.** En azul parecía una barra a medias. Es el tono de `Ready!` en la barra de renacer.
- **AJ-D08 · `Find 16 kinds` y `Find 20 kinds` se cobran al cumplirse, sin pedirse.** Con el reparto nuevo de `Frost` y `Volcano` (AE) estarían 101 y 156
  minutos en pantalla, tapando los encargos. *Deshacerla:* `ALMOST` en vez de `NEVER` en `Config/Goals`.
- **AJ-D09 · En la caminadora no se pide.** Allí habla `TrainingGoal` y nada más (AA-D05). Tampoco gasta su tiempo; al bajar, sale.

## Evidencia

- **Jugado en Studio el 2026-12-25,** en PC y en un Galaxy A06 simulado, con seis bestias (cuatro ya grandes) y dos metas cumplidas: dos premios con su
  nombre, la meta, la ventana ya en la quinta bestia, `Grow!`, 45 s de siesta de prueba, su premio y `Buy 3 upgrades`.
- **Y otra vez sobre `tanda-1`,** con el objetivo que se pliega en el teléfono (AA): en el prado la meta es una ficha con la luna; tocarla dice
  `Tuck a beast in bed!` y abre `My Pen` allí mismo, y el premio vuelve a salir entero.
- **Revisión con contexto limpio,** sin nada bloqueante. Arreglado: quien despertó a su primera bestia estando fuera no tenía la marca hasta volver a
  entrar; la ventana no volvía atrás si el estante estaba al final; y el foco del mando podía quedarse en un `Sell` que no se veía.
- Lámina: `D:\desa-studio-trabajo\autonomo\galeria\aj-descubrir.png`.

## Qué falta

- Ver a un niño nuevo llegar a la cama: la meta sale hacia el minuto 12, pero nadie lo ha medido jugando desde cero.
- Con mando de verdad, y las traducciones en pantalla.
