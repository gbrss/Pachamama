# Backlog del MVP

Una tarea por sesión de agente. Cada tarea se cierra solo si cumple su criterio de aceptación y los tests pasan.

## M0: cimientos y prueba de determinismo

1. Crear el repo y el proyecto Godot 4.8 con la estructura de `docs/ARQUITECTURA.md`. Aceptación: el proyecto abre y exporta a Linux sin errores.
2. Implementar RNG xorshift64 con semilla y hash FNV-1a en `game/sim/`. Aceptación: test con valores conocidos pasa.
3. Implementar el bucle de ticks fijos con comandos y replay en memoria. Aceptación: grabar 900 ticks de comandos de prueba y reproducirlos da el mismo hash.
4. Escenario de estrés: 200 entidades moviéndose con enteros. Aceptación: hash idéntico en dos corridas y tiempo por tick medido y reportado.
5. CI con tests headless en cada push. Aceptación: un push con un test roto se marca en rojo.

## M1: núcleo de simulación

6. Entidades en arreglos paralelos y carga de datos JSON a enteros. Aceptación: crear y matar entidades sin reutilizar ids, test verde.
7. Grilla del mapa, obstáculos y flow fields. Aceptación: 60 unidades cruzan el mapa rodeando un edificio sin atravesarlo.
8. Separación local y formaciones simples al llegar. Aceptación: las unidades no se apilan en un punto.
9. Economía: recolección, carga, depósito en Centro del Ayllu y Colca. Aceptación: test de recursos tras 60 segundos simulados.
10. Construcción y producción con colas. Aceptación: construir un Cuartel y entrenar 5 lanceros por comandos.
11. Combate cuerpo a cuerpo y proyectiles. Aceptación: duelo lancero contra hondero con resultado reproducible por hash.
12. Ofrendas, favor, ayni y avance de edad con elección de dios menor. Aceptación: test del ciclo completo de ofrenda y del avance.
13. Poderes divinos con costo, cooldown y primer uso gratis al desbloquearse. Aceptación: los tres poderes del MVP funcionan por comandos y el primer uso no descuenta favor.
14. Condición de victoria y rendición. Aceptación: destruir el Centro del Ayllu termina la partida en el replay.

## M2: vertical slice jugable offline

15. Render del Valle Andino con terreno, río y recursos. Aceptación: 30 fps en el equipo de desarrollo con 200 unidades.
16. Modelos placeholder low poly por unidad y edificio, con color de equipo. Aceptación: se distingue cada tipo a distancia de juego.
17. Cámara, selección y órdenes con mouse. Aceptación: jugar una partida completa contra un rival quieto.
18. HUD: recursos, población, favor, ayni, minimapa y colas de producción. Aceptación: toda la información del GDD visible sin abrir menús.
19. Niebla de guerra visual. Aceptación: lo no explorado se oculta y lo explorado se atenúa.
20. IA simple que recolecta, construye y ataca por comandos. Aceptación: partida completa contra la IA sin errores en 20 minutos simulados.

## M3: multijugador lockstep

21. Lockstep en red local con ENet y input delay de 3 ticks. Aceptación: dos instancias en la misma red terminan una partida con hashes iguales.
22. Relay en Go con salas por código de 6 caracteres. Aceptación: partida entre dos redes distintas vía relay.
23. Lobby con chequeo de versión y hash de datos. Aceptación: un cliente con datos distintos no puede partir.
24. Desync: reporte de hash, guardado de replay y pausa por desconexión. Aceptación: forzar un desync lo detecta y deja el replay guardado.
25. Exportaciones Android, Windows y Linux desde CI. Aceptación: los tres artefactos se generan en cada release.

## M4: Android y pulido

26. Controles táctiles completos según el GDD. Aceptación: partida completa jugable solo con toques en un teléfono gama media.
27. Optimización: MultiMesh, atlas de texturas y presupuesto de draw calls. Aceptación: 30 fps estables con 200 unidades en gama media.
28. Audio: música, ambiente y confirmaciones de orden. Aceptación: cada orden importante tiene respuesta sonora.
29. Tutorial mínimo dentro de la primera partida. Aceptación: un jugador nuevo recolecta, construye y avanza de edad sin ayuda externa.
30. Playtest cerrado y ajuste de balance con datos de partidas. Aceptación: informe con duración media, edad de avance, uso de poderes y comprensión del ayni. Si los jugadores no entienden el ayni tras dos partidas, se corta la mecánica.

## Fuera de alcance hasta terminar M4

Otros panteones, campaña, ranked, cuentas, murallas, reliquias, maravilla, editor de mapas y partidas de más de 2 jugadores.
