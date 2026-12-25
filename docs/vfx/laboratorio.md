# Laboratorio de efectos

Un lugar de Studio aparte, `vfxlab/`, para ver cada efecto en fila, pararlo en cualquier instante y
sacar su hoja de fotogramas. No entra en el juego y no toca nada publicado.

## Abrirlo

Desde la raíz del repositorio, en tu turno de Studio:

```powershell
py vfxlab/open.py D:/desa-studio-trabajo/tanda1/<línea>/lab
```

Construye `vfxlab.rbxl` con tu código, cierra **solo** el Studio que abrió la vez anterior, abre uno
nuevo y dice su número de proceso. Tarda de 15 a 25 segundos. Cada cambio de código pide repetirlo.

Con **Play** apareces ante los ocho efectos, cada uno en su sitio y en bucle: las tres auras, el
anillo pequeño, el nacimiento de una `Crystal`, la estrella, el anillo grande y el rayo.

## Sacar una hoja de fotogramas

Tres pasos, con el lugar en Play.

1. Pon a mirar al fotógrafo, en segundo plano. `16` son las fotos que esperas:

   ```powershell
   py vfxlab/strip.py watch <proceso> D:/desa-studio-trabajo/tanda1/<línea>/lab/prueba 16
   ```

2. Pide las tomas con `execute_luau`, en `Client`:

   ```luau
   local Lab = require(game.ReplicatedStorage.Lab)
   return Lab.strip({
   	{ look = "Birth", times = { -0.12, 0, 0.1, 0.2, 0.4, 0.8, 1.5, 3 }, studs = 40, sky = "Swamp" },
   	{ look = "Birth", times = { 0.1, 2 }, studs = 600, sky = "Night", low = true },
   })
   ```

   Devuelve cuántas fotos hizo y el tamaño de la ventana, por ejemplo `16 photos, 775x682`.

3. Monta la hoja y ábrela con Read:

   ```powershell
   py vfxlab/strip.py sheet D:/…/lab/prueba D:/…/lab/prueba.png 775x682 8 240 grey
   ```

   Los números son columnas y ancho de cada foto; `grey` la pasa a grises y es opcional.

| Campo | Qué es | Si falta |
|---|---|---|
| `look` | Nombre del efecto en `LOOKS`, de `lab/init.luau` | — |
| `times` | Segundos desde el golpe, en orden; antes de él, negativos | — |
| `studs`, `height` | Lejos y alto de la cámara | 40 y 9 |
| `aim` | A qué altura mira | 6 |
| `sky` | Un bioma, o la noche del juego: `"Night"`, `"GoldenNight"` | `"Swamp"` |
| `floor` | `"Dark"`, `"Light"` (nieve) o `"Meadow"` | `"Dark"` |
| `low` | Con `Beast effects` en `Low` | no |

## Añadir tu efecto

Un archivo en `vfxlab/lab/Looks/` que devuelve una función `(folder, options) -> Look`, y su nombre
en `LOOKS` y en `ORDER`. Un `Look` es una función del tiempo: crea sus piezas una vez y `step(t, eye)`
las pone como están en el segundo `t`. Así se puede parar. Lo que sale de golpe va en `cues`; lo que
sale sin parar, en `streams`. `Kit.luau` trae piezas, emisores, curvas y los dos anillos.

## Lo que engaña

- `execute_luau` recibe **otra copia** de cada módulo: lo que guarda una no lo ve la otra. Por eso las
  baldosas se buscan en el mundo y el aviso de «estoy fotografiando» es un atributo.
- El fotógrafo reconoce la foto por la tira de cuadros de la esquina inferior izquierda. Si la ventana
  de Studio está minimizada, no hay foto.
- Un segundo anterior al arranque del efecto sale con lo que haya al arrancar, con el número que pediste.
  Las auras arrancan en 0 y tardan 1 s en llenarse: pídelas desde 1,5.
- La hoja se recorta contando con Windows al 100 % de escala. Con otra, el recorte puede salir mal (sin ver).
- Es un PC con calidad automática. Un teléfono puede no dibujar lo mismo.

## Trampas de las capturas

- **Con la ventana de Studio minimizada, `screen_capture` pinta la interfaz y deja el mundo en negro**, sin
  avisar (lo encontró J1).
- **`Burst…` y `OldBurst…`** (`Golden`, `Crystal`, `Shadow`) son el estallido del juego con y sin las texturas propias; `AuraGame…`
  y `Old…`, el aura.
- **En el juego, `Auto` baja a `Low` si Studio va en calidad 4 (J1) o el PC está cargado (G1)**, y no sale ninguna partícula. Pon `High`
  en Settings antes de juzgar un efecto. El laboratorio no lo necesita: `low` se le dice en cada toma.
