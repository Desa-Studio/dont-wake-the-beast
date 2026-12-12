# Prueba técnica D38 · `jest-roblox` en un proyecto de Luau puro con Rojo

- **Tarea:** R001-T003 · **Fecha:** 2026-12-12 · **Máquina:** Windows 11, Roblox Studio instalado
  y con sesión iniciada
- **Pasa si:** la suite corre en 15 s o menos y diez corridas seguidas dan el mismo resultado.
- **Resultado:** pasa a medias. Las diez corridas dan el mismo resultado y el código de salida es
  correcto, pero cada corrida tarda entre 19 y 22 s, no 15.

## Dos hallazgos que cambian lo que fijaba la guía

1. **Jest-Lua 3.10.0 de `jsdotlua` devuelve el resultado al revés.** Con esa versión,
   `jest-roblox` 0.4.12 terminó con código 0 con una prueba rota y con código 1 con la suite en
   verde. La causa está en el paquete, en `jest-core/src/TestScheduler.lua`, línea 434:

   ```lua
   aggregatedResults.success = anyTestFailures or aggregatedResults.snapshot.failure or anyReporterErrors
   ```

   Falta el `not`. El paquete oficial `roblox/jest` 3.21.0 lo trae bien (línea 345:
   `success = not (anyTestFailures or ...)`). El usuario decidió el 2026-12-12 cambiar a
   `roblox/jest@3.21.0` y `roblox/jest-globals@3.21.0`. `jsdotlua/jest` no tiene versión
   posterior a la 3.10.0 en el registro de Wally.
2. **El backend `studio-cli` arranca Studio en cada corrida.** De los ~20 s, unos 16,5 son el
   arranque de Studio; las pruebas tardan 1 ms. El tiempo no depende del tamaño de la suite.

## Configuración que funciona

`jest.config.luau`, con un proyecto en línea que incluye los archivos por ruta de disco:

```luau
return {
	backend = "studio-cli",
	rojoProject = "test.project.json",
	jestPath = "ReplicatedStorage/DevPackages/Jest",
	test = {
		projects = {
			{ test = { displayName = "tests", include = { "tests/**/*.spec.luau" } } },
		},
	},
}
```

Lo que no funcionó, con su mensaje real:

- `projects = { "ReplicatedStorage/Tests" }`:
  `Error: Failed to load project config file ReplicatedStorage/Tests: Required config (ReplicatedStorage/Tests) cannot be resolved.`
- Sin `projects`, con `testMatch = { "**/*.spec" }`: `No test files found in any project`.

Requisitos de `studio-cli` comprobados: Studio instalado y con sesión iniciada; el corredor
construye el lugar con Rojo, instala solo su plugin (`JestRobloxRunner.cli-g2-0.4.12-….rbxm` en
la carpeta de plugins de Studio) y abre Studio en un escritorio oculto. La primera corrida en frío
agotó la ventana de arranque de 45 s:

```text
Error: studio-cli: Studio did not start the run within 45000ms and was terminated.
  Probable cause: Studio is not logged in. Open Roblox Studio, log in, then run again.
  On a slow machine, set JEST_ROBLOX_STUDIO_BOOT_TIMEOUT to allow a slower boot.
```

Las siguientes corrieron con `JEST_ROBLOX_STUDIO_BOOT_TIMEOUT=150000`. Deja `.jest-roblox/` como
carpeta de trabajo, que queda fuera de git.

## Rojo y verde

Con `FakeClock` sin escribir (Jest-Lua 3.10.0), la corrida falló por el motivo esperado:

```text
 FAIL Tests/fakes/FakeClock.spec
● Test suite failed to run
    FakeClock is not a valid member of Folder "ReplicatedStorage.Tests.fakes"
 Test Files  1 failed | 1 passed (2)
      Tests  1 passed (1)
```

Con `FakeClock` escrito y `roblox/jest` 3.21.0:

```text
▶ tests  2 passed (3 tests)
 Test Files  2 passed (2)
      Tests  3 passed (3)
exit 0
```

Con una aserción rota a propósito (`toBe(121)` donde vale 120), deshecha después:

```text
▶ tests  1 failed | 1 passed (3 tests)
 ❯ tests/fakes/FakeClock.spec.luau (2 tests | 1 failed)
   × starts at the given time 1ms

⎯⎯⎯ Failed Tests 1 ⎯⎯⎯

 FAIL tests/fakes/FakeClock.spec.luau:15 > FakeClock > starts at the given time
Expected: 121
Received: 120
  14| 
> 15| 		expect(clock:now()).toBe(121)
  16| 	end)

 Test Files  1 failed | 1 passed (2)
exit 1
```

## Diez corridas seguidas

`jest-roblox --backend studio-cli --no-color`, cronometradas de principio a fin:

```text
run 1: exit 0, 20148 ms,  Tests 3 passed (3)
run 2: exit 0, 20713 ms,  Tests 3 passed (3)
run 3: exit 0, 20380 ms,  Tests 3 passed (3)
run 4: exit 0, 20962 ms,  Tests 3 passed (3)
run 5: exit 0, 19585 ms,  Tests 3 passed (3)
run 6: exit 0, 22349 ms,  Tests 3 passed (3)
run 7: exit 0, 20388 ms,  Tests 3 passed (3)
run 8: exit 0, 21253 ms,  Tests 3 passed (3)
run 9: exit 0, 19174 ms,  Tests 3 passed (3)
run 10: exit 0, 21030 ms,  Tests 3 passed (3)
```

Mínimo 19,2 s, máximo 22,3 s, diez resultados iguales. Desglose de una corrida:
`Duration 17380ms (environment 16468ms, tests 1ms, cli 907ms, staging 4ms)`.

Los dos filtros del plan funcionan:

```text
$ jest-roblox --backend studio-cli -t "starts at the given time"
filter -t: exit 0,  Tests 1 passed | 2 skipped (3)
$ jest-roblox --backend studio-cli --testPathPattern smoke
filter --testPathPattern: exit 0,  Tests 1 passed (1)
```

## Decisión que se anota al cierre (D38)

- **Decidido por el usuario:** Jest-Lua pasa a `roblox/jest` 3.21.0. La fila de la guía
  («Jest-Lua 3.10.0») se corrige al anotar D38.
- **Propuesta, pendiente del usuario:** quedarse con `jest-roblox --backend studio-cli` como
  comando de pruebas de la puerta aunque tarde ~20 s, y subir el criterio de 15 s a 30 s. Motivos:
  es determinista, no pide nada abierto ni configurado y el tiempo es fijo. La reserva del plan (un
  script propio que lanza `runCLI` dentro de Studio) paga el mismo arranque si Studio está
  cerrado; con Studio ya abierto, el backend `studio` de `jest-roblox` hace eso mismo sin
  código propio y sirve de ciclo rápido. No se midió: necesita Studio abierto con el plugin.
