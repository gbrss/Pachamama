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
