# Informe de balance previo a M0

Análisis hecho antes de escribir código, con los números de los JSON y simulaciones gruesas de economía. No reemplaza el playtest: sirve para no implementar reglas que ya se sabe que rompen el ritmo buscado. Recalculable con `tools/balance_check.py`.

## Hallazgo principal: el rush de la Edad Arcaica

Con el Cuartel disponible en la Edad Arcaica, la apertura óptima era construirlo al segundo 5, terminarlo al 45, entrenar lanceros de 12 segundos y llegar a la base rival cerca del minuto 2. Eso contradice la meta de primer combate entre el minuto 6 y 8 y el pilar de decisiones sobre APM, sobre todo para el jugador de celular.

Corrección aplicada: Cuartel, lancero, hondero, boleador, champi y atalaya pasan a la Edad Clásica. La Arcaica queda para economía, chasqui y Huaca, y avanzar de edad exige la Huaca. Con eso, la primera unidad militar existe recién después de avanzar, construir el Cuartel y entrenar: el primer combate cae naturalmente entre el minuto 6 y 8.

## Ritmo de avance de edad

Simulación gruesa de apertura con tasas efectivas que incluyen viaje a depositar, Huaca al inicio, entrenamiento continuo de aldeanos y ahorro para la edad:

| Estrategia | Inicia avance | Edad Clásica |
| --- | --- | --- |
| Base, 16 aldeanos, ahorra desde 2:30 | 3:02 | 4:02 |
| Edad rápida, 12 aldeanos | 2:24 | 3:24 |
| Boom, 20 aldeanos | 3:25 | 4:25 |
| Con 2 andenes | 3:01 | 4:01 |
| Ofrendando con 1 aldeano desde la Huaca | 4:46 | 5:46 |

Lectura: la meta de Clásica entre el minuto 4 y 6 se cumple con juego normal, y apurarla a 3:24 cuesta economía. Ofrendar temprano retrasa mucho la edad con los números antiguos de ofrenda, lo que llevó al ajuste siguiente.

## Ofrenda y favor: ajuste aplicado

Con el diseño anterior, un aldeano ofrendando consumía 25 de comida cada 10 segundos y entregaba 5 de favor: 30 de favor por minuto, sin tope de acumulación. En 8 minutos eso son cerca de 200 de favor guardado, cuando un poder cuesta 15 o 20 y un amaru 20. El favor dejaba de ser una decisión.

Ajuste: ciclo de 10 de comida por aldeano, favor por aldeano 2, 2, 1, 1, máximo 4 ofrendantes por Huaca y tope de favor acumulado de 100. Un aldeano da 12 de favor por minuto, lo mismo que controlar la huaca neutral, pero pagando comida y un trabajador. Cuatro dan 36 por minuto pagando 240 de comida por minuto. El ayni sube 2 por ciclo completado con un máximo de una subida cada 10 segundos por jugador, para que varias huacas o varios aldeanos no disparen Tierra generosa en un minuto: con ofrenda continua, Tierra atenta llega cerca de los 2 minutos de ofrendar y Tierra generosa cerca de los 5.

## Andén contra papas silvestres

El andén rendía 0.8 por segundo sin viaje, contra papas a 0.9 nominales pero cerca de 0.65 efectivas con viaje a depositar. O sea, el andén era mejor que la comida natural en casi todos los casos, además de infinito y seguro. Ajuste: andén a 0.65 por segundo. Con Tierra atenta sube a 0.715 y con Tierra generosa a 0.78, recién ahí compite con las papas bien ubicadas. La reciprocidad se nota en la economía, que es la idea.

## Duelos y contraunidades

Tiempo para matar en duelo 1 contra 1, con bonus y armadura aplicados, sin contar alcance ni velocidad:

| Atacante | Defensor | Daño por golpe | Golpes | Tiempo |
| --- | --- | --- | --- | --- |
| Lancero | Boleador | 17 | 5 | 4.0 s |
| Boleador | Lancero | 5 | 22 | 25.2 s |
| Boleador | Hondero | 12 | 7 | 7.2 s |
| Hondero | Boleador | 6 | 15 | 16.8 s |
| Hondero | Lancero | 9 | 13 | 14.4 s |
| Lancero | Hondero | 9 | 9 | 8.0 s |
| Hondero | Champi | 8 | 20 | 22.8 s |
| Champi | Lancero | 10 | 11 | 12.0 s |
| Paqo | Amaru | 27 | 16 | 15.0 s |
| Amaru | Paqo | 15 | 15 | 22.4 s |
| Amaru | Lancero | 16 | 7 | 9.6 s |
| Lancero | Amaru | 12 | 35 | 34.0 s |

