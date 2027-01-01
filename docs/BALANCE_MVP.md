# Balance inicial del MVP

Números de partida para playtest, no verdades. Todo vive en los JSON de datos y se ajusta desde ahí. El análisis que respalda estos números está en `docs/INFORME_BALANCE.md` y se puede recalcular con `tools/balance_check.py`.

## Inicio de partida

- Recursos: 250 comida, 250 madera, 100 oro, 0 favor. Favor máximo acumulado: 100.
- Unidades: 3 aldeanos y 1 chasqui junto al Centro del Ayllu.
- Población: 15 inicial, máximo 100. Tope de aldeanos 35, tope de chasquis 3.
- Metas de ritmo: Edad Clásica completada entre el minuto 4 y 6, primer combate entre el 6 y 8, fin de partida entre el 15 y 20.

## Economía

- Aldeano: 50 comida, 12 segundos de entrenamiento. Chasqui: 60 comida, 10 segundos.
- Capacidad de carga: 10. Recolección por segundo: comida 0.9, madera 0.8, oro 0.7. En la simulación son milésimas por segundo: 900, 800 y 700. El ingreso real es menor por el viaje a depositar.
- Andén: 60 madera, un aldeano, comida infinita a 0.65 por segundo sin viaje. Rinde menos que las papas con depósito cercano y más que las papas lejanas: es la opción segura, no la óptima.
- Ofrenda: hasta 4 aldeanos por Huaca. Ciclo de 10 segundos consume 10 de comida por aldeano. Favor por ciclo según aldeanos ofrendando: primero 2, segundo 2, tercero 1, cuarto 1. Con un aldeano son 12 de favor por minuto; con cuatro, 36.
- Huaca neutral central: +1 favor cada 5 segundos y +1 ayni cada 10 segundos a quien la controle. Captura por presencia, ver `docs/MAPA_VALLE_ANDINO.md`.
- Ayni: +2 por ciclo de ofrenda completado, máximo una subida cada 10 segundos por jugador, +1 cada 10 segundos con la huaca neutral, -5 al usar un poder ofensivo, entre 0 y 100. Sin penalización por recolectar y sin decaimiento en el MVP.
- Avance a Edad Clásica: 400 comida, 60 segundos, requiere Huaca propia terminada, se investiga en el Centro del Ayllu y bloquea su entrenamiento. La elección de dios menor se hace al iniciar.

## Construcción y producción

Tiempos de construcción con un aldeano: Wasi 20 s, Colca 20 s, Andén 25 s, Huaca 45 s, Cuartel 40 s, Atalaya 30 s. Cada aldeano adicional construyendo suma 50 por ciento de velocidad, hasta 250 por ciento con cuatro.

Reparación: 5 de vida por segundo por aldeano, cuesta 1 de madera cada 10 de vida reparada.

Cola de entrenamiento: máximo 5 por edificio. El costo y la población se reservan al encolar. Cancelar lo no iniciado devuelve todo; cancelar lo que está en curso devuelve la mitad, redondeando hacia abajo.

## Unidades

| Unidad | Edad | Costo | Vida | Daño | Alcance | Velocidad | Pob. | Entrena |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Aldeano | Arcaica | 50 comida | 65 | 5 | cuerpo a cuerpo | 3.8 m/s | 1 | 12 s |
| Chasqui | Arcaica | 60 comida | 70 | 4 | cuerpo a cuerpo | 6.5 m/s | 1 | 10 s |
| Lancero | Clásica | 60 comida, 20 oro | 110 | 9 | cuerpo a cuerpo | 4.2 m/s | 1 | 12 s |
| Hondero | Clásica | 50 comida, 40 madera | 75 | 7 | 14 m | 4.0 m/s | 1 | 12 s |
| Boleador | Clásica | 70 comida, 30 oro | 85 | 6 y ralentiza | 8 m | 5.6 m/s | 1 | 14 s |
| Champi | Clásica | 80 comida, 40 oro | 160 | 12 | cuerpo a cuerpo | 3.6 m/s | 2 | 18 s |
| Paqo | Clásica | 150 comida, 50 oro, 10 favor | 220 | 10, triple a míticas | cuerpo a cuerpo | 4.4 m/s | 2 | 30 s |
| Amaru | Clásica | 200 comida, 20 favor | 420 | 18 en área | 10 m | 3.8 m/s | 3 | 40 s |

