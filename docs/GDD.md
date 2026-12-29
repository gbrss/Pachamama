# GDD: PACHAMAMA

## Premisa

Las huacas del mundo han despertado. Cada pueblo busca el favor de sus dioses para dominarlas, pero la tierra lleva la cuenta: quien extrae sin devolver, paga. La Pachamama no pelea por nadie. Observa, y responde según el ayni de cada jugador.

## Pilares

1. Mitología jugable: edades, dioses menores, héroes, míticas y poderes.
2. Decisiones sobre APM: población máxima 100, partidas de 12 a 20 minutos.
3. Crossplay justo entre celular y PC.
4. Open source y moddeable desde los datos.

## Bucle principal

Recolectar, construir la Huaca y ofrendar, avanzar de edad eligiendo dios menor, recién ahí levantar el Cuartel y componer un ejército con contraunidades, disputar la huaca neutral del centro, usar el poder divino en el momento clave y destruir el Centro del Ayllu rival.

## Recursos

- **Comida**: papas, maíz y quinua. Aldeanos, avance de edad y ofrendas.
- **Madera**: bosques de queuña. Edificios y honderos.
- **Oro**: vetas en los cerros. Unidades militares y mejoras. Es el recurso finito que obliga a expandirse.
- **Favor**: se gana con ofrendas en la Huaca y controlando la huaca neutral. Paga héroes, míticas y poderes. Máximo acumulado: 100.

La población se amplía con casas Wasi hasta un máximo de 100. Tope de aldeanos: 35. Tope de chasquis: 3.

## El ayni: mecánica central

Cada jugador tiene un medidor de ayni de 0 a 100.

- Sube 2 puntos por ciclo de ofrenda completado en una Huaca propia, con un máximo de una subida cada 10 segundos por jugador aunque tenga varias huacas. Sube 1 punto cada 10 segundos controlando la huaca neutral.
- No baja por recolectar recursos normales: jugar la economía no se castiga.
- Baja 5 puntos al usar un poder ofensivo. La tierra no aprueba que la usen como arma gratis.
- Niveles: Tierra dormida (0 a 24, sin efecto), Tierra atenta (25 a 59, andenes +10 por ciento), Tierra generosa (60 a 100, andenes +20 por ciento y poderes cuestan 20 por ciento menos favor).
- En pantalla se muestra como tres estados con ícono propio, nunca como un número escondido en un tooltip.

El ayni crea la tensión propia del juego: ofrendar comida compite con producir aldeanos y avanzar de edad, y usar el poder ofensivo tiene un costo de reciprocidad. Es una mecánica experimental del MVP con criterio de corte definido: si en playtest los jugadores no la entienden después de dos partidas, se elimina y las ofrendas quedan solo como fuente de favor.

## Edades y dioses

Cuatro edades en el juego completo: Arcaica, Clásica, Heroica y Mítica. El MVP llega hasta la Clásica.

La Edad Arcaica es de economía y ofrendas: aldeanos, chasquis, Wasi, Colca, Andén y Huaca. **No hay unidades militares ni Cuartel hasta la Edad Clásica.** Esto es deliberado: sin esta regla, el primer ataque llega cerca del minuto 2 y el juego se vuelve un rush, contra el pilar de decisiones sobre APM.

Avanzar a la Edad Clásica cuesta 400 de comida, toma 60 segundos, requiere una Huaca propia terminada y se investiga en el Centro del Ayllu, que no entrena mientras tanto. Al iniciar el avance se elige uno de dos dioses menores; la elección es irreversible y la pasiva y el poder se activan al completar la edad. Si se cancela el avance, se devuelve la mitad de la comida y la elección no queda hecha.

Cada dios menor entrega un poder divino y una bonificación pasiva. Los poderes no son de un solo uso: cuestan favor y tienen cooldown, para que el momento de uso sea una decisión repetida y no un botón que se guarda toda la partida. El primer uso de cada poder recién desbloqueado es gratis, para estrenarlo sin miedo y aprender qué hace. En la Edad Mítica, fuera del MVP, cada panteón tendrá además un poder mayor de un solo uso por partida.

