# La puerta y los grupos que Roblox corta por tiempo (a medias)

Línea de P1, rama `p1-puerta`, desde `tanda-1` ba605a6c. Pausada el 2026-12-25 a las 18:50 porque se apagaba el PC.

## Hecho

- Un grupo que Roblox corta por tiempo (`DEADLINE_EXCEEDED`) se repite una vez, y solo uno por suite: un segundo no cabe en los 25 minutos de GitHub.
- La salida lo dice al ocurrir, en el resumen (`SECOND TRY`, con los segundos de cada intento) y al final.
- No se repite nunca un grupo con una prueba en rojo, ni uno que falla por otra cosa. Tampoco el que Roblox pierde de vista (600 s): no se sabe si sigue
  corriendo, y su espera ya gasta diez minutos.
- `tools/tests/arch.test`: 204 en verde; seis de las nuevas estaban en rojo antes del cambio. Tipos y arquitectura, limpios.

## Falta

1. Verlo con una tarea de verdad: una prueba que duerma 400 s con tope de 500 s, y que al repetir no duerma.
2. Medir cada archivo y decidir el tamaño de los grupos. Hoy son 70 por grupo, 9 grupos; el peor normal, 206 s. La máquina lenta tardó más del triple
   (96 s contra más de 304). Candidato: 50 por grupo, 13 grupos.
3. El tope de 30 s por prueba: el rojo de e641759d aún tenía el de 5 s, así que no fue la causa. Con 30, cuatro o cinco pruebas colgadas bastan para llevar
   un grupo a los 300 s, y entonces no se sabe cuáles eran. Candidato: 15 s, que deja sitio a los 10 de `Stage`.
4. Punto 8 de las pruebas en `docs/guia-de-ingenieria.md`, revisión con contexto limpio y aviso.
