# Mapa MVP: Valle Andino

Especificación jugable del único mapa del MVP. Los datos máquina están en `data/mapa_valle_andino.json`; si este documento y el JSON difieren, manda el JSON y se corrige el documento en el mismo commit.

![Diagrama del Valle Andino](mapa-valle-andino.png)

## Geometría

- Tamaño: 192 por 192 metros, grilla de 1 metro. Origen en la esquina suroeste, `x` al este, `y` al norte.
- Simetría **rotacional de 180 grados**: todo lo del jugador 1 en `(x, y)` existe para el jugador 2 en `(192 - x, 192 - y)`. Nada de simetría espejo, porque el río diagonal la rompería.
- Bases en esquinas opuestas: Centro del Ayllu del jugador 1 en (36, 36) y del jugador 2 en (156, 156). Distancia entre centros: 170 metros. Un lancero tarda unos 40 segundos en cruzar de base a base; un chasqui, unos 26.
- La altura del terreno es decorativa en el MVP: no afecta alcance, visión ni velocidad. Los andenes visuales de las esquinas no bloquean.

## El río y las tres rutas

El río corre por la diagonal `x + y = 192`, con 8 metros de ancho, y bloquea el movimiento. Una celda está bloqueada si su centro está a menos de 4 metros de la línea, salvo en tres excepciones que son las tres rutas de ataque:

1. **La isla central**: círculo de 14 metros de radio en (96, 96) que conecta ambas orillas. Ahí está la huaca neutral. Es la ruta corta y la que se pelea.
2. **Puente noroeste**: círculo de 9 metros en (64, 128).
3. **Puente sureste**: círculo de 9 metros en (128, 64).

Los puentes son cuellos de botella defendibles con una atalaya; la isla es abierta y premia al que controla el centro. No hay unidades navales ni se puede construir sobre el río ni sobre los puentes.

## Recursos

Cantidades por nodo: arbusto de papas 125 de comida, árbol de queuña 100 de madera, veta 200 de oro. Totales del mapa: 4000 de comida en papas, 8400 de madera, 4800 de oro. La comida de largo plazo sale de los andenes; el oro es el recurso que se agota y obliga a expandirse.

Por jugador, en su mitad:

- **Inicio**: 10 arbustos de papas (1250), 18 árboles (1800) y 4 vetas (800), todo a menos de 25 metros del Centro del Ayllu.
- **Expansión de flanco**: 6 arbustos, 24 árboles y 5 vetas en el flanco de su lado del río (noroeste para el jugador 1, sureste para el jugador 2). Queda lejos de la base y cerca de un puente: es la expansión que el rival puede raidear cruzando.
- **Oro riesgoso central**: 3 vetas a cada lado de la isla, a unos 11 metros de la huaca neutral. Minarlo es declarar que controlas el centro.

Los nodos de cada cluster se ubican de forma determinista desde el centro y el radio del JSON, con semilla fija del mapa, no con la semilla de la partida. El mismo mapa es idéntico en todas las partidas.

## Huaca neutral y captura

- Está en el centro de la isla, huella de 3 por 3 celdas, **indestructible** en el MVP y no entrena nada.
- Captura por presencia: unidades dentro de 12 metros. Cada unidad suma 1 punto de progreso por segundo, hasta 3 unidades contando por jugador. El progreso va de -100 a 100 con signo según el jugador.
- Si hay unidades de ambos dentro del radio, el progreso se congela. Sin presencia de nadie, el progreso se mantiene, no decae.
- Al llegar a 100 o -100 cambia el dueño. Para robársela hay que bajar el progreso a 0 y subirlo al otro lado: con 3 unidades toma unos 67 segundos darla vuelta completa, 33 si estaba neutral.
- El dueño recibe +1 de favor cada 5 segundos y +1 de ayni cada 10 segundos. Es comparable a tener un aldeano ofrendando, pero sin costo de comida: por eso se pelea.
- Los edificios no capturan. Un aldeano sí cuenta, pero es comida para el rival.

## Distancias de referencia

| Trayecto | Distancia | Chasqui | Lancero | Aldeano |
| --- | --- | --- | --- | --- |
| Base a huaca neutral | 85 m | 13 s | 20 s | 22 s |
| Base a base | 170 m | 26 s | 40 s | 45 s |
| Base a puente cercano | 96 m | 15 s | 23 s | 25 s |
| Base a expansión de flanco | 83 m | 13 s | 20 s | 22 s |

## Qué se revisa en playtest

- Si nadie pelea la isla antes del minuto 8, el favor de la huaca neutral es poco o el oro central no tienta.
- Si todas las partidas se deciden en la isla y los puentes no se usan, los puentes están muy lejos o la isla es muy ancha.
- Si el oro inicial alcanza para toda la partida sin expandirse, sobra oro inicial o falta costo en oro de las unidades.