## Panteón MVP: Andinos

Dios mayor del MVP: **Inti**, el sol. Poder mayor **Luz del Amanecer**: revela el mapa por 5 segundos y cura 30 puntos de vida a las unidades aliadas, no a los edificios. Cuesta 15 de favor, cooldown 180 segundos. Está disponible desde la Edad Arcaica.

Elección al avanzar a la Edad Clásica:

- **Apu**, espíritu de la montaña. Poder **Temblor del Apu**: en un radio de 6 metros, enemigos ralentizados 40 por ciento por 4 segundos y edificios reciben 100 de daño. No daña unidades. Es el poder ofensivo del MVP: usarlo baja el ayni en 5. Pasiva: edificios +15 por ciento de vida máxima.
- **Chaska**, la estrella. Poder **Camino de Estrellas**: unidades aliadas +25 por ciento de velocidad y +4 metros de visión por 12 segundos. Pasiva: chasquis y boleadores +10 por ciento de velocidad.

La Pachamama no es diosa mayor elegible: ningún jugador la posee.

### Unidades

- **Aldeano** (Arcaica): recolecta, construye, repara y ofrenda.
- **Chasqui** (Arcaica): explorador rápido de gran visión, débil en combate. Históricamente, mensajero del sistema de caminos.
- **Lancero** (Clásica): infantería de lanza. Fuerte contra boleadores y, en menor medida, contra míticas.
- **Hondero** (Clásica): huaraca, honda andina de largo alcance. Fuerte contra infantería.
- **Boleador** (Clásica): rápido, alcance corto, sus boleadoras ralentizan. Fuerte contra honderos.
- **Champi** (Clásica): infantería pesada con maza de cabeza estrellada. Fuerte contra edificios, lento.
- **Paqo** (Clásica): héroe único, especialista ritual. Daño triple contra míticas y cura al aliado más herido cercano. Se reentrena si muere, con costo creciente por cada muerte.
- **Amaru** (Clásica): unidad mítica, serpiente alada del agua. Ataque a distancia de área pequeña, débil contra héroes. En la simulación no vuela: flota bajo, ocupa su celda, cruza el río solo por los puentes y la isla, y el cuerpo a cuerpo puede pegarle. El vuelo es solo visual.

Triángulo de contraunidades: lancero vence a boleador, boleador vence a hondero, hondero vence a lancero y champi. El héroe vence a la mítica y la mítica vence a grupos de infantería.

### Edificios

- **Centro del Ayllu**: centro urbano. Entrena aldeanos y chasquis, punto de depósito, +15 de población, investiga el avance de edad. No se construye en el MVP.
- **Wasi** (Arcaica): casa, +10 de población.
- **Colca** (Arcaica): almacén y punto de depósito cercano a los recursos.
- **Andén** (Arcaica): terraza de cultivo, fuente infinita de comida para un aldeano. Rinde menos que las papas silvestres, pero es seguro y no se agota.
- **Huaca** (Arcaica): ofrendas para ganar favor y ayni, entrena paqo y amaru en la Edad Clásica, requisito para avanzar de edad.
- **Cuartel** (Clásica): lanceros, honderos, boleadores y champis.
- **Atalaya** (Clásica): torre defensiva con alcance mínimo: no puede disparar a lo que tiene encima.

### Favor andino

Los aldeanos ofrendan en la Huaca, hasta 4 por huaca. Cada ciclo de 10 segundos consume 10 de comida por aldeano ofrendando y entrega favor con rendimiento decreciente: el primer aldeano aporta 2, el segundo 2, el tercero 1 y el cuarto 1. Si no hay comida para el ciclo completo, el ciclo no se cobra ni entrega nada y los aldeanos quedan asignados esperando. Controlar la huaca neutral del centro entrega favor continuo y obliga a pelear por el centro.

