# Diseño de las cinco carretas

Una carreta se gana al renacer, así que cada una tiene que parecer mejor que la anterior desde lejos y desde atrás, que es
desde donde la ve su dueño todo el viaje. Por eso la puerta trasera lleva lo más vistoso y lo de delante es bajo.

| | Se reconoce por | Jaula | Ruedas | Luz | Asa |
|---|---|---|---|---|---|
| **Rickety Wagon** | Tablas torcidas, ninguna igual, con una nueva sobre un agujero y un trapo rojo clavado | Postes que se inclinan cada uno a su lado; un larguero partido y atado con cuerda | Cuatro de cruz, y una remendada con tablas y clavos | Un tarro de luciérnagas en la esquina de atrás | Palo oscuro atado con cuerda |
| **Farm Cart** | Un granero: rojo con aspas blancas, lleno de heno, con un girasol | Vallas blancas que se abren hacia fuera | Dos muy grandes, amarillas | Dos tarros de luciérnagas | Madera limpia con aros blancos |
| **Iron Hauler** | Un camión de planchas con dos tubos de escape, una cadena gruesa a cada lado, esquinas amarillas y un gancho | Barrotes gruesos bajo un larguero de acero | Seis neumáticos con tacos bajo un guardabarros | Dos focos azules delante y dos pilotos rojos detrás | Acero con puños amarillos |
| **Neon Cruiser** | Un trineo de luz: el costado sube detrás y se enrolla delante | Largueros de metal sobre postes finos | Cuatro aros de luz | Dos motores celestes detrás y el borde rosa: solo en los filos, para no cansar | Oscura con una línea rosa |
| **Beast Barge** | Un barco negro y oro con la cabeza de una bestia dormida en la proa | Costillas de marfil que se abren, con un larguero de oro | Seis de oro con cubo rojo, y escudos entre ellas | Tres ventanas encendidas en la popa y dos tarros de luciérnagas | Lanza con aros de oro |

## Reglas que cumplen todas

Las mide `py -m cartgen check`:

- 6.000 triángulos como mucho, con sus ruedas y con el peor daño puesto.
- Nada mide más de 4,75 studs desde el suelo y nada entra en el sitio de las bestias (`Rules/CartSeats`).
- Las ruedas pisan el suelo y giran sobre su eje.
- La barra del asa llega a las dos manos (D11) y no entra en la espalda del jugador.

## El asa

Son dos mallas. La **barra**, con un puño a lo largo en cada mano, va fija a la raíz del personaje, así que las manos nunca
la sueltan. La **lanza** sale del enganche de la carreta y apunta a esa barra: en un giro cerrado gira con el jugador, y
siempre mide lo mismo, porque la barra está justo encima del enganche del personaje. Con la carreta aparcada quedan en el
suelo; en la plaza, levantadas, para no salirse del pedestal.

## El daño

Tres mallas que se dibujan encima, cada una con todo lo de la anterior (`carts/wounds.py`):

1. Grietas en la puerta y una barra partida.
2. Un boquete, una tabla colgando y dos barras más.
3. Otro boquete, tablas cruzadas en los dos lados y la puerta abierta por arriba.
