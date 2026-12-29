# GDD: PACHAMAMA

## Premisa

Las huacas del mundo han despertado. Cada pueblo busca el favor de sus dioses para dominarlas, pero la tierra lleva la cuenta: quien extrae sin devolver, paga. La Pachamama no pelea por nadie. Observa, y responde según el ayni de cada jugador.

## Pilares

1. Mitología jugable: edades, dioses menores, héroes, míticas y poderes.
2. Decisiones sobre APM: población máxima 100, partidas de 12 a 20 minutos.
3. Crossplay justo entre celular y PC.
4. Open source y moddeable desde los datos.

## Bucle principal

Recolectar, construir, avanzar de edad eligiendo dios menor, componer un ejército con contraunidades, disputar la huaca central, usar el poder divino en el momento clave y destruir el Centro del Ayllu rival.

## Recursos

- **Comida**: papas, maíz y quinua. Aldeanos, avance de edad y ofrendas.
- **Madera**: bosques de queuña. Edificios y honderos.
- **Oro**: vetas en los cerros. Unidades militares y mejoras.
- **Favor**: se gana con ofrendas en la Huaca y controlando la huaca neutral. Paga héroes, míticas y poderes.

La población se amplía con casas Wasi hasta un máximo de 100.

## El ayni: mecánica central

Cada jugador tiene un medidor de ayni de 0 a 100.

- Sube 2 puntos con cada ciclo de ofrenda en la Huaca y 1 punto cada 10 segundos controlando la huaca neutral.
- No baja por recolectar recursos normales: jugar la economía no se castiga.
- Baja 5 puntos al usar un poder ofensivo. La tierra no aprueba que la usen como arma gratis.
- Niveles: Tierra dormida (0 a 24, sin efecto), Tierra atenta (25 a 59, andenes +10 por ciento), Tierra generosa (60 a 100, andenes +20 por ciento y poderes cuestan 20 por ciento menos favor).
- En pantalla se muestra como tres estados con ícono propio, nunca como un número escondido en un tooltip.

El ayni crea la tensión propia del juego: ofrendar comida compite con producir aldeanos y avanzar de edad, y usar el poder ofensivo tiene un costo de reciprocidad. Es una mecánica experimental del MVP con criterio de corte definido: si en playtest los jugadores no la entienden después de dos partidas, se elimina y las ofrendas quedan solo como fuente de favor.

## Edades y dioses

Cuatro edades en el juego completo: Arcaica, Clásica, Heroica y Mítica. El MVP llega hasta la Clásica.

Al avanzar se elige uno de dos dioses menores. Cada elección entrega un poder divino, una bonificación pasiva y acceso a contenido distinto. Los poderes no son de un solo uso: cuestan favor y tienen cooldown, para que el momento de uso sea una decisión repetida y no un botón que se guarda toda la partida. El primer uso de cada poder recién desbloqueado es gratis, para estrenarlo sin miedo y aprender qué hace. En la Edad Mítica, fuera del MVP, cada panteón tendrá además un poder mayor de un solo uso por partida.

## Panteón MVP: Andinos

Dios mayor del MVP: **Inti**, el sol. Poder mayor **Luz del Amanecer**: revela el mapa por 5 segundos y cura 30 puntos de vida a las unidades aliadas. Cuesta 15 de favor, cooldown 180 segundos.

Elección al avanzar a la Edad Clásica:

- **Apu**, espíritu de la montaña. Poder **Temblor del Apu**: en un área de 8 metros, enemigos ralentizados 40 por ciento por 4 segundos y edificios reciben 100 de daño. Pasiva: edificios +15 por ciento de vida.
- **Chaska**, la estrella. Poder **Camino de Estrellas**: unidades aliadas +25 por ciento de velocidad y +4 metros de visión por 12 segundos. Pasiva: chasquis y boleadores +10 por ciento de velocidad.

La Pachamama no es diosa mayor elegible: ningún jugador la posee.

### Unidades

- **Aldeano**: recolecta, construye y ofrenda.
- **Chasqui**: explorador rápido de gran visión, débil en combate. Históricamente, mensajero del sistema de caminos.
- **Lancero**: infantería de lanza. Fuerte contra boleadores y míticas menores.
- **Hondero**: huaraca, honda andina de largo alcance. Fuerte contra infantería.
- **Boleador**: rápido, alcance corto, sus boleadoras ralentizan. Fuerte contra honderos.
- **Champi**: infantería pesada con maza de cabeza estrellada, Edad Clásica. Fuerte contra edificios, lento.
- **Paqo**: héroe único, especialista ritual. Daño triple contra míticas y cura aliados. Se reentrena si muere, con costo creciente.
- **Amaru**: unidad mítica, serpiente alada del agua. Ataque a distancia de área pequeña, débil contra héroes.

Triángulo de contraunidades: lancero vence a boleador, boleador vence a hondero, hondero vence a lancero y champi. El héroe vence a la mítica y la mítica vence a grupos de infantería.

### Edificios

- **Centro del Ayllu**: centro urbano. Entrena aldeanos y chasquis, punto de depósito, +15 de población.
- **Wasi**: casa, +10 de población.
- **Colca**: almacén y punto de depósito cercano a los recursos.
- **Andén**: terraza de cultivo, fuente infinita de comida para un aldeano.
- **Cuartel**: lanceros, honderos, boleadores y champis.
- **Huaca**: ofrendas para ganar favor, entrena paqo y amaru.
- **Atalaya**: torre defensiva, Edad Clásica.

### Favor andino

Los aldeanos ofrendan en la Huaca: cada ciclo de 10 segundos consume 25 de comida y entrega favor con rendimiento decreciente según cuántos aldeanos ofrendan a la vez. Controlar la huaca neutral del centro del mapa entrega favor continuo y obliga a pelear por el centro.

## Mapa MVP: Valle Andino

Mapa simétrico para 2 jugadores, 192 por 192 metros. Centros del Ayllu en esquinas opuestas, río visual en el centro con dos cruces, huaca neutral capturable en el medio, bosques y vetas de oro en los flancos, papas silvestres cerca de cada base y una veta de oro riesgosa junto a la huaca central.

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

## Respeto cultural

La Pachamama es parte de una espiritualidad andina viva, no solo mitología antigua. Reglas del proyecto: no es personaje jugable ni mascota, no hay sacrificios humanos como mecánica, los términos quechuas y aymaras se escriben correctamente y se explica su significado, y antes de publicar se busca revisión de personas conocedoras de la cultura andina. El juego es una obra de ficción inspirada en estas tradiciones y así debe declararse.
