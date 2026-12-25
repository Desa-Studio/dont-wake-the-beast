# 009 · Primer ciclo: que se entienda, que no aburra y que ayudar valga la pena

Lo decidió el orquestador el 2026-12-25 con la autonomía que dio el usuario ese día a las 02:28: lo que pase las pruebas y la revisión sube a `main` y se le enseña después.
Los criterios de detalle y las decisiones de cada línea están en su nota; esto es el contrato del conjunto.

## Qué ve el jugador

- Después de `Canyon` la línea de objetivo sigue: metas grandes y encargos que vuelven ([A](a-objetivos.md)).
- Ve desde lejos que la bestia de un amigo está a punto de despertar, le ayuda, y los dos leen un gracias ([B](b-ayudar.md)).
- Sabe cuándo le han oído, cuándo se rompe la jaula y cuánto quita un tropiezo ([C](c-avisos.md)).
- Su primer viaje no tiene botones ni avisos que estorben ([D](d-primer-viaje.md)).
- En la caminadora revienta burbujas que dan `Speed` ([E](e-burbujas.md)).
- Una flecha señala la bestia que no ve ([F](f-flecha.md)).
- Las bestias llevan su cara también en las ventanas ([G](g-caras-interfaz.md)).
- Desde que entra ve la portada del juego ([H](h-portada.md)).
- Una de cada tres noches llega Snoozy Sam a vender ([K](k-mercader.md)).
- Al volver con una `Rare` o mejor, a veces le persigue su mamá ([L](l-guardian.md)).
- No se atasca detrás de los puestos ([M](m-hueco.md)) y su primera bestia está más cerca ([N](n-primera-bestia.md)).
- Con mando y en teléfono se arreglan tres restos ([O](o-restos.md)).

## Criterios

| Id | Criterio | Nota |
|---|---|---|
| C01 | Tras `Canyon` siempre hay un siguiente paso, y agotadas las metas, encargos | [A](a-objetivos.md) |
| C02 | Ayudar se ve, se agradece y paga con tope; con un solo jugador nada cambia | [B](b-ayudar.md) |
| C03 | Oír, jaula baja y tropiezo se dicen en pantalla sin pisarse | [C](c-avisos.md) |
| C04 | El primer viaje no tiene `Sprint` ni avisos sobre la instrucción | [D](d-primer-viaje.md) |
| C05 | Tocar las burbujas acelera el entreno un 15 % como mucho; no tocarlas no quita nada | [E](e-burbujas.md) |
| C06 | La flecha sale a los 3 s sin ver ninguna bestia cargable y no tapa botones | [F](f-flecha.md) |
| C07 | La portada sale desde `ReplicatedFirst` y se quita sola si el cliente no arranca | [H](h-portada.md) |
| C08 | Snoozy Sam vende tres ofertas por monedas, cada una una vez por visita; lo decide el servidor | [K](k-mercader.md) |
| C09 | La mamá quita sueño, nunca la bestia, y no sale en los primeros viajes del tutorial | [L](l-guardian.md) |
| C10 | El ritmo se mide con todo junto y los topes quedan escritos en pruebas | [x-juntas](x-juntas.md) |

## Queda fuera

- Nada nuevo que se pague con Robux.
- Recompensas diarias (D26 sigue igual).
- Sonidos nuevos: los hace otra persona.
- El aspecto de la interfaz en general: es la línea AA del [tercer ciclo](../011-tercer-ciclo/spec.md).