Lectura: el triángulo funciona en papel. El lancero mata al boleador en 4 segundos si lo alcanza, pero el boleador es más rápido y ralentiza, así que el duelo real es de posicionamiento. El hondero gana al lancero solo si usa su alcance de 14 metros, porque en tiempo de muerte están parejos. El paqo mata al amaru antes de que el amaru lo mate a él, como debe ser, pero tarda 15 segundos: un amaru bien protegido igual hace daño en área mientras tanto.

Riesgos a mirar en playtest: el boleador puede kitear lanceros para siempre con ralentización de 2 segundos y cooldown de 1.2; si pasa, la ralentización baja a 1.5 segundos o el lancero gana velocidad. El champi con armadura 20 y 160 de vida es muy duro contra honderos pese al bonus; si domina, su armadura baja a 15.

## Huecos que estaban sin definir y quedaron cerrados

- Tiempos de entrenamiento y construcción de todo. Sin esto, ningún ritmo se puede simular.
- Armadura por unidad y edificio, y fórmula de daño con orden de aplicación y redondeo.
- Velocidad de proyectiles y qué pasa si el objetivo muere antes del impacto.
- Cura del paqo: cantidad, radio, a quién y cada cuánto. Costo creciente al reentrenarlo.
- El amaru no vuela en la simulación. Si volara, habría que definir quién le pega, cómo cruza el río y cómo lo bloquean los edificios: tres sistemas nuevos para una unidad.
- Captura de la huaca neutral: radio, velocidad, qué pasa si hay ambos, cuánto toma darla vuelta.
- Cancelaciones y reembolsos, cola máxima, población reservada al encolar, topes de aldeanos y chasquis.
- Reparación de edificios, con costo.
- Qué pasa si no hay comida para un ciclo de ofrenda: no se cobra nada y los aldeanos esperan.
- Pasiva de Apu aplicada a edificios existentes: sube la vida máxima y la vida actual sube en la misma cantidad, sin pasar el nuevo máximo.

## Qué medir en el primer playtest

Duración de partida, minuto de Edad Clásica de cada jugador, minuto del primer combate, tiempo de control de la huaca neutral, favor ganado por ofrenda contra favor ganado por la huaca, tiempo en cada nivel de ayni, poderes usados y si el primer uso gratis se usó o se guardó. Si el ayni no se entiende tras dos partidas, se corta según el criterio del GDD.

## Playtest cerrado (tarea 30 del M4, cierra el MVP)

No hay jugadores humanos disponibles en este entorno, así que "playtest cerrado" acá significa partidas automatizadas de `IaSimple` (tarea 20) contra sí misma: `game/tests/playtest_simulado.gd` (no corre con `tools/run_tests.sh`, es un informe, no una aceptación). Se corrieron 3 partidas de hasta 15 minutos simulados cada una (semillas 1000-1002), ambos jugadores con IA.

```
partida 1: duro 15.0 minutos (13500 ticks), sin ganador al limite de 15 minutos
partida 2: duro 15.0 minutos (13500 ticks), sin ganador al limite de 15 minutos
partida 3: duro 15.0 minutos (13500 ticks), sin ganador al limite de 15 minutos

Duracion media: 15.0 minutos
Edad Clasica: NINGUN jugador la alcanzo en ninguna partida
Partidas sin ganador al limite de 15 minutos: 3 de 3
Poderes usados (CAST_POWER): 0
```

### Lo que se pudo medir