## Mapa MVP: Valle Andino

Mapa simétrico rotacional para 2 jugadores, 192 por 192 metros. Centros del Ayllu en esquinas opuestas, río diagonal que bloquea el movimiento, isla central con la huaca neutral capturable, dos puentes de flanco, bosques y vetas en los flancos, papas cerca de cada base y oro riesgoso junto a la isla. Especificación completa en `docs/MAPA_VALLE_ANDINO.md`.

Victoria: destruir el Centro del Ayllu rival. Derrota también por rendición. Sin maravilla ni reliquias en el MVP.

## Controles

En PC: clic izquierdo selecciona, arrastre selecciona grupo, clic derecho ordena, hotkeys de producción y grupos de control 1 a 4, borde de pantalla y WASD mueven la cámara, rueda hace zoom.

En Android: toque selecciona, arrastre con un dedo dibuja caja de selección, toque en el suelo ordena mover, toque en enemigo ordena atacar, botones grandes de grupos de control, botón de ataque en movimiento, menú radial de construcción, pellizco para zoom y arrastre con dos dedos para cámara. La cámara no rota: el norte es fijo en ambas plataformas para que el minimapa signifique lo mismo.

Toda orden de interfaz se traduce a los mismos comandos de simulación en ambas plataformas.

## Dirección de arte

Low poly estilizado, siluetas legibles a distancia de RTS, colores de equipo saturados en ropa y estandartes. Paleta andina: ocre, terracota, verde andén, turquesa y dorado Inti. Patrones geométricos originales inspirados en textiles, sin copiar diseños ceremoniales. Cámara a 50 grados con zoom limitado.

## Panteones futuros

- **Griegos**: favor rezando en templos. Infantería y héroes fuertes.
- **Nórdicos**: favor combatiendo. Infantería que construye.
- **Egipcios**: favor con monumentos. Edificios baratos, oro central.
- Cada panteón nuevo exige investigación cultural y revisión de los términos usados, igual que el andino.

## Fuera del MVP

Campaña, otros panteones, partidas de más de 2 jugadores, ranked, maravilla, reliquias, murallas, unidades navales, editor de mapas y mods en línea. El formato de datos sí nace moddeable.

## Glosario y respeto cultural

La Pachamama es parte de una espiritualidad andina viva, no solo mitología antigua. Reglas del proyecto: no es personaje jugable ni mascota, no hay sacrificios humanos como mecánica, los términos quechuas y aymaras se escriben correctamente y se explica su significado, y antes de publicar se busca revisión de personas conocedoras de la cultura andina. El juego es una obra de ficción inspirada en estas tradiciones y así debe declararse.

Términos usados, con la ortografía que usa el juego y variantes conocidas. Esta tabla es un punto de partida para la revisión cultural, no una validación:

| Término en el juego | Variante | Significado |
| --- | --- | --- |
| Pachamama | Pacha Mama | La tierra, madre y sistema de reciprocidad |
| Ayni | ayni | Reciprocidad: dar antes de recibir, ayuda mutua |
| Ayllu | ayllu | Comunidad, unidad social de parentesco |
| Wasi | wasi | Casa |
| Colca | qullqa, qolca | Depósito o almacén estatal andino |
| Huaca | wak'a, waka | Lugar u objeto sagrado |
| Paqo | paq'o, p'aqo | Especialista ritual, quien hace ofrendas y cura |
| Chasqui | chaski | Mensajero corredor del sistema de caminos |
| Apu | apu | Espíritu o señor de la montaña |
| Chaska | Ch'aska | La estrella más brillante, Venus |
| Inti | inti | El sol |
| Amaru | amaru | Serpiente mítica asociada al agua |
| Champi | champi | Maza de cabeza estrellada |
| Huaraca | warak'a | Honda andina |
| Queuña | qiwuña | Árbol altoandino |
