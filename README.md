# PACHAMAMA

**Los dioses piden. La tierra responde.**

RTS mitológico open source, multijugador con crossplay entre Android, Windows y Linux, inspirado en los clásicos del género y construido alrededor de una mecánica propia: el **ayni**, la reciprocidad con la tierra.

## Visión

Los panteones del mundo disputan las huacas, lugares sagrados donde el favor de los dioses se gana con ofrendas. Extraer sin devolver tiene un costo. La Pachamama no es una unidad ni un jefe: es la tierra misma, el sistema que observa cómo juega cada pueblo.

## Pilares de diseño

1. **Mitología jugable, no decorativa**: edades, dioses menores, héroes, unidades míticas y poderes divinos definen cada partida.
2. **Decisiones sobre APM**: partidas de 12 a 20 minutos, población máxima de 100, controles táctiles de primera clase para que celular y PC compitan en igualdad.
3. **Crossplay real**: simulación determinista en lockstep, el mismo juego en Android, Windows y Linux.
4. **Open source y moddeable**: unidades, edificios y poderes definidos en datos, no hardcodeados.

## Alcance del MVP

- Un panteón jugable: **Andinos**, en partidas espejo 1 contra 1.
- Dos edades: Arcaica y Clásica, con elección de dios menor al avanzar.
- Un mapa: Valle Andino, simétrico, con una huaca neutral en el centro.
- Multijugador lockstep por relay con código de sala, replay y detector de desync.
- Sin campaña, sin otros panteones y sin ranked en el MVP.

## Documentos

- `docs/GDD.md`: diseño del juego.
- `docs/ARQUITECTURA.md`: arquitectura técnica y reglas de determinismo.
- `docs/PROTOCOLO_RED.md`: lockstep, comandos y relay.
- `docs/BALANCE_MVP.md`: números iniciales del MVP.
- `docs/BACKLOG_MVP.md`: tareas ordenadas con criterios de aceptación.
- `CLAUDE.md`: reglas para el agente de código.
- `PROMPT_INICIAL_CLAUDE.md`: primer mensaje para Claude Code.
- `data/`: datos iniciales de unidades y edificios en JSON.

## Stack propuesto

- Godot 4.8 con GDScript para juego, interfaz y render.
- Simulación determinista en GDScript puro, sin nodos, portable a GDExtension en C++ si el rendimiento lo exige.
- Relay en Go y Nakama para cuentas, lobby y matchmaking en una fase posterior.
- Licencia propuesta: GPL-3.0 para el código y CC BY-SA para el arte.

## Estado

Fase de diseño. Todavía no hay código de gameplay.
