# Balance inicial del MVP

Números de partida para playtest, no verdades. Todo vive en `game/data/` y se ajusta desde ahí.

## Inicio de partida

- Recursos: 250 comida, 250 madera, 100 oro, 0 favor.
- Unidades: 3 aldeanos y 1 chasqui junto al Centro del Ayllu.
- Población: 15 inicial, máximo 100.
- Metas de ritmo: Edad Clásica entre el minuto 4 y 6, primer combate entre el 6 y 8, fin de partida entre el 15 y 20.

## Economía

- Aldeano: 50 comida, 12 segundos de entrenamiento.
- Capacidad de carga: 10. Recolección por segundo: comida 0.9, madera 0.8, oro 0.7, convertidos a enteros en la simulación como milésimas por tick.
- Andén: 60 madera, un aldeano, comida infinita a 0.8 por segundo.
- Ofrenda: ciclo de 10 segundos consume 25 comida. Favor por ciclo según aldeanos ofrendando a la vez: el primero 5, segundo 4, tercero 3, cuarto 2, desde el quinto 1.
- Huaca neutral central: +1 favor cada 5 segundos a quien la controle.
- Ayni: +2 por ciclo de ofrenda, +1 cada 10 segundos con la huaca neutral, -5 al usar un poder ofensivo, entre 0 y 100. Sin penalización por recolectar.
- Avance a Edad Clásica: 400 comida, 60 segundos, requiere Cuartel o Huaca.

## Unidades

| Unidad | Costo | Vida | Daño | Alcance | Velocidad | Población |
| --- | --- | --- | --- | --- | --- | --- |
| Aldeano | 50 comida | 65 | 5 | cuerpo a cuerpo | 3.8 m/s | 1 |
| Chasqui | 60 comida | 70 | 4 | cuerpo a cuerpo | 6.5 m/s | 1 |
| Lancero | 60 comida, 20 oro | 110 | 9 | cuerpo a cuerpo | 4.2 m/s | 1 |
| Hondero | 50 comida, 40 madera | 75 | 7 | 14 m | 4.0 m/s | 1 |
| Boleador | 70 comida, 30 oro | 85 | 6 y ralentiza | 8 m | 5.6 m/s | 1 |
| Champi | 80 comida, 40 oro | 160 | 12 | cuerpo a cuerpo | 3.6 m/s | 2 |
| Paqo | 150 comida, 50 oro, 10 favor | 220 | 10, triple a míticas | cuerpo a cuerpo | 4.4 m/s | 2 |
| Amaru | 200 comida, 20 favor | 420 | 18 en área | 10 m | 3.8 m/s | 3 |

## Edificios

| Edificio | Costo | Vida | Función |
| --- | --- | --- | --- |
| Centro del Ayllu | no se construye en el MVP | 1800 | aldeanos, chasquis, depósito, +15 población |
| Wasi | 50 madera | 350 | +10 población |
| Colca | 75 madera | 500 | depósito de recursos |
| Andén | 60 madera | 250 | comida infinita |
| Cuartel | 150 madera | 900 | infantería y boleadores |
| Huaca | 200 madera, 50 oro | 800 | ofrendas, paqo y amaru |
| Atalaya | 100 madera, 50 oro | 600 | torre, daño 8, alcance 16 m |

## Poderes

- Luz del Amanecer (Inti): 15 favor, cooldown 180 segundos, revela el mapa 5 segundos y cura 30 a aliados.
- Temblor del Apu: 20 favor, cooldown 240 segundos, área de 8 m, ralentiza 40 por ciento por 4 segundos y 100 de daño a edificios.
- Camino de Estrellas (Chaska): 15 favor, cooldown 180 segundos, +25 por ciento velocidad y +4 m visión por 12 segundos.

## Contraunidades

Multiplicadores de daño: lancero x2 contra boleador, boleador x2 contra hondero, hondero x1.5 contra lancero y champi, champi x2 contra edificios, paqo x3 contra míticas, amaru x1.5 contra grupos de infantería por su área. Todo lo demás x1.
