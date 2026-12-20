# Ensayo P6 · Respirar por tamaño y despertar con cambio de malla

Prueba P6 de la [spec 002](../../spec.md), versión 4: tarea R002-T047 del
[plan](../../plan-dormir.md), pedida por la decisión D125 de [decisions.md](../../decisions.md).
Es una prueba de usar y tirar: contesta en el motor a las tres dudas que pueden tumbar D121 a
D123, antes de reconstruir el generador y el juego.

## Estado

**Hecha el 2026-12-19, en Roblox Studio, con la Snorehorn de la prueba [P5](../P5-dormir/P5-dormir.md)
en la postura 1, «sobre el vientre».**

| Pregunta | Respuesta |
|---|---|
| 1. ¿Cómo se ve la respiración por tamaño? | **Pasa.** A 12 studs no se nota que crezcan la cabeza ni el cuerno, y nada resbala por el suelo |
| 2. ¿Cuánto cuesta con 40 bestias? | **Pasa por la medida del plan, por poco, y no pasa si se cuenta el fotograma entero.** El bucle, con `os.clock()`: 0,39 a 0,43 ms por fotograma, bajo el listón de 0,5. El fotograma entero se alarga de 0,58 a 0,77 ms. Mover las piezas como hoy cuesta más del doble |
| 3. ¿Cómo se ve el cambio al despertar? | **Se nota con los tres gestos.** En un fotograma la cabeza avanza 0,4 studs y sube 0,25, el cuerno se ve más grande y se encienden los ojos. El gesto que mejor lo arropa es el **B**, el empujón |

