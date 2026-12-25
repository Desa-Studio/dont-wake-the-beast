# 011 · Evidencia

Del 2026-12-25. El detalle, en cada nota. Las láminas y capturas están fuera del repositorio.

## Puertas y subida

| Commit | Qué | Resultado |
|---|---|---|
| `20f6db8d` | Puerta temprana y revisores de la quinta | 1 roja (`CleanScreen`, al entrenar) y dos hallazgos importantes, corregidos después |
| `d3b3523a` | Puerta en la nube | 5.607 en verde y 4 rojas de una lámina vieja, corregidas; pantallas 150 de 150; ayuda y seguridad 678 de 678 |
| `f018c8ab` | **Quinta definitiva** | Tienda en el Studio local, 226 de 226. Revisores: nada frena. Q1: «la quinta sube» |

**Subida:** la primera vez se paró en su segundo grupo de ocho por un reinicio del PC; no llegó nada a GitHub. Se relanzó a las 13:01 y está subiendo. `origin/main` sigue en `5b8cdbe7`.

## Lo medido por Q1 sobre la quinta

- Galaxy A06 simulado y PC; la ayuda corriendo empieza 10 de 10.
- Rendimiento igual que `main` `5b8cdbe7`, salvo un tirón suelto de 148 ms en `Meadow`.
- La memoria de Luau del cliente pasa de 6,7 a 9,9 MB; no se buscó la causa (línea AQ del [ciclo 4](../012-cuarto-ciclo/spec.md)).
- Leves que quedan: avisos del Gigante sobre la orden del tutorial, `Stop! Press Calm!` a un segundo de la entrega y `Capture` al llegar corriendo (línea AO del ciclo 4).

## Criterios

| Criterio | Estado | Con qué | Qué falta |
|---|---|---|---|
| C01 | Cumplido en simulador | Once momentos medidos; bioma 18,0 → 3,8 % de pantalla | Un teléfono de verdad; comparar con teléfonos de otros juegos |
| C02 | Cumplido en pruebas | 60 pruebas contra un Roblox en memoria; tres vueltas de revisión | **Ninguna llamada real a Roblox**; ensayo de guardado pendiente |
| C03 | Vídeo montado | 30 s, fotogramas mirados | Verlo en marcha y oírlo; la revisión de Roblox; el sí del usuario; unir la rama |
| C04 | Cumplido en Studio con fuente de mentira | Pruebas y PC y teléfono | El `ConfigService` de verdad y los eventos en el panel |
| C05 | Cumplido en simulación | Peor hueco de las horas 3 a 6: de 69 a 40 min; después, de 90 a 59 | Nadie lo ha jugado. El 10.º renacimiento se mueve un 5,3 % |
| C06 | Cumplido | Una hora, 9 bestias en casa y 4 perdidas | Es un agente, no un niño. No se repitió la hora tras los arreglos |
| C07 | Cumplido | Fichas H32 a H36 | Las fichas son propuestas; algunas van en la línea AP del ciclo 4 |
| C08 | Cumplido en Studio | iPhone 7 simulado; simulación de la vuelta por los hoyos | Si un niño los reconoce; `Sprint` sigue perdiendo del 72 al 94 % de las que se perdían |
| C09 | Cumplido en Studio | PC y teléfono; 19 minutos desde cero | Calmar a un Gigante llegando a tiempo jugando desde cero (Q1 lo hizo desde una parcela) y `Somebody else got it!` |

## Sin comprobar por nadie

- Un teléfono de verdad, un mando, el guardado real y una red con retardo.
- Un niño jugando.
- La herramienta de lanzar contra Roblox y la clave de lanzamiento, que no existe todavía.
- El español y el portugués en pantalla de los textos de AH, AD y AJ (Q1 miró que todo cabe, no cada aviso).
