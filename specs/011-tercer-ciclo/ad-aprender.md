# 011 · AD Aprender de los primeros jugadores

## Qué se quería

Saber el primer día qué pasa con lo nuevo, y poder apagarlo o suavizarlo sin publicar. Las diez preguntas están en [primer-dia.md](../../docs/primer-dia.md);
los interruptores, en [interruptores.md](../../docs/interruptores.md).

## Qué se medía y qué faltaba

| Pregunta | Antes | Ahora |
|---|---|---|
| 1 Paso en que se van | Sí, embudo de siete marcas | Igual |
| 2 Cuánto tardan | No | `StepSeconds` |
| 3 Qué hacían al irse | No | `Left` |
| 4 La mamá | No. Ni siquiera las monedas que paga: `mother` no estaba en la tabla | `Mother`, y sus monedas en la economía |
| 5 Bestias perdidas | Sí, `TripEnd` y `Breakout` | Igual |
| 6 La cama | No | `Bed` |
| 7 Sam | Solo las monedas | `Sam`, quién se acerca y qué compra |
| 8 Metas y encargos | Solo las monedas, sin decir cuál | Embudo `Goals` y evento `Goal` |
| 9 Ayuda | Sí, en la economía | Igual |
| 10 Burbujas y caminadora | No | `Training` |

## Criterios

| Id | Criterio |
|---|---|
| AD-C01 | Cada pregunta tiene su dato, y ningún evento lleva nada del jugador |
| AD-C02 | Nadie puede llenar el límite de Roblox él solo |
| AD-C03 | Sin claves, o si Roblox no contesta, el juego va como de fábrica |
| AD-C04 | Un valor mal escrito no se aplica: se queda el que había |
| AD-C05 | Apagar a la mamá la duerme en plena carrera, sin mordisco ni pago |
| AD-C06 | Apagar a Sam se lo lleva con su poste, su círculo, su ventana y su aviso, y no cobra |
| AD-C07 | Cerrar la cama con una bestia dentro no la pierde: acaba su sueño, o se la puede despertar |
| AD-C08 | El cliente se entera de lo que está apagado y no puede cambiarlo |

## Decisiones

Provisionales, tomadas el 2026-12-25 con la autonomía que el usuario dio al orquestador.

- **AD-D01 · Cuatro claves sueltas y no un JSON.** En el panel, un `Boolean` es una casilla; un JSON con una coma de más lo apaga todo o nada.
- **AD-D02 · No hay que crear ninguna para lanzar.** La que no existe es la de fábrica. Una lista menos para el usuario.
- **AD-D03 · La probabilidad va en enteros de 0 a 60.** `0.4` y `40` se confunden con prisa: el número con decimales no se aplica y el registro lo dice.
  El tope es vez y media la de fábrica (40). *Deshacerla:* `Config/Switches`.
- **AD-D04 · Un valor mal escrito deja el que había, y no el de fábrica.** Quien apagó a la mamá y luego se equivoca al escribir no la enciende sin querer.
- **AD-D05 · La cama cerrada se sigue viendo y dice `Bed closed`.** Quitarla dejaría un hueco en el corral y una bestia sin sitio.
- **AD-D06 · Sam sí desaparece, con su poste.** Un poste que dice «vuelve en 4:26» y no se cumple es peor que nada.
- **AD-D07 · Los clientes no saben la probabilidad de la mamá, ni si está apagada.** No lo necesitan, y que no se sepa si viene es parte del susto (L-D12).
- **AD-D08 · `LiveReader` lee la configuración para los códigos y los interruptores.** Eran las mismas treinta líneas.
- **AD-D09 · Tope de 35 eventos por jugador y minuto.** 8 × 35 = 280, lo que admite Roblox con ocho. Lo que pasa de ahí se cuenta en el registro y no se manda.
- **AD-D10 · Quién se acerca a Sam se mira una vez por segundo y solo mientras vende.** Nadie más lo cuenta en el servidor.
- **AD-D11 · Al irse, un susto cuenta durante 60 s.** Por delante de lo que se tenga en las manos. *Deshacerla:* `StruckSeconds`.
