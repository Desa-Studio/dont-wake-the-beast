# BE · Los carteles del corral callan durante un estreno

Línea de J3, rama `be-carteles`. La vio V1 en dos teléfonos simulados: `Grow BIG beasts here!`, el cartel de la cama, quedaba justo detrás del
`+200/s` de la escena de una entrega con estreno.

## Qué se colaba

Los carteles que dibuja la interfaz (peso, `Your pen`, `Your coins`, la petición de ayuda) ya callaban con la cabecera. Se colaban los cuatro que
dibujan los controladores en el mundo: el de la cama (`BedView`), la cifra del montón de monedas (`PenView`), `New pen at Rebirth 2` (`PlotView`) y
el icono que flota sobre cada puesto (`Stands`).

## Decisiones

- **BE-D01.** Callan mientras haya una película, no solo la de la entrega: preguntan a `Film.isPlaying()`, como ya hacen los avisos. Las otras
  escenas (Legendary, renacer, pijama) también ponen su nombre en grande.
- **BE-D02.** Da igual cuándo se descubre a la bestia: vale con la escena de hoy y con la de `v1-vfx`.
- **BE-D03.** Tardan hasta 0,25 s en irse y en volver, lo que tarda cada controlador en mirar. El nombre no sale hasta los 0,8 s.
- **BE-D04.** Los tableros de los puestos se quedan: son objetos del corral.

## Comprobado

- `tests/client/Controllers/PlotSignsFilm.spec.luau`, en rojo antes del arreglo: callan los cuatro, vuelven al acabar y si la cortan, y siguen en una
  entrega sin escena.
- Galaxy A06 simulado, con la escena alargada a 14 s para poder fotografiarla: ningún cartel a la vista durante la escena; al acabar vuelven todos.
- Lámina: `D:\desa-studio-trabajo\autonomo\galeria\be-carteles.png`.
