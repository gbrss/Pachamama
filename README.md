# PACHAMAMA

RTS 3D open source inspirado en la mitología andina, al estilo de los clásicos de estrategia en tiempo real con dioses, héroes y poderes divinos. Para Android, Windows y Linux, con multijugador entre plataformas.

> Las huacas del mundo han despertado. Cada pueblo busca el favor de sus dioses para dominarlas, pero la tierra lleva la cuenta: quien extrae sin devolver, paga.

## La idea

Recolectas comida, madera y oro, ofrendas en tu Huaca para ganar favor, avanzas de edad eligiendo un dios menor, levantas tu ejército con contraunidades, disputas la huaca neutral del centro del mapa y destruyes el Centro del Ayllu rival.

La mecánica propia es el **ayni**, la reciprocidad: ofrendar hace que la tierra responda con mejores cosechas y poderes más baratos, y usar poderes ofensivos tiene un costo de reciprocidad. La Pachamama no pelea por nadie. Observa.

## Estado

Fase de diseño avanzado, listo para implementar el hito M0. Todavía no hay código del juego: este repo contiene el diseño completo del MVP, la especificación exacta de la simulación determinista con vectores de prueba, el mapa especificado con coordenadas, los datos de balance y el backlog por hitos.

- **M0**: cimientos y prueba de determinismo. Siguiente paso.
- **M1**: núcleo de simulación.
- **M2**: vertical slice jugable offline contra IA.
- **M3**: multijugador lockstep con relay.
- **M4**: controles táctiles Android y pulido.

## Documentación

- [GDD](docs/GDD.md): diseño del juego, pilares, panteón andino, ayni, controles y glosario.
- [Arquitectura](docs/ARQUITECTURA.md): stack, simulación determinista, pathfinding y rendimiento.
- [Especificación de la simulación](docs/ESPECIFICACION_SIM.md): RNG, hash, movimiento y comandos exactos, con vectores de prueba.
- [Mapa Valle Andino](docs/MAPA_VALLE_ANDINO.md): geometría, río, puentes, recursos y captura de la huaca neutral.
- [Balance del MVP](docs/BALANCE_MVP.md): números de partida.
- [Informe de balance](docs/INFORME_BALANCE.md): análisis previo a programar, con los hallazgos que cambiaron el diseño.
- [Protocolo de red](docs/PROTOCOLO_RED.md): lockstep, comandos y relay.
- [Backlog del MVP](docs/BACKLOG_MVP.md): tareas por hito con criterio de aceptación.
- [Decisiones](docs/DECISIONES.md): registro de decisiones de diseño y arquitectura.
- [Identidad visual](docs/IDENTIDAD_VISUAL.md): logo, ícono, paleta y tipografías.
- [Dirección de arte](docs/DIRECCION_ARTE.md): aspecto objetivo del juego, con imágenes de referencia en `docs/referencias/`.
- [Prompts visuales para Claude Code](docs/PROMPTS_VISUALES_CLAUDE_CODE.md): sesiones para construir la escena y la interfaz contra las referencias.

## Tecnología

Godot 4.8 con GDScript. Simulación determinista de tick fijo con enteros, pensada para que Android, Windows y Linux simulen la misma partida bit a bit y solo viajen comandos por la red. Relay en Go. Datos de balance en JSON, moddeables desde el día uno.

## Contribuir

Lee [CONTRIBUTING.md](CONTRIBUTING.md). Las tareas están en el backlog con criterio de aceptación; el hito activo es M0.

## Licencia

Código bajo GPL-3.0. Arte y documentación bajo CC BY-SA 4.0, ver [ASSETS_LICENSE.md](ASSETS_LICENSE.md).

## Nota cultural

La Pachamama es parte de una espiritualidad andina viva. Este juego es una obra de ficción inspirada en tradiciones andinas, desarrollada con respeto: la Pachamama no es un personaje jugable, los términos se usan con su significado explicado en el glosario del GDD y se busca revisión de personas conocedoras de la cultura andina antes de publicar.
