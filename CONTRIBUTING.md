# Contribuir a PACHAMAMA

## Por dónde partir

Lee el [GDD](docs/GDD.md), la [arquitectura](docs/ARQUITECTURA.md) y el [backlog](docs/BACKLOG_MVP.md). El hito activo y sus tareas están en el backlog, cada una con criterio de aceptación. Si vas a tocar la simulación, lee antes la [especificación](docs/ESPECIFICACION_SIM.md): sus vectores de prueba son obligatorios.

## Reglas que no se negocian

- La simulación en `game/sim/` es determinista con enteros: nada de punto flotante, nodos de Godot, física del motor ni azar del motor. Detalle en `CLAUDE.md`.
- Los números de balance viven en los JSON de datos, solo con números enteros.
- Todo cambio de simulación viene con tests en `game/tests/` y los tests pasan headless.
- Una tarea del backlog por cambio. Cambios pequeños y revisables.

## Balance y diseño

Los cambios de números se proponen con datos: qué se midió, en cuántas partidas y qué se espera que cambie. `tools/balance_check.py` recalcula duelos y economía desde los JSON. Las decisiones de diseño se registran en `docs/DECISIONES.md`.

## Cultura

Los términos quechuas y aymaras se escriben según el glosario del GDD y se explica su significado. Si conoces la cultura andina y ves algo mal usado, ese aporte vale tanto como código: abre un issue contándolo.

## Licencia de los aportes

Al contribuir aceptas que el código se publica bajo GPL-3.0 y el arte y la documentación bajo CC BY-SA 4.0.
