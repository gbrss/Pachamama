# CLAUDE.md: reglas del proyecto PACHAMAMA

Lee este archivo completo antes de tocar código. Después lee `docs/GDD.md`, `docs/ARQUITECTURA.md` y `docs/BACKLOG_MVP.md`, en ese orden. Para tareas de UI o arte, lee además `docs/IDENTIDAD_VISUAL.md` y usa los archivos de `assets/branding/` y `assets/icons/` sin recolorearlos ni deformarlos.

## Qué es este proyecto

RTS mitológico open source en Godot 4.8, multijugador lockstep con crossplay Android, Windows y Linux. El MVP es un panteón andino en partidas espejo 1 contra 1. Todo lo que no esté en el backlog del MVP está fuera de alcance, aunque parezca buena idea.

## Reglas no negociables de la simulación

La simulación vive en `game/sim/` y debe producir resultados bit a bit idénticos en ARM y x86. Violar cualquiera de estas reglas rompe el multijugador:

1. Solo enteros en la simulación. Posiciones en centímetros, tiempos en ticks, porcentajes como enteros. Prohibido `float` en `game/sim/`.
2. Tick fijo de 15 por segundo. Nada de `delta` variable dentro de la simulación.
3. Prohibidos en `game/sim/`: nodos de Godot, física, `NavigationAgent`, `randf`, `randi`, `Time`, `OS` y cualquier función con estado global.
4. Aleatoriedad solo desde el RNG propio con semilla de la partida.
5. Iteración siempre ordenada por id de entidad ascendente. Nunca depender del orden de un diccionario.
6. Los ids de entidad son crecientes y nunca se reutilizan dentro de una partida.
7. El render lee el estado y lo interpola. El render nunca modifica la simulación.
8. La interfaz y la IA solo pueden afectar la partida emitiendo comandos, igual que un jugador humano.
9. Cada cambio en la simulación requiere un test de determinismo: misma semilla y mismos comandos, mismo hash final.

## Arquitectura

- `game/sim/`: simulación pura en GDScript, sin dependencias de Godot más allá del lenguaje.
- `game/render/`: escenas 3D, cámara, niebla de guerra visual, animaciones.
- `game/ui/`: HUD, menús, controles táctiles y de PC.
- `game/data/`: JSON de unidades, edificios, poderes y tecnologías. Los números de balance viven aquí, nunca hardcodeados en la lógica.
- `server/`: relay de comandos. El servidor no simula la partida.
- `tests/`: tests de determinismo, replay y sistemas.

Si una tarea exige mezclar capas, detente y propón el diseño antes de implementarla.

## Forma de trabajar

1. Una tarea del backlog por sesión. No adelantes tareas futuras.
2. Antes de codear, resume en 5 líneas qué vas a hacer y qué archivos tocarás.
3. Escribe o actualiza el test antes que la implementación cuando la tarea toque la simulación.
4. Al terminar, corre los tests y reporta el resultado real, incluyendo fallos.
5. Commits pequeños con mensajes en español, en imperativo: "Agrega flow field para movimiento grupal".
6. Si un número de balance no está en `docs/BALANCE_MVP.md` o en `game/data/`, pregunta en vez de inventarlo.
7. Si una decisión de diseño no está en el GDD, pregunta en vez de inventarla.
8. Actualiza la documentación en el mismo commit cuando cambies un comportamiento descrito en ella.

## Rendimiento

- Objetivo Android gama media: 30 fps estables, menos de 100 draw calls.
- Unidades con MultiMeshInstance3D y modelos low poly de 500 a 1500 triángulos.
- Nada de sombras dinámicas complejas ni partículas pesadas en el MVP.
- La simulación completa de 200 unidades debe costar menos de 4 ms por tick en gama media.

## Cultura y propiedad intelectual

- La Pachamama no es una unidad, mascota ni jefe final. Es la tierra y el sistema de ayni.
- Nada de sacrificios humanos como mecánica ni estereotipos de pueblos originarios.
- Los términos quechuas y aymaras se usan con su ortografía correcta y se documenta su significado en el GDD.
- Prohibido usar nombres, arte, textos o diseños de Age of Mythology u otros juegos. Inspiración de género sí, copia no.
- Los patrones textiles del arte deben ser diseños geométricos originales, no copias de textiles sagrados o ceremoniales.

## Definición de terminado

Una tarea está terminada cuando cumple su criterio de aceptación del backlog, los tests pasan, no rompe el hash de determinismo de los replays de prueba y la documentación quedó actualizada.
