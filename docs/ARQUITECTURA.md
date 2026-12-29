# Arquitectura técnica

## Stack

- Godot 4.8, GDScript, exportaciones a Android arm64, Windows x86_64 y Linux x86_64.
- Simulación en GDScript puro. Si el perfilado lo exige, los sistemas calientes se mueven a GDExtension en C++ manteniendo la misma interfaz.
- Relay en Go. Nakama entra después para cuentas y matchmaking, no en el MVP.
- CI en GitHub Actions: tests de determinismo y exportaciones de las tres plataformas en cada cambio a la rama principal.

## Estructura del repo

```text
pachamama/
  CLAUDE.md
  README.md
  docs/
  assets/       branding e íconos del proyecto, fuera del juego
  data/         JSON de balance, se mueve a game/data/ en la tarea 1 del M0
  game/
    project.godot
    sim/        simulación pura, sin nodos
    render/     escenas 3D y cámara
    ui/         HUD y controles
    data/       JSON de balance dentro del proyecto Godot
    assets/     modelos, texturas, audio del juego
    tests/      determinismo, replay, sistemas, dentro del proyecto
  server/       relay en Go
  tools/        scripts de exportación y balance
```

Los tests viven dentro de `game/` porque corren con el proyecto Godot en modo headless y necesitan resolver rutas `res://`. Los datos viven dentro de `game/data/` por la misma razón; la carpeta `data/` de la raíz es transitoria hasta la tarea 1 del M0, que los mueve y borra la de la raíz para que no existan dos copias.

## Simulación determinista

La especificación exacta, con vectores de prueba, está en `docs/ESPECIFICACION_SIM.md`. Resumen:

- Tick fijo de 15 por segundo. La partida avanza solo cuando están los comandos de todos los jugadores para ese tick.
- Input delay de 3 ticks: una orden emitida en el tick T se ejecuta en T+3.
- Posiciones en centímetros enteros, mapa de 19200 por 19200 centímetros. Recursos en milésimas enteras.
- RNG xorshift64 con semilla acordada al crear la partida, desplazamientos 13, 7 y 17, derecha lógica.
- Hash FNV-1a de 64 bits sobre el estado canónico cada 15 ticks, para detectar desync.
- Replay: encabezado con versión, hash de datos, mapa y semilla, más comandos por tick. Nada más.

## Modelo de entidades

Arreglos paralelos indexados por id de entidad: tipo, dueño, posición x e y, vida, estado, objetivo, cooldown, resto de movimiento, carga. Sin un objeto por unidad. Los sistemas recorren los arreglos en orden de id.

Orden fijo de sistemas por tick:

1. Aplicar comandos del tick.
2. Producción y colas de entrenamiento, avance de edad.
3. Economía: recolección, depósito, ofrendas, ayni y captura de la huaca neutral.
4. Movimiento con flow fields y separación local.
5. Adquisición de objetivos.
6. Combate y proyectiles.
7. Poderes divinos y efectos temporales.
8. Muertes y limpieza.
9. Condición de victoria.
10. Hash de estado cuando corresponda.

## Pathfinding

Grilla de 1 metro, 192 por 192 celdas. Flow field por celda destino calculado con Dijkstra sobre costos enteros, compartido por todo el grupo que va al mismo destino. Caché de flow fields con clave destino más versión de obstáculos: el resultado es el mismo se recalcule o no, así que la caché no afecta el determinismo. Separación local con hash espacial recorrido en orden de id.

Los edificios ocupan celdas y suben la versión de obstáculos. El río y los nodos de recursos también bloquean; los puentes y la isla central son transitables según `docs/MAPA_VALLE_ANDINO.md`. Sin murallas en el MVP para mantener simple el bloqueo de caminos.

## Combate

Alcances en centímetros, daño entero, armadura como porcentaje entero, cooldown en ticks. Los proyectiles del hondero, el boleador, el amaru y la atalaya son entidades de simulación que persiguen a su objetivo: impactan siempre si el objetivo sigue vivo al llegar. La animación y el rastro visual son solo render.

## Niebla de guerra

En el MVP la niebla es visual: la simulación conoce todo, la interfaz oculta lo no explorado y atenúa lo explorado sin visión actual. La IA, cuando exista, debe decidir solo con información visible para su jugador. Se acepta el riesgo de mapa revelado por trampa en esta etapa.

## Datos

Unidades, edificios, poderes, economía y mapa en JSON dentro de `game/data/`, cargados al iniciar y convertidos a enteros. En los JSON solo hay números enteros. El hash de los datos, calculado como dice `docs/ESPECIFICACION_SIM.md`, viaja en el lobby: si no coincide entre clientes, la partida no parte. Los mods futuros son conjuntos de datos alternativos con su propio hash.

## Render e interfaz

El render interpola posiciones entre el tick anterior y el actual. Modelos low poly con MultiMeshInstance3D por tipo de unidad y color de equipo por instancia. La interfaz emite comandos y lee estado: nunca escribe en la simulación.

## Tests obligatorios

- Vectores conocidos de RNG y hash según `docs/ESPECIFICACION_SIM.md`.
- Determinismo: escenario fijo de 200 unidades y 900 ticks, hash final conocido.
- Replay: grabar una partida de prueba y reproducirla con el mismo hash.
- Sistemas: economía, producción, combate, poderes y captura con casos unitarios.
- Los tests de simulación corren headless y sin ventana.

## Rendimiento

Presupuesto por tick en Android gama media: simulación bajo 4 ms con 200 unidades. Render a 30 fps estables y menos de 100 draw calls. Si GDScript no alcanza, se perfila primero y se mueve a C++ solo el sistema caliente, sin cambiar reglas ni resultados.