- **Duración**: las 3 partidas llegaron al límite de 15 minutos sin que ningún Centro del Ayllu cayera. No es necesariamente malo (un MVP sin rush agresivo de la IA), pero tampoco confirma el ritmo de partida que busca el GDD; hace falta una corrida más larga (o una IA más agresiva) antes de sacar conclusiones de balance de combate.
- **Edad de avance**: **ningún jugador llegó a la Edad Clásica en ninguna de las 3 partidas**, pese a que `docs/BALANCE_MVP.md`/`economia_mvp.json` fijan el costo en 400 de comida y `game/tests/test_ia_simple.gd` (tarea 20) ya corre 20 minutos de IA "sin errores" contra un rival quieto. La diferencia es jugar contra OTRA IA en vez de contra el "rival quieto": probablemente la presión económica/militar mutua hace que `IaSimple._avanzar_edad()` nunca junte los 400 de comida libres, o hay una condición de esa función que no se cumple en este escenario. **Hallazgo nuevo de esta tarea, no investigado a fondo** (se sale del alcance de "informe de playtest"): queda anotado para una tarea de ajuste de IA/balance, no se intenta arreglar a ciegas acá.
- **Poderes usados**: siempre 0. `IaSimple` nunca manda `CAST_POWER` (no está en su lógica, ver `game/sim/ia_simple.gd`), y `CAST_POWER` tampoco hace nada todavía del lado de `GestorPartida` (se valida pero no tiene efecto, ver comentario en `escena_partida.gd`). Esta métrica no va a decir nada hasta que exista el efecto real del poder y una IA (o un humano) que lo use.

### Lo que NO se pudo medir, y por qué

- **Tiempo de control de la huaca neutral**: no medible. `SistemaHuacaNeutral` (`game/sim/sistema_huaca_neutral.gd`, tarea 12 del M1) existe completo y tiene sus propios tests aislados (`game/tests/test_ofrenda_ayni_huaca.gd`), pero **`GestorPartida.avanzar_tick()` nunca lo llama**: no hay ningún paso en el bucle de simulación que cuente unidades cerca de la huaca neutral ni que avance su progreso de captura. En una partida real, la huaca neutral se queda "sin dueño" para siempre. Esto es un hueco de integración de una tarea anterior (M1), encontrado al intentar medir esta métrica, no algo de esta tarea: se deja anotado y sin tocar (arreglarlo a ciegas dentro de "tarea 30: playtest" se saldría de su alcance y tocaría el hash de estado sin la revisión que merece), pero bloquea cualquier playtest real de esta mecánica hasta que se resuelva.
- **Comprensión del ayni**: no medible por simulación bajo ningún diseño razonable: es una pregunta sobre qué entiende una persona, no sobre el estado del juego. No hay jugadores humanos en este entorno para hacer ese playtest.

### Seguimiento: la huaca neutral y el avance de edad contra otra IA ya estan resueltos (docs/DECISIONES.md D41, D43)

Los dos huecos de arriba ("tiempo de control de la huaca neutral" y "ningún jugador llegó a la Edad Clásica") se investigaron y se cerraron en una tarea posterior:

- `SistemaHuacaNeutral` ya esta conectado a `GestorPartida.avanzar_tick()` (D41): la huaca neutral cambia de dueño y reparte favor/ayni en una partida real. Medible desde ahora.
- La causa real de que ninguna IA llegara nunca a la Edad Clásica contra otra IA (D43) no era la presión económica/militar mutua como se sospechaba arriba, sino dos bugs independientes: `poblar_recursos_del_mapa()` creaba un solo nodo de recursos por cluster del mapa en vez de los varios que `docs/MAPA_VALLE_ANDINO.md` describe (el mapa real tenía 16 nodos en vez de ~140, y con dos economías activas se agotaba en minutos), e `IaSimple` ofrendaba comida sin límite, compitiendo para siempre con ahorrar los 400 necesarios. Arreglados ambos, `game/tests/test_ia_vs_ia.gd` confirma que las dos IA llegan a la Edad Clásica (o ganan antes) en una partida de hasta 30 minutos simulados.
- `CAST_POWER` ya tiene efecto real (D42): Inti, Apu y Chaska funcionan, aunque `IaSimple` todavía no los usa (sigue en su lógica, no está en el alcance de D43).

### Decisión sobre el criterio de corte del ayni

La aceptación de la tarea dice: "si los jugadores no entienden el ayni tras dos partidas, se corta la mecánica". Sin datos de comprensión humana, cortar la mecánica sería una decisión arbitraria (no hay evidencia de que no se entienda) y mantenerla también lo es en sentido estricto (no hay evidencia de que sí se entienda). Se elige **no cortarla**: cortar un pilar central del juego (`CLAUDE.md`: "mecánica propia: el ayni") sin ninguna señal real sería el error más costoso de revertir. La mecánica queda como está, pendiente de un playtest humano real antes de decidir.
