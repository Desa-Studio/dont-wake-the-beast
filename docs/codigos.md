# Códigos de regalo

Los códigos **no están en el repositorio, y no se escriben aquí**: el repositorio es público. Viven en la configuración en vivo de
Roblox, que solo lee el servidor, y se cambian sin publicar el juego. Llegan a los servidores en un minuto, cinco como mucho.

## Poner un código

1. [Creator Dashboard](https://create.roblox.com/dashboard/creations) → el juego → **Configs** → **Create config**.
2. **Key:** `gift_codes`. **Type:** JSON. Si ya existe, se edita: es un solo objeto con todos los códigos.
3. Una entrada por código, con el propio código como nombre:

```json
{
  "<EL CÓDIGO>": { "share": 1, "chances": 1, "startsAt": 0, "endsAt": 1798761600 }
}
```

| Campo | Qué es | Límite |
|---|---|---|
| el nombre | Letras y números, sin acentos. Da igual en mayúsculas o minúsculas | De 6 a 20 |
| `share` | Centésimas de las monedas que pide el próximo renacimiento del jugador: `1` son 200 monedas antes del primero y 1.500 antes del segundo | Entero de 0 a 3 |
| `chances` | `Second Chances` que da | Entero de 0 a 2 |
| `startsAt` | Cuándo empieza, en segundos Unix. Se puede quitar | — |
| `endsAt` | Cuándo caduca, en segundos Unix. **Obligatorio** | Después de `startsAt` |

4. **Publish now.**

## Lo que cuida el servidor

- Los códigos que valen a la vez no pueden sumar más de **3** de `share`: si suman más, sobra el último por orden alfabético. Los de
  semanas distintas no se estorban. Así, los de un mismo momento no adelantan un renacimiento más de un 5 %
  (`tests/balance/Gifts.spec.luau`).
- Como mucho 20 códigos en la lista. Borra los caducados cuando ya nadie pregunte por ellos.
- Una entrada mal escrita se ignora y las demás siguen. La consola del servidor dice cuál por su orden («gift code 2 of 5»), nunca
  por su nombre.
- Cada jugador usa un código una vez en la vida, aunque se borre y se vuelva a poner. Tras cinco fallos espera hasta
  que pase un minuto desde el primero.
- Un código que nadie adivine: mejor dos palabras y un número que una palabra corriente.

## Dónde anunciarlos

En la página del juego o del grupo en Roblox. **No** en Discord ni en otra red: las
[normas de Roblox](https://about.roblox.com/community-standards) prohíben sacar a los jugadores de Roblox, y los nuestros tienen de 9 a 14 años.

# Invitar amigos

Quien invita y quien llega ganan una `Second Chance` cuando el nuevo entrega su primera bestia. Funciona sin configurar nada, con el
juego publicado desde hace un día. Lo opcional es el cartel de la ventana de Roblox: **Engagement → Referral Rewards → Add Reward
Details**, con «Second Chance» de premio y un límite de 10.