El cuerpo partido, que es la salida que D125 prevé, se midió también: baja el coste por debajo del
listón con las dos medidas, pero al inspirar abre grietas por las que se ve el suelo. Está en
[El cuerpo partido](#el-cuerpo-partido).

Los juicios de las preguntas 1 y 3 son del constructor, sobre capturas y sobre los fotogramas de
los vídeos. Los GIF de esta carpeta son para que los juzgue el usuario.

## Lo que se construyó

Tres guiones en esta carpeta. No tocan `creatures/gen/`, la ficha ni `src/`.

```
cd creatures
py ../specs/002-generador-de-criaturas/trials/P6-respirar-y-despertar/export.py look   # afinar la postura de levantarse
py ../specs/002-generador-de-criaturas/trials/P6-respirar-y-despertar/export.py glb    # el .glb y los datos del guion de Studio
py ../specs/002-generador-de-criaturas/trials/P6-respirar-y-despertar/export.py read out/upload/p6_snorehorn.glb
py ../specs/002-generador-de-criaturas/trials/P6-respirar-y-despertar/frames.py        # tiras, capturas y GIF
```

Se corrió con `py` (Python 3.14.6) y Blender 5.2.

1. **[export.py](export.py).** Con `rig.py` y `postures.py` de P5, esculpe la postura `vientre`,
   la baja a 3.000 triángulos con `gen/bpy_reduce.py` como hace `reduced()` de P5 y la deja con su
   punto más bajo en y = 0 (la movió 0,0009 studs). La parte en `SleepBody` y `SleepGlow` por el
   color que brilla. Junto a ella pone las nueve piezas de pie de
   `out/meadow_rare/v08/reduced.npz`, cada una en su pivote, y lo escribe todo con
   `gen/bpy_export.py`. Imprime, y guarda en `out/p6/data.luau`, la caja de cada malla, los
   pivotes, la postura de levantarse y las 16 claves de `Awake` con cada gesto.
2. **[harness.luau](harness.luau).** El guion de Studio. Hace sus piezas como el juego
   (`AssetService:CreateMeshPartAsync` con `CollisionFidelity = Box`; ancladas, sin colisión,
   `SmoothPlastic`, `Color` blanco, lo que brilla en `Neon`), y las mueve como
   `CreatureDrawings`: un bucle en `RunService.PreRender`, tablas reutilizadas y un
   `Workspace:BulkMoveTo` por fotograma. La pose de las piezas sale de las claves con la misma
   cuenta que `CreaturePose.sample`.
3. **[frames.py](frames.py).** Saca los fotogramas de los vídeos grabados en Studio (los lee
   Blender, que es lo único de este PC que abre un `.mp4`) y arma las tiras, las imágenes y los
   GIF. Nada está pintado ni mezclado: cada imagen es un recorte de un fotograma del motor.

El mismo `.glb` lleva además el cuerpo dormido partido en dos mallas, `SleepTrunk` y `SleepStill`:
una subida es para siempre, y así la salida de D125 no pedía otra.

### El `.glb`, leído de vuelta antes de subirlo

908.208 bytes. Trece mallas, una primitiva cada una, atributos `POSITION`, `NORMAL` y `COLOR_0`;
ninguna imagen ni textura; un material. En las trece, tres vértices por triángulo, ninguno
compartido, la normal de cada vértice igual a la de su cara y un solo color por triángulo, con los
bytes de la paleta.

| Malla | Triángulos | Qué es |
|---|---|---|
| `SleepBody` | 2.837 | El cuerpo dormido entero, sin lo que brilla |
| `SleepGlow` | 163 | El cuerno del cuerpo dormido. Con `SleepBody`, 3.000 |
| `SleepTrunk` | 1.755 | Del cuerpo partido, el tronco: la piel más cercana a un volumen de `Chest`, `Belly`, `Paunch`, `Hips` o `Haunch` |
| `SleepStill` | 1.082 | Del cuerpo partido, el resto. Con `SleepTrunk`, los 2.837 de `SleepBody` |
| `Body`, `Head` | 1.866, 366 | Piezas de pie de la ficha v08 |
| `LegFL`, `LegFR`, `LegBL`, `LegBR` | 136, 136, 140, 140 | |
| `Tail`, `Horn`, `Eyes` | 28, 142, 24 | Las nueve piezas suman 2.978 |

## La subida y la llegada a Studio

Con la skill `rbx-import-asset` del MCP de Studio, en «DWTB Creature Lab» (universo
`10787202801`, lugar `78915383306116`).

| Paso | Qué pasó |
|---|---|
| Permisos | `asset:read` y `asset:write` concedidos; carpeta de subida aprobada |
| Subida | **Una sola**, con `creator.groupId = 592844336`. Aceptada (200), operación `53c7e31c-5a78-4f2b-8dfe-f2cbb0b5ac2f` |
| Moderación | `Approved` |
| Modelo | recurso **`71573454467589`** («P6 snorehorn asleep and pieces») |

Mallas que creó la importación, todas de la cuenta del grupo y permanentes:

| Malla | `MeshId` | Malla | `MeshId` |
|---|---|---|---|
| `SleepBody` | `rbxassetid://79222179089194` | `LegFL` | `rbxassetid://91256180419302` |
| `SleepGlow` | `rbxassetid://75544179892748` | `LegFR` | `rbxassetid://111959213765596` |
| `SleepTrunk` | `rbxassetid://121846494023756` | `LegBL` | `rbxassetid://106985049683275` |
| `SleepStill` | `rbxassetid://104490841315800` | `LegBR` | `rbxassetid://99899880014822` |
| `Body` | `rbxassetid://124296145164270` | `Tail` | `rbxassetid://115510145079804` |
| `Head` | `rbxassetid://93474906908151` | `Horn` | `rbxassetid://128751471670534` |
| | | `Eyes` | `rbxassetid://83319722341731` |

Lo comprobado al insertarlo, con el lugar en modo edición:

- Llegan las trece mallas, cada una en su `<Nombre>_Node`, como paquete. `TextureID` vacío y sin
  `SurfaceAppearance`: no se creó ninguna imagen.
- El tamaño de cada `MeshPart` es el de su malla en el `.glb` (a menos de 0,0001 studs) y cada una
  queda donde la pone el archivo respecto a las demás (a menos de 0,0002 studs), con la cabeza en
  −z y `LegFL` en −x.
- Llegan sin anclar, en `Plastic`, con `Color` gris y `CollisionFidelity` `Default`.

El modelo insertado se borró enseguida: el guion hace sus propias piezas con los `MeshId`, como el
juego.

## La postura de levantarse

Las piezas rígidas no llegan a la postura 1. `export.py` sustituye la de la ficha, que sigue de
bruces (D107), por la más parecida que dan nueve piezas, afinada a ojo contra el cuerpo dormido
con `export.py look` y medida contra él.

![la postura de levantarse contra el cuerpo dormido](p6-postura.png)

En el formato de la ficha, `sleep = "head_on_paws"` y estos giros de `sleep_pose`, en grados:

| Hueso | rx | ry | rz |
|---|---|---|---|
| `Body` | −6 | 0 | 4 |
| `Head` | 21 | −8 | 0 |
| `LegFL`, `LegFR` | 75 | 0 | 0 |
| `LegBL` | 70 | 0 | 40 |
| `LegBR` | 65 | 0 | −12 |
| `Tail` | 0 | 0 | 0 |

**El cuerpo baja 1,03 studs.** Eso no lo da hoy el generador: con estos giros, `clips.posture`
deja el cuerpo 0,70 studs abajo, porque lo sube hasta que el punto más bajo de las piezas toca el
suelo. A 1,03, las patas y el vientre quedan hasta 0,33 studs bajo el suelo, que los tapa, igual
que el cuerpo dormido está cortado por él.

Cómo queda contra el cuerpo dormido, en studs:

| Qué | Cuerpo dormido | Piezas, bajando 1,03 | Piezas, bajando 0,70 (`clips.posture`) |
|---|---|---|---|
| Lo alto de la joroba | 3,34 | 3,27 | 3,60 |
| La punta del cuerno (alto, hacia delante) | 2,73 · 3,09 | 3,07 · 3,45 | 3,40 · 3,45 |
| Los colmillos (alto, hacia delante) | 0,76 · 2,53 | 1,01 · 2,94 | 1,33 · 2,94 |
| El hocico, hacia delante | 3,14 | 3,53 | 3,53 |
| El ancho, de izquierda a derecha | −1,28 a 1,81 | −1,29 a 1,34 | igual |

Lo que las piezas no pueden hacer, y es lo que salta al cambiar de malla:

- **La cabeza queda 0,4 studs por delante y 0,25 por encima.** El cuerpo dormido dobla el cuello y
  apoya la mandíbula; la cabeza rígida gira sobre un pivote que va con el cuerpo.
- **El cuerpo es recto.** El dormido curva el lomo y rueda la cadera 36° sobre el anca; el de
  piezas rueda entero 4°.
- **Las patas son de una pieza.** Las delanteras salen estiradas por delante del pecho, donde el
  cuerpo dormido enseña las rodillas; las traseras no llegan al lado derecho, donde el dormido las
  recoge.

## 1 · ¿Cómo se ve la respiración por tamaño? Pasa

El guion cambia cada fotograma el `Size` de `SleepBody` y de `SleepGlow` y los recoloca alrededor
del centro de la caja del cuerpo entero, en el suelo, con los números de D122: ciclo de 4 s, 1,6 s
inspirando y 2,4 s espirando, 2,5 % más alta y 1,5 % más ancha, con la curva de coseno de P5.

| Distancia | En reposo, en lo alto y lo que cambia | Un ciclo, grabado en Play |
|---|---|---|
| 12 studs | ![a 12 studs](p6-respira-12.png) | `p6-respira-12.gif` |
| 40 studs | ![a 40 studs](p6-respira-40.png) | `p6-respira-40.gif` |

La cámara está a 12 y a 40 studs exactos del centro de la criatura, 4,9 y 13,1 studs sobre el
suelo, mirándola de frente en tres cuartos. El suelo es de `Grass`, que tiene grano, para que un
resbalón se vea.

Lo que se ve:

- **A 12 studs no se nota que crezcan la cabeza ni el cuerno.** Entre el reposo y lo alto de la
  respiración cambia el 1,53 % de la imagen, todo en el contorno: el borde de las púas, el del
  cuerno y el de la cabeza se corren de 2 a 3 píxeles. Lo que se lee es el lomo que sube.
- **Nada resbala por el suelo.** Lo que toca el suelo se mueve como mucho 0,034 studs en los 1,6 s
  de inspirar: 1,7 píxeles a 12 studs.
- **A 40 studs** cambia el 0,45 % de un recorte cuatro veces menor: el cuerno sube un píxel.

Cuánto se desplaza cada punto entre el reposo y lo alto de la respiración. Sale de la malla y del
punto alrededor del que crece, (0,26, 0, −0,39), y las capturas lo confirman:

| Punto | Desplazamiento | A 12 studs | En la captura |
|---|---|---|---|
| La punta del cuerno | 0,079 studs: 0,068 arriba y 0,040 adelante | 3,9 px | 3 px arriba y 3 px a la derecha |
| El hocico | 0,044 studs: 0,041 adelante | 2,2 px | |
| Lo alto de la joroba | 0,084 studs, arriba | 4,1 px | |
| El punto apoyado más lejano | 0,034 studs, por el suelo | 1,7 px | |

A 40 studs, la punta del cuerno se mueve 1,2 px. El visor medía 1.438 × 823 y un stud son 49 px a
12 studs y 14,7 a 40.

## 2 · ¿Cuánto cuesta con 40 bestias?

40 copias en Play, en cinco filas de ocho, todas a la vista, 30 s por variante:

![las 40 de las tandas de coste](p6-coste.png)

- `still`: las 40 dormidas y nada se mueve.
- `breathe`: las 40 cambian cada fotograma el tamaño de su cuerpo y de su cuerno, cada una en otro
  punto de su respiración: 80 cambios de `Size` y un `BulkMoveTo` de 80 piezas.
- `pieces`: las 40 mueven sus nueve piezas con un clip, lo de hoy: 40 poses y un `BulkMoveTo` de
  360 piezas. La ficha tiene nueve piezas, no once; la burbuja del ronquido no entra en ninguna
  variante.

Dos medidas por fotograma, las dos en milisegundos:

- **El bucle**, con `os.clock()` alrededor, como midió [P2](../P2-camino-a-roblox.md). No cuenta
  lo que el motor gasta después con los tamaños que cambiaron.
- **El fotograma entero**: el tiempo entre dos `PreRender`. Studio no tenía el ritmo limitado
  (de 105 a 140 fotogramas por segundo), así que lo que se añade se ve.

| Tanda | `still`, fotograma | `breathe`, bucle | `breathe`, fotograma | `breathe` − `still` | `pieces`, bucle | `pieces` − `still` |
|---|---|---|---|---|---|---|
| 1 | 8,48 | 0,404 | 8,81 | +0,33 | 0,909 | +0,50 |
| 2 | 7,82 | 0,389 | 8,97 | +1,15 | 0,849 | +1,72 |
| 3 | 7,46 | 0,424 | 8,04 | +0,58 | 1,129 | +2,68 |
| 5 | 7,38 | 0,431 | 8,14 | +0,76 | 1,062 | +1,94 |
| 6 | 7,16 | 0,431 | 7,81 | +0,65 | 1,032 | +2,34 |

Medias de 30 s. El bucle de `still` dura 0,0003 ms. En las tandas 3, 5 y 6 se guardó además la
mediana: el bucle de `breathe`, 0,40, 0,41 y 0,41; `breathe` − `still`, +0,59, +0,77 y +0,68.

Lo que dicen:

- **El bucle de respirar cuesta de 0,39 a 0,43 ms por fotograma.** Está bajo el listón de 0,5 ms,
  por poco.
- **El fotograma entero se alarga más: de 0,58 a 0,77 ms** en las tres tandas con mediana, que son
  las fiables. El motor añade entre 0,15 y 0,35 ms a lo que mide el bucle. Con esta medida no pasa.
- **Respirar cuesta menos de la mitad que lo de hoy.** Mover las piezas de 40 bestias son 0,85 a
  1,13 ms de bucle y, en cuatro de las cinco tandas, de 1,7 a 2,7 ms de fotograma.
- La escena: 120.050 triángulos y 8 llamadas de dibujo con el cuerpo dormido; 119.170 y 15 con las
  piezas.

Cuál de las dos medidas manda es una decisión que esta prueba no toma. El plan fija la del bucle
(«con `os.clock()` alrededor del bucle como en P2») y manda anotar la otra; D125 dice «añaden como
mucho 0,5 ms por fotograma». Con la primera pasa; con la segunda se queda entre 0,1 y 0,3 ms por
encima.

Cómo se midió y qué lo ensucia:

- En este PC (Core i5-12500H, GeForce RTX 3050 Laptop, enchufado), con Studio 0.751, el visor a
  1.438 × 823 y la ventana de Studio detrás de otras.
- **El PC estaba en uso.** La tanda 4 se tiró: otros procesos tenían el procesador al 100 % y
  todo, también `still`, tardó el doble (15 ms el fotograma, 1,0 ms el bucle de `breathe`). Las
  tandas 1 y 2 son de antes de guardar medianas y entre ellas `still` cambia 0,66 ms: sus
  diferencias de fotograma valen poco. Las tandas 5 y 6 se corrieron con el procesador libre.
- Además, entre las tandas 2 y 3, bloques alternos de 4 s (cuatro por variante): `breathe` −
  `still`, +0,57 ms; `pieces` − `still`, +1,44 ms. Una serie más, de doce pares `still` y
  `breathe`, cayó con el PC cargado y se tiró: de −0,36 a +4,23 ms según el par.
- El lugar de laboratorio lleva la interfaz del juego (los botones de la captura) y su código de
  cliente: está en las tres variantes por igual.

### El cuerpo partido

Como con el fotograma entero no pasa, se midió también la salida de D125: el cuerpo en dos mallas,
`SleepTrunk` y `SleepStill`, y solo el tronco cambia de tamaño, alrededor del centro de su propia
caja en el suelo. Un cambio de `Size` por bestia en vez de dos.

| Tanda | `still`, fotograma | `breathe`, bucle | `breathe`, fotograma | `breathe` − `still` |
|---|---|---|---|---|
| Partido 1 | 7,39 | 0,261 | 7,76 | +0,37 |
| Partido 2 | 7,33 | 0,269 | 7,77 | +0,44 |

Por mediana, +0,37 y +0,42. **Pasa con las dos medidas**, con 9 llamadas de dibujo en vez de 8.

**Pero se abre.** En reposo las dos mallas casan. Al inspirar, el tronco crece y se separa del
resto por el borde del corte, y por la rendija se ve el suelo de detrás:

![el cuerpo partido](p6-partido.png)

Las grietas salen en el hombro, junto al cuerno, y en el costado. A 12 studs son líneas de un
píxel, claras sobre la piel oscura. Las dos mallas son superficies abiertas: partir por triángulos
no deja nada debajo que tape el hueco. Para usar el cuerpo partido haría falta que el tronco
llevara un faldón por dentro del borde, o que el resto se metiera bajo él; eso no se probó.

Del cuerpo partido no se grabó vídeo ni se miró a 40 studs.

## 3 · ¿Cómo se ve el cambio al despertar?

A 12 studs del centro de la criatura, con la cámara 4,9 studs sobre el suelo. La bestia respira 3 s y, en un fotograma, el
cuerpo dormido pasa a transparencia 1 y las piezas a 0 en la postura de levantarse, ya en la
primera clave de `Awake`. No hay fundido ni mezcla. `Awake` dura 1,0 s y la bestia se queda de pie
1,2 s más. El cambio cae a 0,37 de una respiración, espirando, igual en los tres gestos.

Se grabó en Play con la herramienta de vídeo del MCP, a 30 fotogramas por segundo, desde dos
sitios: de frente en tres cuartos, que es donde más se ve la cabeza, y de atrás en tres cuartos.
Las tiras son fotogramas seguidos de esos vídeos; el primero de cada fila es el último con el
cuerpo dormido.

| Gesto | Tira | GIF, de frente y de atrás |
|---|---|---|
| **A**, el de hoy: se levanta en 1,0 s sacudiendo la cabeza 14° | [p6-despertar-A.png](p6-despertar-A.png) | `p6-despertar-A.gif`, `p6-despertar-A-atras.gif` |
| **B**, un empujón: en los primeros 0,2 s el cuerpo sube 0,27 studs y levanta el hocico 6° | [p6-despertar-B.png](p6-despertar-B.png) | `p6-despertar-B.gif`, `p6-despertar-B-atras.gif` |
| **C**, un respingo: las dos primeras claves sostienen la postura con la cabeza 20° arriba | [p6-despertar-C.png](p6-despertar-C.png) | `p6-despertar-C.gif`, `p6-despertar-C-atras.gif` |

`p6-despertar-ABC.gif` pone los tres de frente, uno al lado del otro y acompasados.

![gesto A](p6-despertar-A.png)

![gesto B](p6-despertar-B.png)

![gesto C](p6-despertar-C.png)

**El cambio se nota con los tres.** Lo que salta en ese fotograma, de frente:

- La cabeza avanza unos 0,4 studs y sube 0,25, con los colmillos.
- El cuerno sube 0,29 studs y se corre 0,39 de lado en la imagen (con C, sube 0,74), y se ve un
  12 % más grande.
- Se encienden los ojos, que dormida no tiene.
- Las patas delanteras aparecen estiradas bajo el hocico y las pezuñas traseras desaparecen del
  costado.

De atrás salta menos el cuerpo y más el cuerno: dormida asoma 60 píxeles de amarillo tras la
joroba y al cambiar, 470.

La joroba, las púas y el volumen del cuerpo casi no se mueven, así que no se lee como una bestia
que sustituye a otra: se lee como un tirón brusco de la cabeza y las patas. Si eso vale lo decide
el usuario con los GIF.

Cuánto de la imagen cambia de un fotograma al siguiente, en tanto por ciento del recorte de las
tiras:

| Gesto y vista | En el cambio | En los seis fotogramas siguientes | De pie a dormida, al volver |
|---|---|---|---|
| A, de frente | 6,6 | 1,09 · 0,72 · 0,61 · 0,40 · 0,81 · 1,16 | 14,8 |
| B, de frente | 6,6 | 3,04 · 2,33 · 2,16 · 1,75 · 1,47 · 1,14 | 14,8 |
| C, de frente | 6,9 | 0,00 · 1,01 · 1,26 · 0,52 · 0,59 · 0,82 | 14,8 |
| A, de atrás | 3,2 | 0,25 · 0,29 · 0,14 · 0,19 · 0,50 · 0,39 | 10,9 |
| B, de atrás | 3,2 | 1,16 · 1,57 · 0,82 · 0,82 · 0,90 · 0,62 | 10,9 |
| C, de atrás | 3,1 | 0,00 · 0,25 · 0,28 · 0,26 · 0,18 · 0,45 | 10,9 |

Dormida, respirando, cambia 0,00. El fotograma del cambio es el mayor salto de toda la secuencia
con los tres gestos: ninguno lo esconde.

Cómo se lee cada uno:

- **A.** Tras el cambio el cuerpo arranca despacio y solo la cabeza se sacude de lado. El salto
  queda solo, seis veces mayor que lo que le sigue. De atrás, tras el salto del cuerno casi no
  pasa nada durante 0,2 s.
- **B.** El cuerpo entero sube enseguida, en el mismo sentido en que saltaron la cabeza y el
  cuerno: el salto es el doble o el triple de lo que le sigue, no seis veces, y se lee como el
  arranque del empujón. Es el que mejor lo arropa, de frente y de atrás.
- **C.** Es el peor. Levantar la cabeza 20° en el mismo fotograma agranda el salto del cuerno, que
  queda casi vertical, y el fotograma siguiente está quieto: el corte queda a la vista.

**El de despierta a dormida es mucho mayor** (14,8 % de frente): de pie a echada en un fotograma.
D123 lo quiere seco; aquí queda medido.

### El gesto elegido: B, con sus números

`Awake` dura 1,0 s, 16 claves a 15 por segundo. Con t el tiempo de la clave en segundos,
u = t / 1,0 y suave(x) = x² (3 − 2x), con x entre 0 y 1:

1. Como hoy: cada pista es la postura de levantarse por (1 − suave(u)), y la cabeza suma en `ry`
   14 · sen(4π u) · (1 − u).
2. El empujón: con s = mín(t / 0,2, 1),
   empuje(t) = (1 − (1 − s)²) · (1 − suave((t − 0,2) / 0,8)).
   `Body` suma en `ty` 0,06 · alto de la ficha · empuje(t), y `Head` suma en `rx` 6 · empuje(t).
   `rx` positivo levanta el hocico.
3. La última clave es cero, como hoy.

Para la Snorehorn, de 4,5 de alto, el empuje vale 0, 0,556, 0,889 y 1 en las cuatro primeras
claves: el cuerpo lleva subidos 0,15, 0,24 y 0,27 studs de más, y el hocico 3,3°, 5,3° y 6°. Se
va deshaciendo hasta la última clave.

Los gestos A y C están en `awake` de [export.py](export.py). A es, clave por clave, el `Awake` que
`clips.make` escribe hoy.

## Hallazgos para las tareas siguientes

- **`clips.posture` no deja bajar el cuerpo lo que hace falta** (R002-T024, R002-T053). Sube el
  cuerpo hasta que el punto más bajo de las piezas toca el suelo: 0,70 studs para estos giros. La
  postura que casa con el cuerpo dormido baja 1,03 y deja patas y vientre bajo el suelo. Con 0,70
  la joroba saltaría 0,26 studs hacia arriba al cambiar de malla y el cuerno 0,67, en vez de −0,07
  y 0,34. Esa postura no se probó en el motor.
- **Lo que más salta es la cabeza**, y con solo giros no se arregla: el pivote de la cabeza va con
  el cuerpo. Un desplazamiento de `Head` de unos 0,4 studs atrás y 0,25 abajo en la primera clave
  lo cerraría; las claves lo admiten (`tx`, `ty`, `tz`), `sleep_pose` no. No se probó.
- **El lugar de laboratorio es de Team Create.** Lo que se cambia en modo edición queda guardado
  sin pedirlo: «cerrar sin guardar» no deshace nada. Hay que borrar a mano lo que se puso.
- **Las herramientas de captura del MCP mueven la cámara en Play.** `video_capture` y
  `screen_capture` sin posición la dejaron a 0,375 de la distancia pedida. El guion la recoloca
  cada fotograma, y a `screen_capture` se le da siempre la posición.
- **Studio minimizado no pinta.** Las capturas salen negras, con el cubo de orientación encima.
  Basta con que la ventana esté restaurada, aunque quede detrás de otras.

## Cómo se trabajó en Studio

- Studio no estaba abierto: se arrancó, se abrió el laboratorio con `open_place` y al acabar se
  cerraron el lugar y Studio.
- Del lugar se borró todo lo puesto: el modelo insertado, los dos módulos de
  `ReplicatedStorage` y el escenario. `Players.CharacterAutoLoads`, que se apagó para medir sin
  personaje, volvió a `true`, y la cámara a donde estaba. La iluminación no se tocó. Se comprobó
  que no queda ninguna instancia `P6…` y que `Workspace` tiene lo mismo que al abrir.
- Play se usó solo en el laboratorio. No se publicó nada.
- El lugar se cerró solo dos veces, por un corte de la conexión de Team Create, y se reabrió solo.
  La segunda vez cortó una tanda de medidas, que se repitió.
- La primera grabación de los vídeos salió con la cámara a 4,5 studs en vez de 12, por lo de las
  herramientas de captura. Se tiró y se grabó de nuevo; los vídeos de esta carpeta son los
  segundos, con la distancia comprobada durante la grabación.

## Lo que no se probó

- **En un teléfono.** Todo es del PC de desarrollo. El coste en un Galaxy A06 no se sabe, ni si a
  30 fotogramas por segundo el salto del despertar se nota más o menos.
- **Cambiar el tamaño menos veces.** El bucle cambia las 40 cada fotograma, a más de 100 por
  segundo. Hacerlo 30 veces por segundo, o solo cuando el tamaño cambie más de un umbral, bajaría
  el coste; no se midió.
- **La luz y el suelo del juego.** La del laboratorio, con su `Bloom`, y un suelo plano de
  `Grass`. Sobre terreno, lo que queda bajo el suelo en la postura de levantarse puede asomar.
- **Otras criaturas y otras posturas.** Solo la Snorehorn sobre el vientre.
- **Mirado en movimiento por una persona.** Los juicios salen de capturas, de tiras y de cuánto
  cambia la imagen. Nadie ha visto todavía los GIF.
- **La burbuja del ronquido**, `Stir` y la malla lejana dormida.
- **El despertar a 40 studs** y el cambio visto de lado.
