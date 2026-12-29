# Backlog del MVP

Una tarea por sesión de agente. Cada tarea se cierra solo si cumple su criterio de aceptación y los tests pasan.

## M0: cimientos y prueba de determinismo

1. Crear el proyecto Godot 4.8 con la estructura de `docs/ARQUITECTURA.md`, mover `data/` de la raíz a `game/data/` y borrar la copia de la raíz. Aceptación: el proyecto abre y exporta a Linux sin errores, y no quedan dos copias de los datos.
2. Implementar RNG xorshift64 y hash FNV-1a en `game/sim/` según `docs/ESPECIFICACION_SIM.md`. Aceptación: los vectores de prueba del documento pasan tal cual, incluyendo semilla 0 y `next_range`.
3. Implementar el bucle de ticks fijos con comandos canónicos y replay en memoria. Aceptación: grabar 900 ticks de comandos de prueba y reproducirlos da el mismo hash, y un comando inválido se ignora igual en ambas corridas.
4. Escenario de estrés: 200 entidades moviéndose con enteros y acumulador de movimiento. Aceptación: hash idéntico en dos corridas y tiempo por tick medido y reportado.
5. CI con tests headless en cada push. Aceptación: un push con un test roto se marca en rojo.

## M1: núcleo de simulación

6. Entidades en arreglos paralelos y carga de datos JSON a enteros, con validación de que no haya números no enteros. Aceptación: crear y matar entidades sin reutilizar ids, test verde, y el hash de datos es estable entre corridas.
7. Grilla del mapa Valle Andino según `docs/MAPA_VALLE_ANDINO.md`, obstáculos, río, puentes, isla y flow fields. Aceptación: 60 unidades cruzan de una base a la otra por la isla y por un puente sin atravesar el río ni un edificio.
8. Separación local y formaciones simples al llegar. Aceptación: las unidades no se apilan en un punto.
9. Economía: recolección, carga en milésimas, depósito en Centro del Ayllu y Colca, andenes, construcción con varios aldeanos y reparación. Aceptación: test de recursos tras 60 segundos simulados con valores esperados escritos a mano.
10. Producción con colas, población reservada, cancelaciones con reembolso y topes de aldeanos y chasquis. Aceptación: en un escenario en Edad Clásica, construir un Cuartel y entrenar 5 lanceros por comandos; en Edad Arcaica el mismo comando se ignora.
11. Combate cuerpo a cuerpo, armadura, bonus, proyectiles y ralentización. Aceptación: duelo lancero contra hondero y boleador contra hondero con resultado reproducible por hash.
12. Ofrendas, favor con tope 100, ayni, captura de la huaca neutral y avance de edad con elección de dios menor y pasivas. Aceptación: test del ciclo completo de ofrenda, de la captura y del avance, incluyendo cancelar el avance.
13. Poderes divinos con costo, cooldown, primer uso gratis y descuento por ayni generosa. Aceptación: los tres poderes del MVP funcionan por comandos, el primer uso no descuenta favor y el Temblor baja el ayni.
14. Condición de victoria y rendición. Aceptación: destruir el Centro del Ayllu termina la partida en el replay.

## M2: vertical slice jugable offline

15. Render del Valle Andino según `docs/DIRECCION_ARTE.md` y las referencias, empezando por la herramienta de captura de comparación de `docs/PROMPTS_VISUALES_CLAUDE_CODE.md`. Aceptación: captura de la cámara base comparable con la referencia y 30 fps en el equipo de desarrollo con 200 unidades.
16. Modelos placeholder por unidad y edificio con silueta, escala visual y color de equipo de `docs/DIRECCION_ARTE.md`. Aceptación: se distingue cada tipo a distancia de juego en la captura de comparación.
17. Cámara, selección y órdenes con mouse. Aceptación: jugar una partida completa contra un rival quieto.
18. HUD de PC según `docs/DIRECCION_ARTE.md`: recursos, población, favor, ayni con su ícono de estado, minimapa con río diagonal, panel de selección, colas de producción y botón de poder. Aceptación: captura comparable con la referencia de PC y toda la información del GDD visible sin abrir menús.
19. Niebla de guerra visual. Aceptación: lo no explorado se oculta y lo explorado se atenúa.
20. IA simple que recolecta, construye, ofrenda, avanza de edad y ataca por comandos. Aceptación: partida completa contra la IA sin errores en 20 minutos simulados.

## M3: multijugador lockstep

21. Lockstep en red local con ENet y input delay de 3 ticks. Aceptación: dos instancias en la misma red terminan una partida con hashes iguales.
22. Relay en Go con salas por código de 6 caracteres. Aceptación: partida entre dos redes distintas vía relay.
23. Lobby con chequeo de versión y hash de datos. Aceptación: un cliente con datos distintos no puede partir.
24. Desync: reporte de hash, guardado de replay y pausa por desconexión. Aceptación: forzar un desync lo detecta y deja el replay guardado.
25. Exportaciones Android, Windows y Linux desde CI. Aceptación: los tres artefactos se generan en cada release.

## M4: Android y pulido

26. Controles táctiles e interfaz móvil según el GDD y `docs/DIRECCION_ARTE.md`, con menú radial de nombres correctos. Aceptación: captura comparable con la referencia móvil y partida completa jugable solo con toques en un teléfono gama media.
27. Optimización: MultiMesh, atlas de texturas y presupuesto de draw calls. Aceptación: 30 fps estables con 200 unidades en gama media.
28. Audio: música, ambiente y confirmaciones de orden. Aceptación: cada orden importante tiene respuesta sonora.
29. Tutorial mínimo dentro de la primera partida. Aceptación: un jugador nuevo recolecta, construye la Huaca, ofrenda y avanza de edad sin ayuda externa.
30. Playtest cerrado y ajuste de balance con datos de partidas. Aceptación: informe con duración media, edad de avance, uso de poderes, tiempo de control de la huaca neutral y comprensión del ayni. Si los jugadores no entienden el ayni tras dos partidas, se corta la mecánica.

## Fuera de alcance hasta terminar M4

Otros panteones, campaña, ranked, cuentas, murallas, reliquias, maravilla, editor de mapas y partidas de más de 2 jugadores.