Armadura, como porcentaje de daño reducido: aldeano 0, chasqui 0, lancero 10, hondero 0, boleador 5, champi 20, paqo 15, amaru 10.

Paqo: cura 3 de vida cada segundo al aliado más herido a menos de 10 metros, sin curarse a sí mismo ni a edificios. Al reentrenarlo tras morir, cada muerte suma 50 comida, 25 oro y 5 favor al costo.

Amaru: área de 2.5 metros de radio al impactar. No vuela en la simulación.

Boleador: ralentiza 30 por ciento por 2 segundos. Las ralentizaciones no se acumulan; se refresca la duración y cuenta la más fuerte.

Proyectiles: hondero 25 m/s, boleador 22 m/s, amaru 18 m/s, atalaya 30 m/s. Persiguen a la entidad objetivo e impactan siempre si el objetivo sigue vivo al llegar; si murió antes, el proyectil desaparece sin daño.

## Edificios

| Edificio | Edad | Costo | Vida | Función |
| --- | --- | --- | --- | --- |
| Centro del Ayllu | Arcaica | no se construye en el MVP | 1800 | aldeanos, chasquis, depósito, +15 población, avance de edad |
| Wasi | Arcaica | 50 madera | 350 | +10 población |
| Colca | Arcaica | 75 madera | 500 | depósito de recursos |
| Andén | Arcaica | 60 madera | 250 | comida infinita para un aldeano |
| Huaca | Arcaica | 200 madera, 50 oro | 800 | ofrendas, paqo y amaru, requisito de avance |
| Cuartel | Clásica | 150 madera | 900 | lanceros, honderos, boleadores y champis |
| Atalaya | Clásica | 100 madera, 50 oro | 600 | torre, daño 8 cada 1.53 s, alcance 16 m, mínimo 3 m |

## Poderes

Conectados a la simulacion (`game/sim/gestor_partida.gd`, `_aplicar_cast_power`, que delega costo/cooldown/descuento a `SistemaPoderes`, tarea 13 del M1). Numeros en `game/data/poderes_mvp.json` (codigos 201 Luz del Amanecer, 202 Temblor del Apu, 203 Camino de Estrellas; cooldowns y duraciones en ticks, 15 por segundo) y pasivas en `game/data/economia_mvp.json` ("pasivas_dios_menor").

- Luz del Amanecer (Inti): 15 favor, cooldown 180 segundos, revela el mapa 5 segundos y cura 30 a unidades aliadas.
- Temblor del Apu: 20 favor, cooldown 240 segundos, radio 6 metros, ralentiza 40 por ciento por 4 segundos y 100 de daño a edificios. Ofensivo: baja el ayni en 5.
- Camino de Estrellas (Chaska): 15 favor, cooldown 180 segundos, +25 por ciento velocidad y +4 m visión por 12 segundos a unidades aliadas.

Primer uso de cada poder gratis. Con ayni en Tierra generosa, los costos bajan 20 por ciento: 15 pasa a 12 y 20 pasa a 16.

Pasivas: Apu, edificios +15 por ciento de vida máxima. Chaska, chasquis y boleadores +10 por ciento de velocidad.

## Contraunidades

Multiplicadores de daño total: lancero x2 contra boleador y x1.5 contra míticas, boleador x2 contra hondero, hondero x1.5 contra lancero y champi, champi x2 contra edificios, paqo x3 contra míticas, amaru hace daño en área contra grupos. Todo lo demás x1. La armadura se aplica después del multiplicador y el daño mínimo es 1.
