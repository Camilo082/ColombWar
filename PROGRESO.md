# Recuperación de la remodelación · 25 de noviembre de 2026

## R22 · Conexión y controles · RC9

La sala usa ENet IPv4 y búsqueda UDP separada. Se detectó un firewall de entrada público cuyas reglas de ColombWar apuntaban al ejecutable RC6. El ZIP incluye un script para autorizar la ruta que se usa y los puertos de juego y búsqueda. El menú separa partidas locales, cooperativo, LAN, conexión por una red privada y torneo. Android incorpora una cruceta analógica, grupos laterales y acceso directo a definitiva y recarga. Aún quedan por probar dispositivos físicos y conexiones entre redes distintas.

## R21 · Habilidades y torneo · RC8

El selector demuestra especiales y definitivas con el personaje jugable en un panel aislado. El cuadro de eliminación admite 2 a 8 participantes y se comparte entre torneo local y ENet. La sala de red registra alias, personaje y controles por dispositivo, y el anfitrión aplica las reglas y adjudica resultados. Las pruebas del selector, cuadro y torneo entre tres procesos en localhost pasaron. Quedan pendientes las pruebas entre redes y con Android físico.

## R20 · LAN y controles Android · RC7

La sala ya no propone `127.0.0.1` a los clientes: esa dirección los conectaba al propio dispositivo. Se habilitó teclado URL para IP en Android, panel LAN adaptable, validación del puerto y errores claros ante conexión fallida o sin respuesta. Los botones táctiles se separaron del borde inferior para evitar la zona de gestos. `NightTouch` y `NightLan` host/cliente localhost pasaron; quedó probado el flujo de selección, preparación, inicio y movimiento. El permiso Android de Internet ya estaba habilitado. Pendientes: LAN entre dispositivos físicos y Android; no se localizó el keystore `ColombWar Release` que firma el APK RC6, el almacén disponible es el certificado `androiddebugkey` y no coincide.

## Renovación 10.0 · Duelo 1 vs. 1 · jugabilidad competitiva · 26 de noviembre de 2026

Se eliminó la frenada por proximidad que el modo cooperativo aplicaba también en el duelo. El 1 vs. 1 usa una carga fija de pistola, sin munición especial, granadas ni mejoras de campaña, y bloquea el cambio de arma que permitía obtener el lanzador. La salud competitiva se nivela a tres corazones. Petro aplica su onda al rival (ralentización de 3 s con línea de visión), Uribe reduce el escudo a 3 s y su contra a un corazón, y Abelardo conserva Firmes. J2 mantiene el primer mando y J1 puede usar un segundo mando cuando hay dos conectados. Los ajustes se activan solo con `duel`/`competitive` y no alteran la campaña.

Godot 4.7.2 headless obtuvo **DUELO_BALANCE 0** con disparo en movimiento, salto, disparo aéreo, impacto real, habilidades de los tres protagonistas, K.O., empate simultáneo, tiempo, cierre y revancha. Pasaron **DUELO_A2 0**, **ACTORES_C1 0**, **CLASICOS 0** y **RESULT 0** de Vertical, que incluye el duelo local y la campaña.

## Renovación 10.0 · La Ley del Llano · 15C–15D verificados

La victoria del Reino del Café abre el nivel 7. Se verificó la migración de un guardado que ya tenía registrado el paso al Llano, con el perfil y el cañón de energía adquirido. El mapa ancla la misión en Yopal y muestra una miniatura del estero. El nivel usa el HUD de campaña y el joropo existente a una velocidad más lenta. La victoria registra el estado de entrada al nivel 8 y lo conserva tras recargar la partida.

Godot 4.7.2 headless obtuvo **LLANO_INTEGRAL 0** en **109,58 s** de ruta directa con controles normales, enemigos y colisiones activos. Abelardo abrió seis rejas, venció a El Coloso del Llano y al Custodio del Pozo, acumuló **29 bajas**, mantuvo **3 vidas** y cobró **7.500 puntos**. Se verificaron los apoyos, los avisos, la exposición de ambos núcleos, las dos fases del jefe final y la neutralidad de trabajadores, músicos y fauna. **LLANO_RUTAS 0** comprobó el transporte en canoa, gabarra y elevador y el checkpoint del pozo para los tres protagonistas. La revisión con ventana desde el checkpoint del pozo obtuvo **LLANO_CIERRE 0** en **25,58 s**. Las capturas de las cinco zonas y ambos encuentros están en .prototype-verification/renovacion-10/15-*.png. Pasaron también **CAFE_INTEGRAL 0**, **MAPA 0**, **MERCADO 0**, **ESPACIOS_B1 0** y **MUSICA 0**.

La población regional llanera completa 8E. Queda por medir la duración manual con exploración y el equilibrio del recorrido entero con Petro y Uribe. Las verificaciones headless reportaron un recurso en uso al cerrar. El nivel 8 queda pendiente de autorización.

## Renovación 10.0 · La Ley del Llano · 15A–15B integrados

El nivel 7 enlaza sabana de piedemonte, hato, estero, río y complejo ficticio en 19.100 px. Los puentes mantuvieron continuidad de apoyos y las embarcaciones y balcones dan acceso a rutas altas. Se integraron cabrestera, ordeñadora, arpa, cuatro y maracas y animales ambientales. El Coloso alza la pluma antes del impacto y expone su transmisión al recuperarse. Continúan las pruebas de campaña.

Referencias para los oficios y la fauna del Casanare. [Cantos de trabajo de los Llanos](https://ich.unesco.org/es/USL/cantos-de-trabajo-de-los-llanos-de-colombia-y-venezuela-01285) · [Casanare](https://regions.colombia.travel/amazonia-orinoquia-colombiana/casanare)

## Renovación 10.0 · Reino del Café · 14A–14D verificados · 26 de noviembre de 2026

El nivel 6 enlaza Salento, cafetales, Cocora, el beneficiadero y la montaña a lo largo de 18.000 px. La ruta tiene dos puentes, una subida de 162 px, alijos en altura, checkpoint invisible por sector, maquinaria en movimiento y cinco rejas. Se completó la parte cafetera de 8E con recolectores, comerciante, conductor, autómatas de carga y artilleros con recuperación vulnerable. Llanos queda en el módulo 15.

Godot 4.7.2 con ventana y en headless obtuvo **CAFE_INTEGRAL 0**. Abelardo recorrió el nivel con los controles, enemigos y colisiones activos en **115,45 s** por la ruta directa, con **29 bajas** y **2 vidas**. Derribó la Despulpadora y el Molino de la Cumbre, con avisos y núcleos expuestos, y cobró **7.500 puntos**. El estado de entrada al nivel 7 sobrevivió a la recarga y el nivel 6 sigue siendo el último destino jugable. Se revisaron los encuadres de las cinco zonas y los avisos de ambos encuentros. Capturas en .prototype-verification/renovacion-10/14-*.png.

**CAFE_RUTAS 0** comprobó el transporte en Willys y malacate, además de guardar y restaurar el checkpoint de la subida con los tres protagonistas. Pasaron **MAPA 0**, **CARIBE 0**, **MERCADO 0**, **ESPACIOS_B1 0** y **MUSICA 0**. Las pruebas headless registraron un recurso en uso al cerrar. Queda pendiente medir una partida manual con exploración y probar el equilibrio del recorrido entero con Petro y Uribe. El nivel 7 queda pendiente de autorización.

## Renovación 10.0 · Reino del Café · 14C integrado

La victoria del Caribe abre el nivel 6 y conserva su premio de 15.000 puntos y el acceso al cañón de energía. La migración del antiguo cierre del Caribe conserva la compra y el perfil. El mapa señala Salento y el Cocora aporta la miniatura. El nivel usa la pista Andina y el HUD de campaña. La victoria del Café registra el estado de entrada al nivel 7, que se habilitará al incorporar su escena.

MAPA 0 y CARIBE 0 verificaron el acceso y la regresión del Caribe. CAFE_RUTAS 0 comprobó el viaje en Willys y malacate con colisiones, y el guardado y la restauración del checkpoint elevado para Abelardo, Petro y Uribe.

## Renovación 10.0 · Reino del Café · 14A–14B integrados

Se construyó una ruta de 18.000 px, con pueblo de bahareque y teja, hileras de café, palmas de cera, dos puentes, el beneficiadero y una subida escalonada de 162 px. El Willys y dos equipos de izado tienen cubierta transitable. Se añadieron recolectores, comerciantes, conductor, autómatas, artilleros, la Despulpadora y el Molino de la Cumbre. Continúa la verificación con el registro de campaña y los guardados.

Referencias para el paisaje productivo y el transporte. [Paisaje Cultural Cafetero de Colombia](https://whc.unesco.org/en/list/1121/) · [Salento y el Cocora](https://colombia.travel/en/meetings/coffee-cultural-landscape)

## Renovación 10.0 · Caribe · 12A–13B verificados

- **12A.** La ruta conecta calles de teja, balcones y un atrio con mercado de textiles, sombreros y percusión. Los nuevos civiles usan poses animadas y permanecen fuera de la lista de blancos.
- **12B.** El puerto integra cabotaje, muelles, eslingas móviles, el Artillero de la Aduana, Amarrador y Redera. La escollera trepa hacia los baluartes bajo el temporal. Materiales del piso, colisiones y puntos de control enlazan las zonas.
- **13A.** La Plaza del Discurso conserva sus tres atlas. La cinemática enmarca el recinto, las transformaciones despliegan la tarima y la máquina, y los avisos, altavoces, núcleos vulnerables y apagado acompañan la retirada final.
- **13B.** Ganar habilita la compra del cañón de energía en el mercado y mantiene las compras y campañas completadas previamente. Se conservó el premio de 15.000 puntos.

Godot 4.7.2 con ventana y en headless obtuvo **CARIBE_INTEGRAL 0** en **97,67 s** de ruta directa automatizada. Abelardo cruzó las cinco zonas con enemigos y colisiones activos, abrió las cuatro rejas, venció las tres formas, acumuló 34 bajas y conservó tres vidas. Se comprobaron la introducción, los avisos y aperturas en las tres fases, la retirada, el premio y el acceso al cañón. **CARIBE 0** verificó además la omisión de la cinemática, los pies de los vigías, el daño base de los tres perfiles y la destrucción de altavoces. Las capturas del recorrido y la arena están en .prototype-verification/renovacion-10/12-*.png. Pasaron también MERCADO 0 y ESPACIOS_B1 0. Las regresiones headless CARIBE y ESPACIOS_B1 reportaron un recurso en uso al cerrar.

Pendiente medir partidas manuales con exploración y balancear la pelea con los tres protagonistas. La ubicación del Gran Manipulador queda registrada como provisional en BOGOTHAM. Su encuentro definitivo corresponde al nivel 10. El nivel 6 queda pendiente de autorización.

Referencia de la tejeduría y el sombrero vueltiao. [Artesanías de Colombia](https://artesaniasdecolombia.com.co/PortalAC/Movil/Publicacion.jsf?contenidoId=11846)

## Renovación 10.0 · Caribe · 12A–13A integrados

La ruta de Cartagena pasa de 7.200 a 17.800 px. Se conservaron vigías, Amarrador, Redera, los identificadores de checkpoint, la arquitectura de la plaza y sus tres atlas de jefe. La calle colonial y el mercado enlazan con la bahía, los muelles, las murallas y la plaza. Se añadieron trayectos altos, reservas, oficios animados y el Artillero de la Aduana. El acceso al cañón de energía se vincula a derrotar al Megáfono Supremo; las compras previas se mantienen.

La ubicación actual del Gran Manipulador en BOGOTHAM es provisional. Se reserva como jefe definitivo del nivel 10 en los módulos 18–19. Continúa la prueba del Caribe.

## Renovación 10.0 · BOGOTHAM · 11A–11E verificados

En el nivel 4 se conectan La Candelaria, Carrera Séptima, Transporte urbano, Bogotham nocturno y Cerros orientales. El recorrido de 17.600 px integra 38 enemigos y jefes, 57 superficies elevadas fijas, tres plataformas móviles, cinco rejas de combate y alijos en altura. Los civiles de tinto, comercio, ciclismo, música y transporte tienen animaciones propias. El Farolero conserva su ataque anunciado. El Articulado tiene carrocería animada, pisotón señalado, descargas y un núcleo vulnerable en recuperación. El Gran Manipulador custodia el santuario.

Godot 4.7.2 con ventana y en headless obtuvo **BOGOTHAM 0** con los controles, enemigos y colisiones activos. Abelardo ganó en **87,22 s** por la ruta directa, con **20 bajas**, **3 vidas**, cinco rejas abiertas y **7.500 puntos** por el jefe final. Se observaron los dos tipos de aviso del Articulado y la exposición del núcleo. Se revisaron empalmes, apoyos, encuadres, animaciones y legibilidad bajo la lluvia. Las capturas están en .prototype-verification/renovacion-10/11-*.png. La ejecución headless reportó un recurso en uso al cerrar.

**BOGOTHAM_RUTAS 0** comprobó los tres checkpoints de partidas anteriores, el ascensor, el teleférico, la medalla del desembarco y el daño adicional al núcleo. **MAPA 0** verificó la navegación con los dos destinos de Bogotá separados en pantalla y **ENCUENTROS_8C 0** comprobó la regresión del Farolero. La población local del módulo 8 queda integrada. Los submódulos regionales 8E–8G conservan sus dependencias.

Queda por medir una partida normal con exploración frente al objetivo general de 8–15 min. El nivel 5 queda pendiente de autorización.

Referencias para la interpretación de la ciudad y el transporte. [La Candelaria y Monserrate](https://bogota.gov.co/mi-ciudad/cultura-recreacion-y-deporte/planes-para-conocer-bogota-en-familia-ninos-y-ninas-y-adolescentes) · [Iglesias del centro](https://bogota.gov.co/mi-ciudad/cultura-recreacion-y-deporte/iglesias-en-la-candelaria-para-recorrer-en-domingo-de-ramos-en-bogota) · [Buses articulados](https://www.transmilenio.gov.co/viaje-en-transmi/como-utilizar-transmi/buses-de-transmilenio)

## Renovación 10.0 · BOGOTHAM · 11D integrado

El mapa de campaña sitúa Bogotham en el centro de Bogotá. La línea de anclaje separa su botón del Congreso y conserva la posición geográfica de ambos. La miniatura usa una captura de la Torre Colpatria bajo la lluvia. Continúa la comprobación integral.

## Renovación 10.0 · BOGOTHAM · 11A–11C integrados

- **11A.** El nivel 4 pasa a cinco zonas en 17.600 px. Cada zona enlaza calle y altura con colisiones, encuentros, checkpoints y recompensas. Se mantienen las rutas de los tres checkpoints antiguos.
- **11B.** Fachadas coloniales y republicanas, iglesia, estación, Torre Colpatria y santuario componen el frente continuo. Los cerros lejanos se dibujan por estratos. La lluvia, el bus de servicio y la cabina aportan movimiento.
- **11C.** Se conserva el Farolero y se integran autómatas, interventores y civiles animados. El Articulado incorpora transformación, avisos, núcleo vulnerable y reja de salida. Siguen la ficha del mapa y la validación.

## Renovación 10.0 · MEDAYORK · 10A–10F verificados

- **10A · Barrio paisa.** Fachadas de teja, comercio, banderas, Silletera animada, balcones y alijo de calle.
- **10B · Comuna 13.** Ladera de ladrillo con mural de barranquera, cronista neutral, plataformas escalonadas y recompensa en altura.
- **10C · Metro.** Viaducto, andén, maniobra del tren, elevador de mantenimiento, celador y alijo.
- **10D · Metrocable.** Torres, tendido continuo, cronista de terminal y cabina transitable. La ruta alta termina en una medalla.
- **10E · Medayork nocturno.** Asfalto mojado, lluvia gradual, azotea con alijo y Torre del Valle con el vigía y el Senador Eterno. El mapa de campaña identifica el nivel como Medayork.
- **10F · Integración.** Se conservó el panorama existente y la capa lejana usa un recorte de la ladera para retirar la repetición de tejados y árboles de primer plano. El terreno mantiene el apoyo en y=444 en los cuatro empalmes. Se verificaron los apoyos de enemigos, la animación y neutralidad de civiles, los eventos de tren y lluvia, y el salto, viaje y desembarco con medalla en la cabina.

Godot 4.7.2 con ventana obtuvo **MEDAYORK 0**. Abelardo cruzó las cinco zonas con controles, enemigos y colisiones activos, venció al jefe, cobró **7.500 puntos** y terminó en **43,57 s**, con **10 bajas**, **3 vidas restantes** y el checkpoint de la arena activado. Se revisaron los encuadres de las cinco zonas y el combate en la torre. Las capturas están en .prototype-verification/renovacion-10/10-*.png. La repetición headless también obtuvo **MEDAYORK 0** y reportó un recurso en uso al cerrar. Pasaron la regresión del Senador y **MAPA 0**. Se actualizó la prueba del mapa para comprobar el regreso al menú Historia actual.

El recorrido automatizado mide la ruta directa. Queda pendiente medir el objetivo de 8–15 min en una partida normal con exploración. BOGOTHAM queda pendiente de autorización.

## Renovación 10.0 · MEDAYORK · 10A–10E, primera pasada

El Barrio paisa conserva las fachadas de Los Faroles y los puestos disponibles. La Comuna 13 usa ladrillo escalonado y un mural original de barranquera. El Metro aporta un viaducto con andén y tren en movimiento. El Metrocable incorpora torres, tendido y cabina. La noche urbana lleva a la Torre del Valle entre ventanas iluminadas. Cinco bandas de materiales empalman en y=444. La prueba inicial de carga obtuvo MEDAYORK 0 tras sustituir la referencia rota a comuna.png. Sigue la integración de rutas, encuentros y recompensas.

## Renovación 10.0 · 9E ampliado

Plaza y Estación pasó de 12.040 a 22.240 px. Después de los patios originales se incorporaron la Plazoleta del Abasto, la Galería Cubierta, el Transbordo y la Forja de la Sabana. La galería usa arte original de mercado con puestos, ruanas y arcadas. Las rutas altas añaden medallas y un alijo. El vagón y el elevador transportan al jugador con su colisión y la Forja combina guardias con válvulas de vapor anunciadas. Se conservaron la estación anterior, el Revisor, el Guardagujas y el cierre con el Capataz. El checkpoint de arena conserva su identificador y se traslada junto al jefe.

Godot 4.7.2 con ventana obtuvo `PLAZA_INTEGRAL 0` desde la plaza hasta la victoria, con enemigos y colisiones activos, **94,53 s de juego**, 33 bajas y tres vidas restantes. Se revisaron los nuevos tramos en movimiento y los apoyos de los enemigos terrestres. `TRANSBORDO_FORJA 0` verificó el transporte, la anticipación y el daño con posiciones controladas. `ACCESO_9A 0` pasó la regresión de rutas y checkpoints. Capturas en `.prototype-verification/renovacion-10/9e-ampliacion.png`.

**Pendiente.** Obtener tiempos de partidas normales con jugadores que exploren rutas y afronten los encuentros. Los 94,53 s corresponden a una ruta directa automatizada y el objetivo de 8–15 minutos de juego normal sigue sin verificarse.

## Renovación 10.0 · 9E integrado, duración pendiente

El nivel pasó de 7.040 a 12.040 px. Los patios de carga, remaches y calderas añaden tres encuentros con rejas, talleres ferroviarios, andenes con arriostramiento, un alijo en una caja y checkpoints invisibles. El Capataz cierra el recorrido y su caldera queda expuesta durante la recuperación. Se reutilizaron los sistemas de campaña y los recursos del tramo previo.

Godot 4.7.2 con ventana obtuvo `PLAZA_INTEGRAL 0`. La partida automatizada usó controles normales, enemigos y colisiones activos. Abrió las tres rejas y venció al Capataz con 22 bajas y tres vidas restantes. Duró **55,15 s de juego** por la ruta directa. El intervalo entre muestras de física fue de 14 ms en el percentil 95 y 44 ms en el pico en este entorno. Se revisaron las vistas de plaza, estación, patios y arena. `ACCESO_9A 0` comprobó también los saltos, la recarga del checkpoint, la reaparición y la persistencia de recompensas en un ensayo dirigido. Pasaron `CAPATAZ 0` y `PATRONES_C3 0`. Persisten avisos de recursos al cerrar en algunas regresiones.

**Punto de continuación.** Ampliar y equilibrar el recorrido con más contenido jugable para acercarlo al objetivo de 8–15 min, y cronometrar una partida manual completa. La validación del recorrido directo no acredita esa duración. Capturas en `.prototype-verification/renovacion-10/9e-plaza-estacion.png`.

## Renovación 10.0 · 9D completado

La locomotora existente maniobra junto al andén y el montacargas tiene guías visuales. Un pregonero recorre el andén como civil neutral. El Revisor de Equipajes cubre la ruta alta y un Guardagujas custodia el paso inferior. `ACCESO_9A 0` con ventana comprobó el movimiento, la patrulla y el apoyo sobre la pasarela. Continuación, 9E.

## Renovación 10.0 · 9C completado

Se abrieron la Pasarela de Equipajes y el Muelle de Servicio sobre la ruta directa, con una medalla y munición. El andén suma un checkpoint interno sin indicador. La prueba con ventana `ACCESO_9A 0`, ampliada para 9C, verificó el apoyo, ambos aterrizajes, las recompensas y la activación del checkpoint. Continuación, 9D.

## Renovación 10.0 · 9B completado

El suelo conserva un labio continuo en y=444. Los adoquines dan paso gradualmente a piedra del andén y tarima de madera junto al depósito, con el atlas de adoquín existente. Las plataformas ferroviarias comparten el tono del andén. `ACCESO_9A 0` con ventana comprobó el recorrido y permitió revisar ambos empalmes. Continuación, 9C.

## Renovación 10.0 · 9A completado

El acceso ferroviario sustituye dos copias de la estación por una fachada continua de unos 1.477 px. El anexo de teja se enlaza con la calle comercial, el pabellón lleva la placa Facatativá y la marquesina llega a la oficina de carga. Se reutilizaron el panorama, la locomotora y el depósito, con tonos más apagados en el tramo ferroviario. La arquitectura es una interpretación del patrimonio local. [Referencia del Ministerio de Transporte](https://mintransporte.gov.co/publicaciones/7706/invias-inicio-obras-de-restauracion-en-la-estacion-ferrea-de-facatativa/)

Godot 4.7.2 con ventana obtuvo `ACCESO_9A 0`. Se revisaron cuatro vistas y se recorrió a pie el acceso con las colisiones de enemigos desactivadas en la prueba. El último encuadre, junto al Capataz, se tomó desde una posición controlada. Se comprobaron proporciones, borde opaco y apoyo de la fachada. Pasaron `ESTACION 0` y `GUARDAGUJAS_8B 0` con los avisos de recursos al cerrar ya registrados. Capturas en `.prototype-verification/renovacion-10/9a-acceso.png`.

Los submódulos 8E–8G quedan aplazados hasta que estén jugables los niveles 6–10 que corresponden a cada entrega. El ajuste global de 8G también requiere la población de 8E y 8F. Siguiente autorización, 9B.

## Renovación 10.0 · 8D completado

El puerto incorpora al Amarrador y la Redera. El Amarrador alza una palanca detrás de un escudo de tablones con un relieve de la fortificación. Solo cubre el frente durante la preparación y recibe un punto adicional de daño al bajar el escudo después del golpe. La Redera lleva una batea de redes y recorre un tramo corto del muelle con pausas de giro. Usa la patrulla neutral de C1. Se conservaron los vigías y drones existentes.

Godot 4.7.2 con ventana obtuvo `PUERTO_8D 0`. Se revisaron las dos orientaciones, el bloqueo con proyectiles reales del juego, la apertura, el alcance, la derrota, los pivotes, el alfa y el apoyo. La prueba de posiciones controladas también verificó la marcha, el giro y la neutralidad de la Redera. Capturas en `.prototype-verification/renovacion-10/8d-puerto.png`. La regresión `CARIBE 0` verificó el recorrido dirigido, los vigías, la plaza y el jefe. Persisten avisos de recursos al cerrar.

## Renovación 10.0 · 8C completado

Los Faroles incorpora al Cableador en el puesto `PatrolA`. Usa un carriel, un capote desgastado y un carrete de madera. Se agacha antes de embestir, conserva el sentido de la carga y queda expuesto al frenar. El Túnel del Silencio incorpora al Farolero de la Niebla en el puesto `GuardMaintenance`, desplazado 55 px para despejar la línea de tiro junto a los escombros. Su ruana, máscara labrada y farol de latón acompañan un pulso horizontal anunciado y una retirada vulnerable. Ambos usan atlas originales y reutilizan la patrulla, el combate y la derrota existentes. La Silletera y el Pregonero conservan sus escenas.

`ENCUENTROS_8C 0` en Godot 4.7.2 con ventana. Se verificaron alfa, bordes, pivotes, apoyo, contacto de la embestida, origen del proyectil, recuperación y retiro tras la derrota. Se revisaron ambos sentidos en los niveles reales con posiciones controladas. Capturas en `.prototype-verification/renovacion-10/8c-encuentros.png`. Pasaron `GUARDAGUJAS_8B 0` y `PATRONES_C3 0` en headless con los avisos de recursos al cierre ya registrados. Siguiente autorización, 8D.

## Renovación 10.0 · 8B completado

El Guardagujas del Andén ocupa el puesto de la patrulla `PatrolB` en Plaza y Estación. Su atlas original combina una capucha de teja, capote bordado, farol de señales y palanca de hierro. Incluye reposo, marcha, preparación, golpe, recuperación, daño y caída. Reutiliza el apoyo de patrulla, la detección y el alcance cuerpo a cuerpo compartidos. Levanta la palanca antes de golpear, mantiene el sentido durante la descarga y recibe un punto adicional de daño al quedar expuesto.

Godot 4.7.2 con ventana dio `GUARDAGUJAS_8B 0`. Se revisaron ambas orientaciones dentro del nivel y se comprobó el golpe a distancia válida, la evasión por distancia, la ausencia de recortes, el apoyo, la colisión y el retiro único tras la derrota. Pasó la regresión `PATRONES_C3 0` en headless. El ensayo usa posiciones controladas. Capturas en `.prototype-verification/renovacion-10/8b-guardagujas.png`. Siguiente autorización, 8C.

## Renovación 10.0 · 8A completado

Se ajustó el origen del proyectil y del destello a la boca del arma de los atlas existentes del Campanero y el Revisor. La animación mantiene el sentido de cada descarga aunque la IA vuelva a orientar al actor al otro lado. Se reutilizaron los avisos, las ráfagas y las ventanas de vulnerabilidad de C3.

Godot 4.7.2 con ventana obtuvo `PATRONES_C3 0` en El Congreso y Plaza y Estación. Se revisaron cuatro capturas de disparo en ambos sentidos y se comprobó la orientación del Revisor al readquirir al jugador durante la primera descarga. La regresión `ARQUETIPOS_C2 0` comprobó atlas, apoyo, daño y derrota. Las pruebas colocan al jugador en posiciones controladas. Persisten avisos de recursos al cerrar. Siguiente autorización, 8B.

## Renovación 10.0 · Módulo 7 completado

HUD de campaña compartido renovado en `CampaignHUDPresentation.gd`. Escudo de retrato, ribetes de metal envejecido, medalla original, salud y habilidad compactas. Armas principal y secundaria visibles a la vez, con énfasis en la activa. Munición, granadas, puntuación, objetivo y pausa conservan las conexiones existentes. El objetivo secundario aparece brevemente al actualizarse. La barra inferior replica la salud y los avisos del jefe y respeta el inicio y cierre del encuentro.

Godot 4.7.2 obtuvo `HUD_7 0`. Se verificaron retratos, seis armas, pausa, salud, habilidad, recarga, medallas, cambio de arma y barra de Polo Polo inducida en la prueba. Capturas revisadas en El Congreso y el Caribe a 960×540, formato ancho y pantalla completa a 1920×1080. Persisten avisos de caché gráfica del entorno. Siguiente autorización, módulo 8.

## Renovación 10.0 · 6C completado

Cañón de plasma por 100 créditos. Su pulso violeta atraviesa al primer enemigo y produce un estallido propio al impactar. Cañón tricolor por 110 créditos. Emite tres rayos en abanico por cartucho, con estelas e impactos amarillo, azul y rojo desaturados. Ambos se desbloquean con el nivel 5, tienen sprites e iconos originales y usan la reserva limitada de las secundarias. Sus sonidos son variantes de efectos existentes.

Godot 4.7.2 con ventana obtuvo `ESPECIALES_6C 0`. Se comprobó compra única, desbloqueo, débito, equipamiento y recarga del arma seleccionada y su munición desde un punto de control. La prueba comprobó la emisión en ambos sentidos, la escala por fotograma en tierra y aire y el disparo en carrera de los tres protagonistas. Se revisaron capturas de ambas armas en El Congreso. El entorno registró avisos de caché gráfica. Siguiente autorización, módulo 7.

## Renovación 10.0 · 6B completado

Fusil eléctrico por 80 créditos al desbloquear el nivel 4. Su descarga salta a dos enemigos cercanos como máximo y respeta muros y bloqueos. Cañón criogénico por 90 créditos al desbloquear el nivel 5. Reduce al 60 % la velocidad de movimiento de los enemigos compatibles durante dos segundos. Ambos tienen sprites e iconos originales, disparos y efectos diferenciados y usan la reserva de munición secundaria.

Godot 4.7.2 con ventana obtuvo `ESPECIALES_6B 0`. La prueba verificó compra, desbloqueo, equipamiento, persistencia, consumo y retorno a la principal. Comprobó el límite de saltos, la recuperación tras el frío y la escala y alineación por fotograma de Abelardo, Petro y Uribe. Se generaron capturas de las dos armas en El Congreso. Persisten avisos de caché gráfica del entorno. Siguiente autorización, 6C — cañones de plasma y tricolor.

## Renovación 10.0 · 6A completado

Cañón de energía como arma secundaria por 70 créditos al desbloquear el nivel 3. Pulso verde de cadencia pausada y +2 de daño por cartucho. Sprite e icono originales, destello e impacto tintados y señal sonora derivada de un efecto existente. Usa la reserva limitada de las secundarias, con retorno a la principal al agotarla.

Godot 4.7.2 con ventana obtuvo `ENERGIA_6A 0`. Se comprobó compra única, desbloqueo, débito, equipamiento, persistencia, recarga, agotamiento y alineación por fotograma con los tres protagonistas. Se registraron avisos de caché gráfica en el entorno. Siguiente autorización, 6B — fusil eléctrico y cañón criogénico.

## Renovación 10.0 · 5C completado

Ametralladora de fuego rápido por 45 créditos al desbloquear el nivel 4. Ametralladora pesada de cadencia menor, +1 de daño por disparo, destello violeta y sonido grave por 65 créditos al desbloquear el nivel 5. Sprites e iconos originales para ambas. La pesada usa un índice nuevo al final del catálogo y reutiliza el agarre y el guardado de las armas principales.

Godot 4.7.2 con ventana obtuvo `ARMAS_5C 0`. Se comprobaron compra única, débito, desbloqueo, equipamiento, recarga de guardado, fuego sostenido en carrera y alineación y escala por fotograma con los tres protagonistas. Se revisaron capturas de ambas armas en El Congreso. El entorno registró avisos de caché gráfica. Siguiente autorización, módulo 6.

## Renovación 10.0 · 5B completado

Fusil y escopeta conservan sus identificadores y precios de 25 y 35 créditos. Se desbloquean con los niveles 2 y 3. Sprites pixel art originales reutilizados como iconos. Fusil de tiro rápido y largo con destello frío y sonido propio derivado del disparo base. Escopeta de cinco perdigones a corto alcance, destello ámbar y sonido grave existente. Ambos usan el anclaje y la máscara de agarre compartidos con el subfusil.

Godot 4.7.2 con ventana obtuvo `ARMAS_5B 0`. La escena comprobó bloqueo, débito, compra única, equipamiento, recarga de guardado aislado y origen del proyectil por fotograma, dirección y escala con los tres protagonistas. Se comprobó el disparo en carrera mediante controles y se revisaron capturas del fusil y la escopeta en El Congreso. En el entorno de pruebas hubo avisos de caché gráfica. Siguiente autorización, 5C.

## Renovación 10.0 · 5A completado

El subfusil se desbloquea con el nivel 2 y cuesta 30 créditos. Tiene sprite e icono propios, ráfaga corta y efectos arcade diferenciados. Reutiliza la compra, el equipamiento principal, el inventario y el guardado. La pistola gratuita sigue siendo el arma inicial. Cambios en `WeaponCatalog.gd`, `Player.gd`, `Sound.gd` y los recursos `smg.tres` y `smg.png`.

Godot 4.7.2 con ventana obtuvo `SUBFUSIL_5A 0` y la regresión obtuvo `DISPAROS 0`. Se comprobó compra única, recarga de partida, ráfaga con el control de disparo y alineación de cañón y escala de los tres protagonistas en ambos sentidos. Se revisó la captura de Petro disparando en El Congreso. Persisten avisos de recursos al cerrar. Siguiente autorización, 5B — escopeta y fusil.

## Renovación 10.0 · 4B completado

Potente, Triple y Rápida se compran una sola vez por espacio y se equipan para el siguiente despliegue. El control de cambio alterna principal y secundaria. Las cajas reponen la reserva de la secundaria equipada, con un máximo de 20 cartuchos. Al vaciarla se regresa automáticamente al arma principal. Equipar una secundaria conserva el saldo de munición. Inventario muestra iconos, cadencia, capacidad y estado de equipamiento en fichas comparables. Cambios en `Market.gd`, `WeaponCatalog.gd`, `Campaign.gd`, `Player.gd` y `LevelState.gd`.

En Godot 4.7.2 con ventana, `SECUNDARIA_4B 0` verificó compra única, equipamiento, disparo Triple, agotamiento, recogida, tope de munición y carga aislada por espacio. El disparo y la reposición se probaron con Abelardo, Petro y Uribe. Se revisó `4b-inventario.png`. Pasaron `MERCADO 0` y `ARMAS_4A 0`. Persisten avisos de recursos al cerrar. Siguiente autorización, módulo 5.

## Renovación 10.0 · 4A completado

La pestaña Armas compra principales con créditos y guarda la selección para el próximo despliegue. El lanzador se ofrece al desbloquear el nivel 2. Los espacios nuevos empiezan con pistola y los anteriores conservan el arsenal clásico, el arma y la munición guardados. La compra es única y una escritura fallida revierte el cargo o el cambio de arma. Cambios en `Market.gd`, `Campaign.gd`, `WeaponCatalog.gd` y `LevelState.gd`.

Godot 4.7.2 con ventana obtuvo `ARMAS_4A 0`. Se comprobaron compra, desbloqueo, pulsación repetida, guardado fallido, aislamiento por espacio, pistola inicial y carga de un guardado anterior con munición especial. La regresión de las otras pestañas obtuvo `MERCADO 0`. Captura en `.prototype-verification/renovacion-10/4a-armas.png`. Siguiente 4B, pendiente de autorización.

## Renovación 10.0 · 3B completado

Las campañas nuevas comienzan con la pistola básica gratuita de munición ilimitada. El catálogo añade su recurso y sprite al final para conservar los índices existentes. Los espacios anteriores conservan arma, munición y selección. El indicador del espacio nuevo se persiste y evita recuperar el arsenal clásico al entrar desde el mapa. La munición especial recogida se conserva y se puede alternar con la pistola.

Cambios en `Campaign.gd`, `LevelState.gd`, `WeaponCatalog.gd`, `Player.gd`, `PistolGrip.gdshader` y recursos de pistola. Godot 4.7.2 obtuvo `PISTOLA_3B 0` con ventana y capturas de los tres protagonistas. La prueba comprobó creación, disparo estático, recarga de espacio y compatibilidad con un equipamiento anterior. Pasaron `ESPACIOS_B1 0` y `DISPAROS 0` para los flujos y las armas anteriores. Persisten dos instancias y un recurso al cerrar. Siguiente autorización, módulo 4.

## Renovación 10.0 · 3A completado

`WeaponDefinition.gd`, `WeaponCatalog.gd` y siete recursos en `assets/player/weapons/catalog/` centralizan identificador, nombre, sprite, sonido y cadencia de las armas existentes. `Player.gd` y `CampaignHUDPresentation.gd` consumen el catálogo. Se conservaron los índices de equipamiento, proyectiles y sincronización LAN.

Godot 4.7.2 obtuvo `CATALOGO_3A 0` al comprobar nombres, cadencias, cantidad de proyectiles y consumo de munición, y `DISPAROS 0` con ventana para los tres protagonistas. Se revisó el disparo de Petro y el icono del HUD. Persisten avisos de recursos al cierre. La pistola inicial, el equipamiento persistente y la migración quedan para 3B.

## Renovación 10.0 · Módulo 2 completado

Se fijaron las paletas regionales en `ROADMAP_10.md` y se aplicó el estándar al corredor comercial de Plaza y Estación. `PlazaEstacionPresentation.gd` y `EstacionAtmosphere.gdshader` separan el tratamiento del paisaje lejano, las fachadas, la piedra y el suelo. Tres faroles devuelven luz ámbar al recorrido. Los actores, proyectiles y HUD conservan su contraste.

Godot 4.7.2 con ventana obtuvo `ESTACION 0`. Se capturaron seis vistas y se revisaron el corredor y el andén. La prueba comprobó diez apoyos visuales y el salto al primer balcón. Persisten dos instancias y un recurso en uso al cerrar. Las demás paletas quedan para sus módulos regionales. Siguiente autorización, 3, base de armas.

## Renovación 10.0 · 1C completado

Se validó El Congreso en Godot 4.7.2 con ventana y entradas automatizadas desde el inicio hasta la victoria. El controlador de prueba se ajustó para descender del último balcón antes de combatir al granadero. El recorrido cruzó las rejas, subió a las tribunas de la Reserva y terminó con 15 bajas, tres medallas y tres vidas. Duró 35,20 s con un percentil 95 de delta de fotograma de 18,06 ms en esta ejecución. La duración de 8–15 min sigue pendiente. Se revisaron las capturas de la Reserva, el paso al hemiciclo y la victoria.

`REAPARICION_1C 0` comprobó la pérdida de vida, el retorno al checkpoint de la Biblioteca y la recarga desde disco con la primera reja abierta y la segunda cerrada. Los guiones, capturas y registros de prueba están en `.prototype-verification/renovacion-10/`. Godot informó dos instancias y un recurso en uso al cerrar. Siguiente módulo pendiente de autorización, 2, Dirección artística.

## Renovación 10.0 · 1B completado

La Galería y la Reserva tienen dos rejas con arte original, contador local y apertura animada al vencer a sus custodios. Se redistribuyeron cuatro enemigos existentes para acercar cada combate a su salida. La Reserva combina al Fedatario en la ruta baja con el Censor en las tribunas. Se añadió un checkpoint interno antes de la Galería. Cambios en `Main.tscn`, `CongressGate.tscn`, `CongressGate.gd` y el recurso de la reja.

Godot 4.7.2 con ventana obtuvo `ENCUENTROS_1B 0`. Se verificaron el bloqueo físico, la apertura y la reanudación de una reja ya superada. Una prueba de controles pasó por las dos rejas y la ruta elevada de la Reserva, con tres vidas y diez bajas. La prueba parcial duró 22,09 s hasta Salones de Estado, por lo que el objetivo de 8–15 minutos del nivel sigue abierto. Pasaron `CONGRESO 0` y `PATRONES_C3 0`. El recorrido conservó avisos de recursos al cerrar. Siguiente 1C, pendiente de autorización.

## Renovación 10.0 · 1A completado

El Congreso tiene un zócalo continuo que cubre las franjas oscuras detrás de la línea de marcha. Se suavizaron los cambios de luz en las jambas y se moderó el contraste del mármol. `CongressPresentation.gd`, `CongressMarble.gdshader` y `CongressRoomLight.gdshader` contienen el cambio de presentación.

En Godot 4.7.2, se cruzaron cinco empalmes y la unión del suelo de la galería usando los controles de juego. Se revisaron las seis capturas de `.prototype-verification/renovacion-10/`. La regresión `CongressArt.tscn` obtuvo `CONGRESO 0`. El recorrido visual terminó dentro del hemiciclo y registró cuatro instancias y dos recursos en uso al cerrar. Siguiente tarea pendiente de autorización, 1B, ritmo y encuentros.

## Renovación 10.0 · Módulo 0 completado

`ROADMAP_10.md` consolida 24 módulos a partir de la campaña de cinco niveles, `ROADMAP_8.md` y los informes existentes. El historial 9.0 está en `INFORME_9_0.md`. El mármol, el empalme D4–D5 y el HUD de El Congreso quedan registrados como avances verificados. La próxima tarea es 1A, revisión puntual del suelo, la iluminación y los empalmes restantes.

Respaldo fuente previo de 1495 archivos en `.prototype-verification/renovacion-10/`, con SHA-256 adjunto. Se comprobó el ZIP y se importó una copia extraída con Godot 4.7.2, en un perfil de pruebas aislado. `Vertical.tscn` obtuvo `RESULT 0` y cubrió menú, mercado, guardado, victoria en El Congreso, arranque de las otras cuatro escenas y duelo local. La línea base se probó sin ventana. El módulo actual fue de respaldo y documentación.

## El Congreso · Mármol, umbral y HUD

Se renovó el piso visual con mármol veteado, losas en perspectiva e incrustaciones de bronce, usando la altura de los colisionadores existentes. Una pilastra y un zócalo continuo rematan el encuentro entre los Salones de Estado y el hemiciclo. El HUD de El Congreso reúne sus indicadores en una banda compacta de cuatro secciones y conserva la pausa.

Godot 4.7.2 obtuvo CONGRESO 0. Se revisó el HUD con Petro a 960×540 y 1280×720 y se comprobó el cruce a nivel del suelo y la pausa en DETALLE_CONGRESO 0. La prueba de marcha aisló al patrullero del umbral. Persisten dos instancias y un recurso en uso al cerrar.

## Renovación 8.0 · Recorrido del Congreso y pulido de Plaza y Estación

D5 ya estaba integrado. Nivel 1 validado de inicio a fin en Godot 4.7.2 con entradas de movimiento, salto, disparo y ataque cuerpo a cuerpo. La ruta directa automatizada terminó en 31,34 s, con once bajas, tres vidas y desbloqueo de la Estación. Se revisaron las capturas de los cuatro empalmes y la salida. Percentil 95 de delta de fotograma de 16,67 ms en esta ejecución. La prueba por tramos anterior cubre las rutas elevadas y los secretos. El objetivo de 8–15 min sigue abierto y requiere otra pasada de diseño y una medición en partida de exploración. Se corrigió la ruta anterior al botón de Mercado en tests/Vertical.gd y la regresión pasó con RESULT 0, incluido el guardado.

Nivel 2. En scripts/PlazaEstacionPresentation.gd se acotó el panorama a la capa lejana para retirar los tejados gigantes, se asentaron los adornos por su silueta, se retiraron cajas decorativas que parecían obstáculos y se apoyaron cinco balcones con diez pilares. Se revisaron seis vistas en Godot y se comprobó el salto a BalconyA (ESTACION 0). También pasaron PATRONES_C3 0 y CAPATAZ 0. Los avisos al cerrar siguen registrados. Para la próxima pasada de la Estación conviene revisar la variedad visual de la arquitectura ferroviaria y medir el recorrido completo y alternativo. Medayork y Bogotham quedan en la hoja de ruta.

## Renovación 8.0 · D5 completado

El hemiciclo ocupa x=6520–7824. El recinto ficticio enlaza los Salones de Estado con una ruta inferior y siete plataformas de tribunas y escaños. Incluye vitrales andinos, una medalla oculta detrás de la cortina de actas y un punto de control interno. La escolta con escudo, el Fedatario y el granadero custodian la salida. Tras despejar la guardia se activa la bandera y el flujo habitual de victoria y desbloqueo de la Estación. Doctor Promesas se retiró de la escena de campaña de El Congreso para reservar a Polo Polo como primer gran jefe.

Godot 4.7.2 con ventana obtuvo CONGRESO 0. Se revisaron el empalme, la presidencia y la pantalla de resultados. La prueba comprobó 33 superficies, el salto a la primera tribuna, el checkpoint, la recompensa, el bloqueo de la salida y el desbloqueo del nivel 2. La regresión de audio obtuvo MUSICA 0. Vertical se detuvo antes del nivel por la ruta antigua del botón de Mercado en el menú. Godot informó de cuatro instancias y dos recursos al cerrar la prueba gráfica.

Siguiente tarea pendiente de autorización. Validación integral de El Congreso desde D1 hasta D5, con partida completa, medición de duración (objetivo 8–15 min), continuidad visual, enemigos, animaciones, colisiones, checkpoints, guardado y rendimiento.

## Renovación 8.0 · D4 completado

Los Salones de Estado ocupan x=5216–6520 y añaden 1304 unidades al recorrido. El vestíbulo de esculturas conecta la Reserva Cartográfica con la escalera de honor, cuatro descansos y balcones y el salón diplomático. La ruta baja cruza a la escolta y al granadero. El balcón superior está custodiado por un fusilero. El farolero patrulla con animaciones originales y la alcoba de protocolo guarda una medalla. Hay un checkpoint interno al entrar a los salones.

Godot 4.7.2 con ventana obtuvo CONGRESO 0. Se revisaron el empalme, los salones y una captura del combate desde el balcón. Se probaron la alineación de las 30 plataformas, la subida con los controles normales, el salto al balcón, la activación del checkpoint y la recogida de la medalla. Persisten al cerrar dos instancias ObjectDB y un recurso en uso. La prueba completa de campaña y su duración quedan para D5, pendiente de autorización.

## Renovación 8.0 · D3 completado

La Biblioteca de Actas y la Reserva Cartográfica ocupan x=2608–5216. El nivel gana 1304 unidades horizontales y once superficies jugables; los despachos, anaqueles y tribunas ofrecen un recorrido elevado y un pasadizo tras la doble estantería. La Archivista, el Fedatario y el Censor de Mapas utilizan atlas propios. Tres depósitos de documentos destructibles entregan recompensas con el sistema existente. Los marcadores e identificadores de D1 y D2 se conservan.

Godot 4.7.2: CONGRESO 0 con ventana y en la prueba ampliada sin ventana. Se inspeccionaron las capturas del empalme, biblioteca y reserva. Se probaron el apoyo de la archivista, la alineación de 26 superficies, la apertura y cierre del paso, la rotura del expediente, las reacciones y derrotas de ambos enemigos y dos saltos consecutivos con controles de movimiento. La prueba no cubre una partida completa. Persisten al cierre dos instancias ObjectDB y un recurso en uso. D4 pendiente de autorización.

## Renovación 8.0 · D2 completado

Entre x=1304 y x=2608, la Galería de la Palma enlaza el pórtico con la logia de lectura. Tres tribunas nuevas conectan los balcones sobre la ruta inferior del Campanero y del oficial. La florista patrulla el balcón de prensa y el legajo destructible de la tribuna reservada entrega una medalla mediante el sistema existente.

Godot 4.7.2 con ventana: CONGRESO 0. Se revisaron capturas del empalme, vitrales y tribuna; se corrigieron los soportes y la altura gráfica del legajo. Quince plataformas alineadas, florista apoyada y recompensa comprobada. La prueba tomó muestras de cámara, no cronometró una partida. Al cierre, dos instancias ObjectDB y un recurso en uso. Próxima autorización: D3.

## Renovación 8.0 · D1 completado

Entrada monumental entre x=0 y x=1304. Portada del Cóndor y arcada tallada originales, pregonero de C2 y galería superior de tres alturas con botiquín y medalla existentes. Se reconstruyeron las tres plataformas de acceso conservando los nombres utilizados por la campaña. El recorrido inferior sigue abierto.

Godot 4.7.2 con ventana: CONGRESO 0. Doce plataformas alineadas con sus colisiones, mobiliario apoyado, portada sin deformación y capturas revisadas del acceso y el empalme. Aviso al cerrar: cuatro instancias ObjectDB y dos recursos en uso. Pendiente D2. La duración de 8–15 minutos se medirá al completar las cinco zonas.

## Renovación 8.0 · C3 completado

El Campanero vigila su puesto, anuncia un disparo largo y queda expuesto durante 0,95 s. El Revisor maniobra sobre el andén, anuncia por separado dos disparos y abre una ventana de 0,65 s. Un impacto interrumpe la preparación o la segunda ronda pendiente. El primer impacto durante la exposición suma un punto de daño. Ambos reutilizan los atlas C2, la detección, la reserva de ataques y los proyectiles existentes.

Godot 4.7.2 con ventana, PATRONES_C3 0. Se observaron las señales en ambas escenas y se comprobaron la secuencia de uno y dos proyectiles, su dirección a la izquierda, la animación de salida y el daño adicional en recuperación. Regresión de atlas y apoyo ARQUETIPOS_C2 0. Avisos pendientes al cierre de las pruebas: cuatro instancias ObjectDB y dos recursos en C3, un recurso en la regresión C2. Siguiente módulo D, pendiente de autorización.

## Renovación 8.0 · C2 completado

Campanero del Congreso y Revisor de la Estación reutilizan los puestos, ataques y colisiones existentes con atlas originales de marcha, carrera, preparación, disparo, daño y derrota. La Silletera patrulla Los Faroles y el Pregonero ofrece el periódico en El Túnel del Silencio, futuros Medayork y Bogotham. Ambos usan la base neutral de C1.

Godot 4.7.2 con ventana, cuatro escenarios y capturas revisadas. La prueba CampaignArchetypes terminó con ARQUETIPOS_C2 0. Se ampliaron los márgenes de disparo y caída y se corrigió el decorador de plataformas que cubría a los civiles. El motor avisó de un recurso en uso al cerrar. Pendiente C3 tras autorización.

## Renovación 8.0 · C1 completado

`CampaignActor.gd` concentra el desplazamiento terrestre, los límites de patrulla, la detección de bordes y el apoyo sobre plataformas móviles. `Enemy.gd` reutiliza esa base y conserva sus contratos de combate, dificultad y derrota. `AmbientNPC.tscn` y `AmbientNPC.gd` aportan un NPC ambiental con reposo, patrulla y pausa de giro. La escena recibe un recurso `SpriteFrames` con clips `idle` y `walk`. Los NPC quedan fuera de la selección de blancos y usan una capa de colisión nula. El arte definitivo y la incorporación de civiles a los niveles quedan para C2.

La prueba `CampaignActors.tscn` dio ACTORES_C1 0 con y sin ventana en Godot 4.7.2. Se verificaron el apoyo de doce vigías del Caribe, el vuelo de los dos drones, el registro de derrota y la patrulla del NPC sobre una plataforma móvil con un recurso de prueba. Se revisó la captura del vigía en el mercado del Caribe. Pasaron las regresiones de dificultad y Capataz. Esta última registró avisos de recursos al cerrar.

Siguiente tarea pendiente C2, arquetipos y animaciones. En espera de autorización.

## Renovación 8.0 · B3 completado

Historia abre el nuevo selector de Normal, Difícil y Arcade extremo. Permite comparar los modos, cancelar o aplicar la dificultad al espacio activo. Si falla la escritura, se conserva el ajuste anterior.

`CampaignDifficulty.gd` regula los avisos y las pausas por nivel. Los tiradores del Congreso mantienen más distancia, las cargas de la Estación recorren más espacio, los drones de Faroles se estabilizan al apuntar, el Túnel separa las alertas y el Caribe reduce las pausas. En Difícil, los jefes añaden un ataque en su fase final. En Arcade extremo, lo añaden desde la segunda fase. Cada ataque mantiene un aviso propio y la salud no aumenta por dificultad. Se mejoró el contraste de la franja del Capataz.

`DifficultyCampaign.tscn` dio DIFICULTAD_B3 0 con y sin ventana en Godot 4.7.2. Pasaron las pruebas de menú y carga y las regresiones del Capataz y Senador Eterno. Se revisaron capturas del selector a 960×540 y maximizado, y del aviso del Capataz en la Estación. Las pruebas de combate cubrieron los cinco encuentros por separado.

Siguiente tarea pendiente C1, base modular compartida para enemigos y NPC. En espera de autorización.

## Renovación 8.0 · B2 completado

Cargar partida reutiliza el selector de tres espacios, indica el destino y deshabilita los espacios vacíos. Cambiar de espacio guarda el anterior y registra el seleccionado como activo antes de iniciar el nivel. Si falla la escritura, la partida activa y el archivo se conservan. Continuar recupera el último espacio activo y su punto de control. Si no hay punto de control, abre el nivel alcanzado o muestra el mapa cuando la campaña ya terminó.

`LoadCampaignSlots.tscn` dio CARGAR_B2 0 con y sin ventana en Godot 4.7.2. Se comprobó la recarga del último espacio, el cambio de personaje, nivel, vidas, economía y dificultad, y el retorno de foco. Pasaron las regresiones de `CampaignSlots` y `MenuOcaso`. Se revisaron capturas del selector a 960×540 y maximizado, y del nivel 2 tras restaurar el punto de control.

Siguiente tarea pendiente B3, interfaz de dificultad y ajustes de patrones por nivel. En espera de autorización.

## Renovación 8.0 · B1 completado

Nueva partida ofrece tres espacios independientes. Cada ficha muestra personaje, nivel alcanzado, dificultad, créditos, tiempo y progreso. Cada espacio conserva su propio avance e inventario. Audio y controles son preferencias generales. Reemplazar exige confirmación y solo escribe al confirmar el personaje.

El formato anterior se migra al espacio 1 y se conserva intacto en `campaign.cfg.legacy`. La escritura temporal y `campaign.cfg.bak` protegen contra fallos. Para recuperar el esquema anterior, conservar una copia del archivo nuevo y restaurar el contenido de `.legacy` en `campaign.cfg` con el juego cerrado. El tiempo previo a B1 aparece como «Sin registro».

Se añadieron `CampaignSlotStore.gd` y `NewGameSlots.tscn` con su script. Se integraron con `Campaign.gd`, `MainMenu.gd` y `CharacterSelect.gd`. En Godot 4.7.2, `CampaignSlots.tscn` dio ESPACIOS_B1 0 con y sin ventana, usando guardados de prueba aislados. Se verificaron migración, reemplazo, cancelación, fallo de escritura, recuperación y creación desde el menú. Pasaron `MenuOcaso` y `Market`. Se revisaron capturas a 960×540 y con ventana maximizada. La prueba `Caribe` mantuvo el fallo heredado del panorama de N1: comprueba una ruta de disco y El Congreso genera la textura de la ventana en memoria.

Siguiente tarea pendiente B2, Cargar partida por espacio y Continuar desde el último usado. En espera de autorización.

## Renovación 8.0 · A2 completado

Multijugador permite iniciar Combate 1 vs. 1, elegir combatientes con el selector existente y elegir arena por separado. Plaza del Ocaso es la arena inicial. Los Faroles usa dos terrazas transitables con coberturas simétricas y bordes iluminados. El nuevo selector renderiza la geometría de cada arena. La selección se conserva entre rondas y revanchas durante la sesión, y los resultados permiten volver a elegir arena.

Se integraron `DuelStageSelect.tscn`, `DuelStageSelect.gd` y `DuelStages.gd` con el menú, el selector de personajes y `DuelArena.tscn`. En Godot 4.7.2, `DuelStageFlow.tscn` dio DUELO_A2 0 con y sin ventana. Las regresiones de `MenuOcaso.tscn` y `ArcadeMatchMenus.tscn` pasaron. Se revisó el selector a 960×540 y maximizado, el combate en Los Faroles y las colisiones de ambas terrazas. Capturas en `.prototype-verification/renovacion-8/`. Godot informó recursos de audio todavía activos al cerrar algunas pruebas con el controlador Dummy.

Siguiente tarea pendiente B1, tres espacios de guardado y migración del guardado actual. En espera de autorización.

## Renovación 8.0 · A1 completado

JUGAR abre Modo Historia y Multijugador. Historia reúne Nueva partida, Cargar partida, dificultad, mapa y Mercado e Inventario. Cargar partida usa el guardado actual y se deshabilita si no hay partida. Multijugador conserva el duelo 1 vs. 1, el cooperativo local y LAN. Se reutilizaron el fondo, el tema de botones y las transiciones. Archivos actualizados: `scenes/MainMenu.tscn`, `scripts/MainMenu.gd` y la prueba `tests/MenuOcaso.gd`.

`MenuOcaso.tscn` dio MENU_CINE 0 con y sin ventana en Godot 4.7.2. Se comprobó el retorno del foco, la apertura del selector y de la sala LAN, y la continuidad de la reproducción del menú. Se revisaron capturas de los tres submenús a 960×540 y de Historia maximizada en `.prototype-verification/renovacion-8/`.

Siguiente tarea pendiente A2, navegación de duelo y selección de arena. En espera de autorización.

## Renovación 8.0 · Módulo 0 completado

Línea base registrada en `ROADMAP_8.md`. Respaldo del proyecto en `.prototype-verification/renovacion-8/Videojuego-Colombia-2026-11-25-modulo-0.zip`. Incluye el código, las escenas, el arte y la documentación. Los guardados locales de Godot quedan fuera del respaldo.

Se comprobó la línea base con `CongressArt.tscn` y `HeroShots.tscn` en Godot 4.7.2. Siguiente tarea pendiente A1, reorganizar JUGAR en Historia y Multijugador tras recibir «Continúa».

## Ajuste puntual · Abelardo y El Congreso

`Player.gd`, `Player.tscn` y `manos_agarre.png` sincronizan el fusil con ambas manos y el cañón con la salida del proyectil en reposo, carrera y aire. `CongressPresentation.gd` alinea el mobiliario con el suelo, integra las vistas en sus marcos y elimina estructuras decorativas que competían con las plataformas.

`CongressArt.tscn` y `HeroShots.tscn` pasaron con y sin ventana, con cero fallos. Se revisaron capturas del agarre y de varias zonas del Congreso en `.prototype-verification/`. Las comprobaciones cubren puntos concretos del recorrido.

## Pulido de armas y disparos

Los tres protagonistas disparan sin abandonar las poses de ascenso y caída. El fusil articulado de Abelardo sigue el agarre y las bocas dibujadas de Petro y Uribe tienen un anclaje por fotograma y orientación. Se conserva el lienzo de 80 × 80 y la escala del personaje al disparar.

Se integraron siete sprites de armas, detalles de cañón, cuerpo y estela del proyectil, destello de salida y chispa de impacto. `HeroShots.tscn` dio DISPAROS 0 con y sin ventana en Godot 4.7.2. Se verificaron los fotogramas aéreos de ambos sentidos, disparo quieto y en carrera, y una colisión real con el terreno. Capturas revisadas en `.prototype-verification/*-{jump,fall}-*.png` y `pulido-impacto.png`.

## Corrección de disparos · Abelardo y Petro

El disparo estático de Abelardo usa cuatro poses nuevas de 80 × 80 con los pies anclados y el retroceso aplicado al fusil. El tiro aéreo conserva sus fotogramas anteriores. Petro usa seis posiciones de boca medidas en el atlas de carrera, espejadas con la orientación. Los proyectiles y el destello parten de la misma posición.

`HeroShots.tscn` dio DISPAROS 0 con y sin ventana en Godot 4.7.2. En El Congreso se verificaron los seis fotogramas de Petro en ambos sentidos y el disparo estático de Abelardo. Capturas revisadas en `.prototype-verification/abelardo-disparo-estatico.png` y `petro-canon-{derecha,izquierda}.png`.

## Protagonistas premium · 6. Integración y pruebas

Los tres atlas de 80 × 80 y retratos de 128 × 128 se integraron al selector y al juego. Se conservaron el tamaño físico, el origen del proyectil, los atlas de respaldo y el diseño del selector. El fusil de Abelardo y su destello se alinearon con el nuevo agarre. Su disparo en carrera combina las nuevas poses de carrera con el rig y el retroceso existentes.

`RedesignedHeroes.tscn` y `ArcadeMatchMenus.tscn` dieron PROTAGONISTAS 0 y MENUS_PARTIDA 0 con y sin ventana en Godot 4.7.2. Se comprobaron márgenes de todos los clips, anclaje, escala, arma, habilidades y efecto de impacto del escudo. Se revisaron los tres personajes en El Congreso y el selector. Capturas en `.prototype-verification/*-premium-partida.png`, `abelardo-premium-disparo.png`, `arcade-selector.png` y `selector-premium-maximizado.png`.

## Protagonistas premium · 5. Uribe

Se empaquetaron las 36 poses desde el arte de alta resolución con el mismo tamaño, márgenes y anclaje que Petro. El escudo rodea la silueta y el destello de contraataque sigue el sentido del personaje. La maquinaria de Abelardo usa un sprite original con polvo y chispas.

## Protagonistas premium · 4. Petro

Se empaquetaron las 36 poses desde el original de alta resolución en celdas de 80 × 80. Se conservó la secuencia de las animaciones del juego y se refinó el arte de los corazones de la onda.

## Protagonistas premium · 2–3. Arte y animación de Abelardo

Se redibujaron 42 poses y se empaquetaron en `PremiumFrames.tres`. Marcha, carrera, salto, retroceso y derrota tienen poses propias. El fusil se sigue acoplando mediante el rig existente. El retrato se extrajo del arte original a 128 × 128.

## Protagonistas premium · 1. Márgenes y anclaje

El empaquetado anterior limitaba ancho y alto por separado. El nuevo formato reserva bordes transparentes en celdas de 80 × 80 y normaliza el apoyo a la fila 74, conservando la escala en partida. Se mantienen los atlas anteriores como respaldo.

## Selector de personajes · Rediseño cinematográfico

`CharacterSelect.gd` reemplaza las tres tarjetas por una vista central de cuerpo completo, carrusel de retratos, estadísticas y una vista previa de habilidad. Reutiliza los SpriteFrames originales, escala entera en pantalla con Nearest, y la panorámica colombiana con iluminación, partículas y movimiento ambiental. Conserva campaña, cooperativo y duelo.

`ArcadeMatchMenus.tscn` dio MENUS_PARTIDA 0 con y sin ventana en Godot 4.7.2. Verificó navegación con teclado, ratón y mando simulado, reproducción de la habilidad, miniaturas, cuatro perfiles para duelo y ajuste entre 960×540 y 2560×1080. Capturas revisadas en `.prototype-verification/selector-premium.png` y `.prototype-verification/selector-premium-maximizado.png`. Mando físico pendiente.

## Protagonistas · Uribe y verificación conjunta

Uribe usa un atlas original de 36 poses en celdas de 40 × 40 con la misma ancla que Petro. Ambos retratos se aplicaron al selector, al HUD de campaña y al resultado del duelo. La marcha reutiliza las poses de carrera a menor velocidad. Se conservaron estadísticas, habilidades y controles.

`RedesignedHeroes.tscn` dio PROTAGONISTAS 0 en Godot 4.7.2 con y sin ventana. Se revisaron las capturas de ambos personajes en El Congreso con las habilidades activas. La prueba confirmó la carga de los atlas, marcha, carrera, salto, disparo con retroceso, habilidad, daño, derrota, victoria y el atlas original de Abelardo. Godot conservó avisos de recursos al cierre.

## Protagonistas · Petro

Petro usa un atlas original de 36 poses con transparencia en celdas de 40 × 40, ancla de pie alineada con Abelardo y retrato de la misma ilustración en el selector. `CrewArt.tscn` confirmó la carga del atlas en Player y la de Abelardo desde su archivo original. Sigue Uribe.

## Audio del menú · Cumbia integrada

`assets/audio/cumbia menu.mp3` sustituye la referencia pendiente del menú. Arranca en bucle con un volumen de fábrica cercano al 35 %, continúa entre menús y recupera la posición al regresar de una partida. Las pistas de nivel y los controles de volumen se conservan. `CampaignMusic.tscn` dio MUSICA 0 en Godot 4.7.2 en modo headless.

## Audio del menú · Cumbia original pendiente

El tema sintetizado archivado dura 60 segundos. La sesión carece de herramientas verificadas para producir una cumbia instrumental de 2 a 3 minutos con el acabado solicitado. Se conserva la integración para el WAV autorizado de «Colombia, tierra querida» y el audio actual de las partidas.

## Interfaces y experiencia de usuario 2.0 · Módulo D

- Validación final en Godot 4.7.2. Las seis pruebas headless terminaron con 0 fallos (`ArcadeButton`, `Market`, `ArcadeOverlays`, `MenuOcaso`, `LevelMap` y `ArcadeMatchMenus`). Las ejecuciones con ventana también pasaron. Se probó navegación, enfoque al volver, confirmación y reversión de pantalla, compras en archivo aislado y encuadre desde 960×540 hasta 2560×1080. La navegación por submenús conserva la transición musical activa.
- La revisión visual corrigió rótulos de victoria, el campo de puerto y la selección exclusiva de pestañas al usar el botón A. Las capturas de inicio, mercado, inventario, estadísticas, pausa, configuración, victoria, selector, mapa y LAN están en `.prototype-verification`.
- Quedan por validar con hardware una sesión LAN entre equipos, un mando físico y la escucha directa de los efectos. El controlador Dummy comprobó el disparo de la moneda. Algunas ejecuciones conservaron avisos de caché gráfica restringida y recursos al cierre con salida 0.

## Interfaces y experiencia de usuario 2.0 · Módulo C

- El tema arcade se aplicó a inicio, Jugar, mapa, dificultad, opciones, controles, galería y selector de personajes, multijugador y sala LAN, pausa, confirmación de pantalla, victoria, resultados del duelo y Game Over. Los desplegables, interruptores y deslizadores conservan sus controles nativos con el tema compartido.
- Se conservaron fondos, acciones y progresión. Volver restaura el foco de origen en los submenús y el foco inicial de los resultados es navegable con teclado.
- Las pruebas de cada grupo pasaron en Godot 4.7.2. Siguiente módulo D: cierre de la validación conjunta, compras, capturas y escalado.

## Interfaces y experiencia de usuario 2.0 · Módulo B

- Mercado, Inventario y Estadísticas usan pestañas con selección persistente, tarjetas adaptables y saldo e historial fijos. Se conservaron el fondo, los costes, los rangos y las reglas de guardado. Las compras actualizan la tarjeta y muestran confirmación con sonido de moneda y bloqueo breve de repeticiones.
- `tests/Market.tscn` dio MERCADO 0 con y sin ventana. Probó saldo, persistencia en archivo aislado, foco, compra duplicada, rango máximo, pestañas y encuadre hasta 2560×1080. Siguiente módulo C: aplicación a los menús activos.

## Interfaces y experiencia de usuario 2.0 · Módulo A

- Completado el tema compartido `assets/ui/arcade/ArcadeTheme.tres` y el componente `scripts/ui/ArcadeButton.gd`. Incluyen marcos e iconos originales en pixel art, seis estados y respuesta animada de 140 ms. `Sound.gd` incorpora dos señales de interfaz en el bus Interfaz.
- `tests/ArcadeButton.tscn` dio BOTONES 0 en Godot 4.7.2 con y sin ventana. Se comprobaron ratón, Enter, Tab, cancelación, selección persistente, foco al reordenar y encuadre a 960×540, 1920×1080 y 2560×1080. Las capturas `.prototype-verification/botones-arcade.png` y `.prototype-verification/boton-arcade-presionado.png` se revisaron visualmente. Se verificó el disparo de los sonidos con el controlador Dummy. El mapa pasó su prueba de regresión MAPA 0, incluido el botón A simulado con su navegación existente.
- Punto de continuación tras la revisión visual: módulo B, mercado adaptable, inventario y estadísticas. Después siguen C, aplicación a los menús, y D, validación integral, incluida la prueba con mando físico y la comprobación auditiva.

## Mapa de campaña · Revisión de errores

Se corrigieron dos fallos en LevelMap.gd. Las áreas clicables se ajustan al nodo y su etiqueta, incluida la separación entre Congreso y Plaza. Al subir desde Mercado o Volver con un nivel bloqueado seleccionado, el foco regresa a ese nodo.

LevelMap.tscn dio MAPA 0 en Godot 4.7.2 con y sin ventana. Verificó fichas, accesos a los cinco niveles, mercado, regreso, foco con teclado, clics de Congreso y Plaza, cuatro resoluciones y ventana maximizada. Captura en .prototype-verification/mapa-revision.png. Mando físico pendiente de validar.

## Mapa de campaña · Geografía colombiana

Se añadió assets/ui/mapa_colombia_geografico.png con silueta y ríos de Natural Earth 1:50m de dominio público. Se generó mediante tools/draw_campaign_map.py a partir de ne_50m_admin_0_countries.geojson y ne_50m_rivers_lake_centerlines.geojson del repositorio nvkelso/natural-earth-vector. El relieve y el color de las regiones son interpretaciones artísticas. El encuadre incluye el territorio continental y las islas costeras dentro de sus límites.

LevelMap.gd proyecta las referencias aproximadas de Bogotá, Tunja, Medellín, La Línea y Cartagena. Las rutas de campaña son ficticias. Acortó las etiquetas, enmarcó la vista previa y mejoró la lectura de la ficha. Conserva la escena contenedora, la progresión y la navegación.

LevelMap.tscn comprobó las cinco anclas en tierra, estados, fichas, acceso al selector correcto, Mercado, Volver, flechas y botón A simulado. Resultado MAPA 0 en Windows con Godot 4.7.2. Pruebas de tamaño a 960×540, 1280×720, 1920×1080 y 2560×1080, además de maximización. Captura en .prototype-verification/mapa-campana-geografico.png. Mando físico sin comprobar.

## Mapa de campaña · Rediseño

LevelMap.gd dibuja una carta de Colombia con relieve, ríos y regiones, ruta punteada de progreso, nodos compactos con estados y distintivo de jefe. La ficha derecha muestra el panorama, objetivo, dificultad, estado y recompensa de cada misión. Se reutilizan los cinco panoramas existentes. JUGAR conserva la selección de personaje, MERCADO abre la tienda y VOLVER regresa al submenú. MainMenu.tscn ajusta únicamente el tamaño inicial del nodo Levels.

LevelMap.tscn pasó en Godot 4.7.2 en modo headless y gráfico. En Windows se verificaron los cinco destinos, los estados, las fichas, las flechas, el botón A simulado, las tres acciones, el encuadre a 960×540, 1280×720, 1920×1080 y 2560×1080 y la maximización. Captura en .prototype-verification/mapa-campana-nuevo.png. El mando físico queda sin comprobar.

## Fase 3.2 · Empalme, comportamiento y rótulos

La cámara del recorrido se limita a N5 hasta el acceso. La cortina cubre el traslado del equipo y el cambio de límites a la plaza. El jefe adapta los ataques a distancia y altura, evita repetir la apertura, modifica salvas si se destruyen los altavoces y busca nuevas posiciones entre tandas. Los rótulos del mundo y encabezados de nivel del HUD se ocultaron, así como el texto encima de las barras de los jefes. Se conservan datos de combate, objetivos funcionales, barras y avisos visuales.

Caribe.tscn dio CARIBE 0 en Godot gráfico. Se revisaron las capturas caribe-corregido-5860.png y plaza-fase-3.png. Pasaron la exclusión de la plaza antes de llegar, el traslado cubierto con cámara confinada, la variedad por fase y la recompensa. La ejecución usó posiciones controladas; sigue pendiente evaluar el equilibrio con una partida manual. Persiste el aviso de objetos y recursos al cierre.

## Fase 3.2 · Arena y control de calidad

La Plaza del Discurso tiene una panorámica original generada con imagegen: plaza caribeña ficticia, tarima, atril, balcones y megáfonos. Se montó como escena separada al final de N5 para compartir vidas, carga, HUD, guardado y resultado. El acceso se cierra tras entrar, la introducción se puede omitir a partir del segundo intento y la plaza oscurece con cada fase. Dos balcones, dos coberturas y dos altavoces destructibles incorporan superficies visibles con colisión.

El Megáfono Supremo alterna sectores, ráfagas, documentos y golpes anunciados en F1, barridos y salvas en F2, y ataques combinados y lluvia en F3. Los altavoces destruidos sustituyen ciertos ataques. El núcleo se ilumina en recuperación y amplifica el daño. La derrota elimina los proyectiles propios, encadena explosiones y muestra la retirada cómica. Campaña concede una sola vez los 15.000 puntos por evento.

Caribe.tscn dio CARIBE 0 en headless y Windows. Se comprobaron los doce vigías, el vuelo, la plataforma, el checkpoint oculto, la transición, el cierre, la omisión posterior, las tres formas, el daño con la potencia base de cada protagonista, el altavoz destructible y la recompensa única. Captura gráfica revisada en .prototype-verification/plaza-fase-3.png. El recorrido usa posiciones de prueba y el daño se ensaya de forma dirigida. Pendientes la partida manual completa, la victoria manual con los tres protagonistas, el equilibrio de 3–5 minutos y una sesión LAN. El ensayo gráfico mantiene un aviso de cuatro objetos y dos recursos al cerrar.

Música del menú pendiente del archivo autorizado WAV en assets/audio/colombia_tierra_querida.wav. Se comprobó la ausencia del archivo y se conserva la integración con bucle, fundidos, volumen y silencio mientras falte.

## Fase 3.2 · Plaza independiente y combate

PlazaDelDiscurso.tscn se monta al final de N5. El mismo estado de nivel enlaza el trayecto, cierre de acceso, checkpoint interno y recompensa. La plaza tiene panorámica original, tarima, balcones, reflectores y anochecer según la fase. El jefe incorpora ciclos de ataques, desplazamiento entre sectores, reposo y núcleo iluminado. Pendiente prueba integrada.

## Fase 3.2 · Ajustes de la ruta N5

Los cuatro puntos de reaparición se anclaron al piso físico y se redujo la altura máxima de la grúa del último salto. Pendiente validarlos junto con la transición a la plaza.

## Fase 3.2 · Checkpoints discretos

Se retiró el arte del componente compartido y las decoraciones que lo volvían a mostrar. Siguen activos el área, el marcador de reaparición y el guardado.

## Fase 3.1 · Control de calidad del Caribe y audio

**Arte.** Se integró una panorámica horizontal única de Cartagena y seis piezas originales de imagegen: piedra, balcón, cubierta de grúa, palma, caja de fruta y barril. Cielo, mar lejano, arquitectura, superficies y palmas se componen a distintas profundidades. El revestimiento de las plataformas toma posición, ancho y altura de contacto del colisionador. Se revisaron capturas comparativas de la calle, el puerto, un vigía de balcón y la plaza del jefe. Comparativa en .prototype-verification/caribe-calidad-comparativa.png.

**Física.** Caribe.tscn comprobó durante la ejecución gráfica que los 12 vigías terrestres coincidían con el colisionador y la superficie visible y que los dos voladores conservaban vuelo. También verificó plataforma móvil, destrucción de puesto, tres formas del jefe, victoria y premio. Los puntos de interés se recorrieron colocando al jugador en posiciones de prueba, sin una partida manual completa.

**Audio de menú.** La pista autorizada aún falta. Sound.gd espera assets/audio/colombia_tierra_querida.wav. Hasta que exista, el menú queda en silencio. El reproductor conserva posición para el retorno al menú y usa un fundido de salida antes de iniciar la siguiente pista, con volumen inicial de aproximadamente 35 % a partir de los ajustes de fábrica. Se conservaron las pistas archivadas, las cortinas y los buses.

**Pruebas de audio.** Coincidencia byte a byte con el respaldo para metal_1–metal_4. CampaignMusic.tscn comprueba carga de las pistas durante la partida, bucles, buses, reproductor único y silencio del menú sin el archivo autorizado. La ejecución con WASAPI verifica que el controlador inicia y que Godot reproduce estos recursos. La escucha humana y la reproducción de la canción quedan pendientes de disponer del archivo autorizado. La verificación final headless devolvió CARIBE 0 sin errores de script tras corregir un nombre de variable compartido con TacticalEnemy. Consultar caribe-calidad-final.log y audio-original-windows.log.

## Fase 3.1 · Apoyo de enemigos terrestres

Los vigías terrestres se configuraron con gravedad y detección en el terreno de N5. La física anterior sólo patrullaba en horizontal. La corrección usa el pie del colisionador y sigue plataformas móviles. Los dos voladores mantienen su lógica. N5 arranca en headless. La validación de los 12 vigías y de las superficies nuevas se registra arriba.

## Fase 3.1 · Audio original identificado

El respaldo confirma la selección anterior y la coincidencia byte a byte de metal_1–metal_4. N5 reutiliza metal_4 porque aún no existía en la versión respaldada. Los temas nuevos quedan archivados. Siguiente tarea: corregir el apoyo de los vigías.

## Fase 3 · Remodelación visual N1–N4 y verificación final

N1 conserva los interiores del Congreso y abre vistas andinas en sus ventanales. N2 incorpora un panorama colonial y follaje con movimiento sobre la plaza y estación existentes. N3 suma una ladera nocturna con luces y niebla detrás de las fachadas, y movimiento en las enredaderas. N4 incorpora un fondo de túnel iluminado y variantes de galería. Los panoramas originales se generaron con imagegen y se integraron en las capas de arte existentes. Los objetos interactivos y la geometría de juego de N1 a N4 se conservaron.

La prueba Caribe.tscn pasó en Windows con CARIBE 0 después de la restauración musical, la creación de N5, el jefe y la remodelación. Además de N5 verificó los cuatro panoramas y el botón de avance de N4 a N5. La prueba recorre puntos de interés mediante posiciones controladas y no sustituye una partida manual de principio a fin. Capturas en .prototype-verification/panoramas-n1-n4.png, caribe-zona-*.png y caribe-jefe-f*.png. El ensayo gráfico registró cuatro instancias y dos recursos pendientes al cierre.

Punto de continuación: probar N5 de principio a fin con controles humanos para ajustar dificultad y revisar la retención de recursos al cerrar. Escena scenes/Level5.tscn, encuentro scripts/MegafonoSupremo.gd y prueba tests/Caribe.tscn.

## Fase 3 · Megáfono Supremo integrado

N5 termina con la parodia ficticia de Polo Polo. Tres atlas originales transparentes muestran atril, plataforma y robot. Hay avisos, generador vulnerable, humo, explosiones y retirada en el atril. Se concede la recompensa de 15.000 puntos de final de campaña. Caribe.tscn obtuvo CARIBE 0 en Windows con los cinco encuadres y las tres formas durante la partida, y comprobó mapa, migración, perfiles, checkpoint, plataforma, destrucción y victoria. Se observó el aviso de recursos al cierre. La actualización visual posterior está registrada arriba.

## Fase 3 · Ruta de nivel 5

El Caribe de los Discursos carga en Godot. Cinco zonas costeras, plataformas móviles, cuatro checkpoints, combate, suministros y medallas de rutas altas. El mapa añade N5 y el final anterior desbloquea la nueva misión, también en partidas antiguas que completaron N4. Siguiente tarea: integrar el jefe definitivo de la plaza y comprobar el recorrido junto con guardado, victoria y créditos.

## Fase 3 · Música restaurada

N1 a N4 recuperan metal_1 a metal_4 durante toda la partida. Menú, Victoria y Game Over mantienen sus temas nuevos. Se conservan fundidos, bucles, buses, archivos nuevos y pista del duelo. El tema Caribe preexistente se reserva para N5. CampaignMusic devolvió MUSICA 0 en Godot headless. Siguiente tarea: integrar la ruta costera de N5.

## Fase 3 · Módulo A · Renovación musical

Se integraron nueve composiciones originales en assets/audio/campana. El menú tiene un tema instrumental, N1 bambuco arcade, N2 joropo con arpa, cuatro y maracas sintetizados, N3 percusión y ambiente amazónico, N4 flauta con sintetizador andino y N5 fusión de cumbia y vallenato. Jefes tienen su tema de combate y Victoria y Game Over sus cortinas de una sola reproducción. El tema Caribe queda asignado al índice 5 para la futura escena. Las pistas se renderizan en estéreo mediante tools/compose_arcade.py con síntesis original, sin grabaciones de terceros.

Sound.gd aplica fundidos cruzados y conserva los buses independientes de música y efectos. La entrada al jefe, la victoria y Game Over se conectaron a los eventos existentes. El duelo conserva su pista original.

tests/CampaignMusic.tscn pasó en Godot 4.7.2 en modo headless y en Windows con WASAPI (MUSICA 0). Verifica selección de pistas, bucles configurados, fundido, buses independientes, entrada al jefe, victoria, derrota y pista del duelo. El ensayo headless repitió el aviso anterior de objetos y un recurso al cerrar. No se evaluó la mezcla mediante una escucha humana.

Módulo A cerrado. Módulos B, C y D quedan pendientes de solicitudes posteriores.

## Fase 2 · Senador Eterno en Los Faroles

El primer jefe principal pendiente activo en la ruta, tras el Capataz de N2, recibió un atlas original HD pixel art transparente, con 74 fotogramas en nueve clips. El arte se generó con imagegen a partir de un atril-reloj parlamentario colombiano con pinzas y patas de pistón. Se integraron tres patrones exclusivos, avisos, reloj expuesto con daño adicional, barra por fases, humo y explosiones en cadena. Se mantuvo el pago de 7.500 puntos de jefe principal.

La prueba tests/SenadorReloj.tscn pasó en Godot 4.7.2 headless y Windows. Verificó el atlas dentro de Los Faroles, entrada, tres avisos y clips de ataque, vulnerabilidad, derrota, victoria y economía. Capturas en .prototype-verification/senador-f1.png a senador-f3.png. Persiste el aviso previo de recursos al cerrar el ensayo gráfico.

Siguiente jefe activo pendiente en la ruta actual: Gran Manipulador (N4). Don Contrato queda pendiente para la ampliación de la campaña.

## Versión vigente · Menú de cine colombiano

**Última tarea completada.** Se eliminó la respuesta del fondo al cursor. PlazaDelOcaso ahora es un TextureRect estático con escala proporcional y recorte centrado. El menú adopta acuarela y tinta de animación de los años treinta, con plaza colonial, montañas, banderas y dos figuras originales de café y mochila. Cuatro opciones centradas, tinta oscura, selección roja y transición breve en los controles.

**Recurso.** assets/ui/menu/plaza_cine_colombiano.png, generado con imagegen integrado. Especificación usada: plaza colombiana en acuarela sobre papel marfil envejecido, iglesia colonial a la izquierda, balcones a la derecha, montañas andinas, banderas, centro despejado y figuras originales de grano de café con tiple y mochila con sombrero, estética de cel animation de los años treinta. El fondo anterior queda conservado. Los controles emplean SystemFont con Cooper Black y Georgia como familias solicitadas al sistema.

**Pruebas.** tests/MenuOcaso.tscn terminó con MENU_CINE 0 en headless y Windows/ANGLE. Verificó fondo fijo ante eventos del mouse, escala proporcional, cuatro opciones, CONTINUAR desactivado sin partida, tamaños 1280×720, 1024×768 y 2560×1080, maximizar/restaurar y navegación JUGAR/OPCIONES/Volver. Captura revisada en .prototype-verification/menu-cine-maximizado.png. Logs menu-cine-headless.log y menu-cine-windows.log. Persisten los avisos conocidos de dos objetos y un recurso al cerrar el ensayo gráfico.

**Estado.** Esta petición está completada. Los registros inferiores corresponden a versiones anteriores.

## Último módulo cerrado · Menú Plaza del Ocaso

**Última tarea completada.** Integración y validación del fondo original assets/ui/menu/plaza_del_ocaso.png con scripts/PlazaDelOcaso.gd, parallax, aves y hojas, y cuatro botones centrados de madera y oro. Se reutiliza la navegación de MainMenu. Fondo generado mediante imagegen integrado con la especificación de plaza colonial al atardecer, iglesia lateral, montañas andinas, bandera colombiana, empedrado mojado y espacio central para controles.

**Pruebas realizadas.** tests/MenuOcaso.tscn devolvió MENU_OCASO 0 en headless y Windows/ANGLE. Comprobó botones, CONTINUAR desactivado sin partida, ambiente activo, límites y centrado a 1280×720, 1024×768 y 2560×1080. En Windows también verificó maximizar/restaurar y el recorrido JUGAR/OPCIONES/Volver. Captura revisada en .prototype-verification/menu-ocaso-maximizado.png. Logs menu-ocaso-headless.log y menu-ocaso-windows.log en la misma carpeta. El ensayo usa una ruta de guardado de prueba.

**Estado actual.** Menú terminado. No hay trabajo pendiente en este módulo. Los registros siguientes son históricos. La ampliación amazónica N3 continúa pendiente para una próxima tarea de campaña.

## Versión vigente · personajes clásicos y menú

Abelardo, Petro y Uribe usan otra vez sus sprites, animaciones y retratos del proyecto original. El menú mantiene cuatro acciones sobre la plaza animada y añade botones más anchos, indicadores de foco, sonido de navegación y fondo atenuado en los submenús. La prueba tests/CrewArt.tscn verificó las texturas originales y el recorrido Opciones → Volver en modo gráfico y headless. Paquete actual: .prototype-verification/build/Colombia-clasico.pck. Los apartados anteriores se conservan como historial.

**Última tarea anterior a la recuperación.** Godot empaquetó 25.346.480 bytes en `.prototype-verification/build/Colombia.pck`. La prueba gráfica anterior terminó con `RESULT 0` en `.prototype-verification/edition4-verification.log`. Incluye el dron radicador, Doctor Promesas, mercado, pantalla y cuatro escenarios de campaña.

**Última tarea completada.** El Capataz Mecánico está integrado en la plaza del nivel 2. Se verificaron el aviso de compactación, el salto que lo evita, el daño en la franja, la segunda fase y la recompensa de 2.500 puntos. Las pruebas headless y gráfica devolvieron CAPATAZ 0. El paquete nuevo `.prototype-verification/build/Colombia-capataz.pck` arrancó con Godot 4.7.2 en modo headless. El paquete anterior sigue disponible.

**Tarea actual al retomar.** Diseñar el recorrido amazónico del nivel 3 con plataformas móviles, checkpoint y la arena de Doctor Promesas. Mantener una ruta compatible para partidas que apuntan a Los Faroles. Empezar por `scripts/Campaign.gd`, `scenes/Level3.tscn` y `scripts/LevelMap.gd`. El diseño regional sigue pendiente de implementación.

**Siguientes tareas.** Validar el recorrido N3 de principio a fin, desarrollar las restantes regiones y minijefes, ampliar las ramas de mejoras y perfilar jefes y oleadas. La hoja de ruta está en [docs/DEVELOPMENT_ROADMAP.md](docs/DEVELOPMENT_ROADMAP.md).

**Restauración.** El respaldo `.prototype-verification/original-definitive-4.zip` contiene 1.081 archivos originales. No hay repositorio Git en esta carpeta.


## Integración de protagonistas

Se generaron tres atlas y se enlazaron al catálogo compartido por campaña, selector y duelo. Se añadió selección de pose para esquiva, deslizamiento y puntería. Validación realizada mediante tests/CrewArt.tscn. Se conservan los atlas anteriores y el perfil de la cuarta plaza cooperativa.

## Encuentro de N2

Capataz integrado en el nodo Boss de Level2. Conserva posición y escala de salud del guardado anterior. Pruebas completadas en tests/Capataz.tscn. Captura en .prototype-verification/edition4/capataz.png.

## 26 de noviembre de 2026 · Corrección 10.1

Se abrió la Corrección A para reconstruir el arte del nivel 7. Las rutas y la lógica del módulo 15 sirven como base para la verificación.

- Se integraron cinco panoramas originales con parallax y fundidos de transición, suelo por material, madera y metal sobre colisiones existentes, fauna y vegetación animadas y reflejos en el estero y el río.
- Godot 4.7.2, Compatibility en ANGLE, renderizó las cinco zonas a 960 × 540. Las capturas se hicieron con cámara posicionada por script y HUD oculto.
- La ruta integral automatizada pasó con 109,58 s simulados, 29 bajas, 3 vidas y 7.500 de recompensa. La prueba de rutas con dos embarcaciones, elevador y checkpoint pasó. Ambas emitieron una advertencia de recursos retenidos al cerrar las escenas de prueba. La carga directa del nivel y la sesión gráfica cerraron sin ese mensaje.
- Quedan para revisión humana la calidad artística, la legibilidad en combate a velocidad normal y el ritmo de las animaciones ambientales.

## 26 de noviembre de 2026 · Corrección B

Se inició la reconstrucción artística del Reino del Café sobre la estructura jugable del módulo 14.

Se integraron panoramas originales con parallax, suelos por material, plataformas y puentes, flora y fauna ambientales, personajes de oficio, Willys y maquinaria. Los enemigos regionales, el dron y los trapiches recibieron arte propio. Godot capturó las cinco zonas. CAFE_INTEGRAL 0 con enemigos y colisiones activos en 115,45 s simulados, 29 bajas y 2 vidas. CAFE_RUTAS 0. Las escenas de prueba reportaron recursos retenidos al cerrar. Pendiente de aprobación artística y revisión a velocidad normal.

## Corrección 10.2 · Nivel 1

El Congreso conserva su arquitectura monumental y recibe un piso pétreo original y luz interior ajustada. Se capturaron cuatro sectores con HUD. La ruta automatizada se detuvo en x=4892 incluso con la presentación desactivada.

## Corrección 10.2 · Nivel 2

Plaza y Estación incorpora un panorama andino en penumbra y pisos originales de adoquín y andén ferroviario, con transiciones por material. Se conservaron las fachadas, talleres, trenes y sistemas de transporte. Godot renderizó seis sectores con HUD. PLAZA_INTEGRAL 0 en 94,53 s y 33 bajas. La escena de prueba reportó un recurso retenido al cerrar.

## Corrección 10.2 · Nivel 3

MEDAYORK recibe cinco panoramas, pisos de ladrillo, hormigón y asfalto, plataformas ligadas a su colisión y un tren y una cabina originales. Se usaron los faroles, cajas y barriles ya disponibles. Las cinco zonas se capturaron con HUD. MEDAYORK 0 en 43,57 s, con diez bajas, tres vidas y prueba de cabina superada. La escena de prueba reportó un recurso retenido al cerrar.

## Corrección 10.2 · Nivel 4

BOGOTHAM incorpora cinco panoramas originales y superficies de adoquín, metal y asfalto con reflejos. El bus y la cabina conservan su movimiento. Se corrigieron el recorte de la cabina y la longitud de los apoyos al examinar las capturas. BOGOTHAM 0 en 87,22 s y BOGOTHAM_RUTAS 0.

## Corrección 10.2 · Nivel 5

El Caribe de los Discursos recibe panoramas costeros, superficies originales, grúas, oleaje integrado y civiles con poses propias. Se conservó la Plaza del Discurso. Godot capturó las cinco zonas con HUD. CARIBE_INTEGRAL 0 en 97,67 s con 34 bajas, tres vidas y tres fases del jefe. Se corrigió además un carácter suelto que impedía a Godot analizar ColosoLlano.gd. Sigue abierta la revisión visual de los personajes heredados y la validación manual integral de El Congreso.

## 29 de noviembre de 2026 · Revisión de gameplay

Se generaron 22 segmentos de video juego.mp4 en Revision_Gameplay, conservando el audio. H.264, 1280 × 720, 30 FPS; todos pesan menos de 20.000.000 bytes. ffprobe confirmó códecs, resolución, FPS y duración total de 19:59,87; una muestra confirmó legibilidad de la interfaz. El original se conservó.


## 29 de noviembre de 2026 · Auditoría para remodelación

Auditoría estática terminada con fuentes, pruebas y capturas existentes. Se inventariaron siete niveles, combate, mercado, versus, cooperativo local de cuatro plazas y LAN. Quedaron documentadas brechas de Android/Internet, rendimiento histórico y el recorrido automatizado detenido en x=4892. Se copiaron atlas y capturas existentes en `AUDITORIA_REMODELACION`; no se modificó código ni arte fuente. Se generó `AUDITORIA_REMODELACION.zip` únicamente con esa carpeta.

## 29 de noviembre de 2026 · Primer hito de versus

Respaldo íntegro en `.prototype-verification/estable-antes-hito-versus.zip`. Versus local para 2–4, con equipos, todos contra todos, selección por plaza, mandos, reglas de ronda y revancha. Plaza del Ocaso conserva su arte y recibe plataformas, encuadre dinámico y HUD compacto. El combate añade cadena de tres golpes, ataque aéreo, guardia con abajo + deslizar, contra al inicio de la guardia y retroceso diferenciado. Duque y Cepeda tienen entradas reservadas en Roster pendientes de arte validado.

Godot 4.7.2 aprobó los recorridos de los siete niveles, guardado, dificultad, menú y pruebas de versus. La ruta original de El Congreso se detuvo en x=4892 al apuntar desde la plataforma hacia un rival en el suelo. La ruta de prueba ajustada bajó primero y completó el nivel en 36,98 s simulados. HeroShots reproduce los mismos diez fallos de alineación en el respaldo y en el proyecto actual. Persisten advertencias de recursos retenidos al cerrar algunas pruebas. Mandos físicos pendientes.

Medición gráfica en Intel HD 520 con ANGLE, 1920 × 1080 y 120 cuadros. Congreso 60,00 a 60,01 FPS, P95 17,05 a 17,07 ms. Versus con dos 59,99 a 59,99 FPS, P95 16,89 a 16,96 ms. Versus con cuatro 59,98 FPS, P95 17,06 ms. Muestras cortas de escena, sin prueba de estrés. Capturas y grabación de combate ejecutado en Godot con entradas automatizadas en `Evidencia_Hito_Versus`.

## 29 de noviembre de 2026 · Remodelación nocturna

Duque y Cepeda jugables, tercera arena Beneficio Cafetero, CPU, entrenamiento, torneo local, combate de feria, diagnóstico de mandos y controles táctiles. Campaña y versus en sala privada verificados entre procesos locales. Se probó el descenso desde la Reserva de El Congreso y pasaron los recorridos de campaña. Windows x64 arrancó y el APK arm64 depurado se exportó con firma validada. Detalle en PROGRESO_NOCTURNO.md y artefactos en Entrega_Nocturna.

## Feria · integración de los cinco maestros
Verificadas las seis sumas de REFERENCIAS_MAESTRAS. Retratos derivados de los cinco diseños en menú, selector, presentación, HUD y victoria. Prisma conserva su imagen previa. Encuadre versus más cercano y pasarelas del cafetal texturizadas por tramos. La prueba aislada de Duque reutiliza los seis cuadros premium de carrera de Uribe a 10,5 fps. Conserva las gafas, entradas del cabello y perfil de Uribe; la zancada cambia poco. Descartada para producción. Los atlas de combate siguen siendo provisionales respecto al diseño maestro. Evidencia gráfica y exportación Windows en Evidencia_Maestros.

## Feria · remodelación visual de Beneficio Cafetero

Cámara de aproximación exclusiva del cafetal, HUD nuevo, pasarelas de madera dibujadas sobre sus colisiones, fondo atenuado, sombras de contacto y destellos al recibir daño. Se conservan atlas y diseños maestros (SHA-256 verificado). NightArena, VersusMilestone, DuelStageFlow y DuelBalance pasaron. Evidencia_Cafetero contiene comparaciones y grabaciones de Godot a 960 × 540 y 30 FPS con las mismas entradas, posiciones iniciales, perfiles y salud final en 1 contra 1 y cuatro jugadores.

## Entrega del 30 de noviembre · selector y fuente

Reproducción gráfica de los índices 4 y 5 fuera de rango y desbordamiento en CharacterSelect. El selector usa ahora los colores de los perfiles, acomoda ajustes en dos filas, valida el foco y previsualiza el disparo de Prisma. Los seis personajes pasan el recorrido de menú, combate, habilidad, derrota y revancha a 960 × 540, 1280 × 720 y 1920 × 1080. Véase Evidencia_Revision. Proyecto sin repositorio Git inicializado en la raíz.

## Parche externo Colombia · revisión 1

Aplicados ocho archivos con el manifiesto y respaldo SHA-256 en `.prototype-verification/Respaldo_Parche_Colombia_Revision1`. La política de firma impidió ejecutar APLICAR.ps1. Se siguió la alternativa del parche, conservando sus archivos originales en Parche_Colombia_Revision1. El selector local solo difería del original del manifiesto en formato de fin de línea y una línea en blanco.

Godot 4.7.2 verificó los seis personajes, las tres arenas, el HUD común y partidas de 2, 3 y 4 jugadores. Pasaron los recorridos gráficos a 960 × 540, 1280 × 720 y 1920 × 1080. Capturas y trazas en Evidencia_Parche_Revision1. Verificados los hashes de los diseños maestros. Git add en seco con metadatos temporales identificó 1903 candidatos y excluyó el paquete del parche y el respaldo. La raíz carece de repositorio Git local.

## Elenco oficial de cinco personajes

El selector y la sala LAN muestran Abelardo, Petro, Uribe, Duque y Cepeda. Se conserva el ID de guardado de cada personaje oficial y se usa Abelardo al cargar el ID histórico 3. Sus recursos exclusivos quedaron en `.prototype-verification/recursos-retirados-del-elenco`. Los diseños maestros pasaron la comprobación SHA-256.

Recorridos en Godot con cinco personajes, 2–4 jugadores, habilidades, derrota y revancha. Pasaron las pruebas de guardado anterior, cooperativo, torneo, entrenamiento con CPU y feria. Capturas y trazas en Evidencia_Elenco_Oficial.
Restaurada la presentación del menú anterior al parche. Las cinco fichas del selector muestran los diseños maestros de cuerpo completo.

## Remodelación R2

Hashes del paquete validados y respaldo en `.prototype-verification/estable-antes-R2`. Integrados el menú entregado, las tres arenas y los cambios de encuadre, IA y confirmación de impactos. Conservada la implementación local del elenco y del selector. Pasaron R2, ArcadeMatchMenus, los tres recorridos de RevisionMenuFlow, VersusMilestone, DuelBalance, guardados y LAN local. Capturas en Evidencia_Remodelacion_R2. Exportación Windows en Entrega_Remodelacion_R2 con arranque verificado.

## Menú retro

Portada con cinco acciones y submenús Jugar, Versus, Personajes y Opciones. Se reutiliza el diseño maestro de Abelardo en la portada. Las rutas de campaña, arena, cooperativo, LAN, galería y ajustes conservan sus acciones. MenuOcaso, RevisionMenuFlow, ArcadeMatchMenus, DuelStageFlow y LoadCampaignSlots terminan con cero fallos. Capturas antes y después y de los cuatro submenús en Evidencia_Menu_Retro.

## Restauración de la portada del menú

Retirado el arte de los combatientes de la portada y fondos de submenús. Reutilizados el fondo original disponible de la Plaza del Ocaso y los botones arcade. El fondo con mascotas no se localizó. Se agruparon las opciones bajo Jugar, Versus, Personajes, Opciones y Salir. La reasignación de teclas se mantiene en Controles.

## Remodelación R3

Verificados los hashes de base y archivos del paquete. Integrados por contexto los cambios de combo, guardia, CPU, HUD e iluminación. Se conservan la portada R3 con mascotas, las funciones locales de la galería y los cinco diseños maestros. Respaldo en `.prototype-verification/estable-antes-R3` con la exportación estable de R2 y los archivos afectados por el manifiesto.

Pasaron R3, R2, MenuOcaso, DuelStageFlow, LoadCampaignSlots, DuelBalance, VersusMilestone, ArcadeMatchMenus, RevisionMenuFlow, feria, cooperativo, torneo y LAN local de campaña y versus. Capturas en Evidencia_Remodelacion_R3. Exportación Windows y arranque verificados. Simulación Git con 1904 candidatos y exclusión de paquete, respaldo y entrega.

## Arte y combate R6

Respaldo previo e instalador Windows R3 en `.prototype-verification/estable-R3-antes-R6`. Integrados R5 y después R6 por tres vías con hashes verificados. R5 pasó también de forma aislada. Cinco atlas aprobados de 256 × 256 por celda activos en versus y previsualización, con campaña y portada original conservadas.

Grabadas cinco partidas en Godot a 960 × 540 y 30 FPS. En las cinco se registró el contacto en el segundo cuadro de cada ligero y del fuerte. Verificados guardia, fin de cadena, lanzador, aéreo, habilidad, selector y revancha. Pasaron LAN local de campaña y versus y las regresiones de disparos, guardados, táctil y modos locales. Evidencia en Evidencia_Combate_R6. Exportación Windows x64 en Entrega_Combate_R6.

R8 jugable y evidencias en Entrega_R8 y Evidencia_R8. Estado breve en R8_PROGRESO.md.

R8: combate aéreo verificado y seis clips recuperados. Detalles y límites en R8_PROGRESO.md.

R8: nueve clips de arma blanca recuperados y dos armas secundarias integradas. Registro en R8_PROGRESO.md.

R8: recargas R7 recuperadas, dos armas nuevas y HUD corregido. Detalles en R8_PROGRESO.md.

R8: 28 diseños equipables, ranura blanca persistente y sincronización LAN verificada. Detalles en R8_PROGRESO.md.

R8: paquete de cierre comprobado, selector estricto integrado y Windows x64 exportado. Detalles en R8_PROGRESO.md.

R8 estable. Alcance y pendientes en PENDIENTES_POST_R8.md.

R9: integrados siete escenarios y comprobada la coincidencia SHA-256 de los 13 panoramas aprobados. Verificados el cruce por los siete empalmes en solitario y cooperativo, la cámara y la restauración desde puntos de control R8 y R9. Las capturas y mediciones están en `Evidencia_R9`. Pendiente completar y cronometrar las siete partidas con combate antes de validar el mínimo de 120 s y exportar Windows.

## R9 Arte Cierre

Las siete escenas canónicas se activaron con el instalador en modo `--activate-staged --apply`. Se conservaron los 400 PNG del paquete, los 42 distritos y los siete recorridos de 31.600 a 39.000 unidades. Se ajustaron la cámara, los suministros del arsenal híbrido, los objetivos con objetos rompibles y los puntos de control de las arenas.

Godot 4.7.2 completó los siete recorridos automatizados con enemigos activos y jefes derrotados. El tiempo efectivo de desplazamiento y combate fue de 212,55 s en El Congreso, 211,42 s en Plaza y Estación, 225,88 s en Medayork, 260,90 s en Bogotham, 259,47 s en El Caribe de los Discursos, 200,30 s en El Reino del Café y 273,85 s en La Ley del Llano. Se usó el mercado del juego en los niveles 1, 4 y 5, y cooperativo local en el 6.

Pasaron las pruebas de daño, cámara, guardado, objetivos, progresión con equipo y sincronización LAN local. Se verificó el arranque de Windows x64 en `Entrega_R9_Arte_Cierre` y la carga de las siete escenas desde el PCK. Las capturas están en `Evidencia_R9_Arte_Cierre`.

Al migrar una partida anterior se conserva el equipo y se reubica al jugador en un punto equivalente. Los enemigos, objetos y progreso de objetivos del trazado anterior se reinician al entrar en el trazado nuevo.

## R9 Enemigos y dirección de color

Los siete escenarios usan sus recursos de Arte Cierre con gradación por capas, guiada por las referencias regionales. Los fondos bajaron de intensidad y los bordes transitables conservan el contraste. Se verificó que la geometría y la extensión de los recorridos coinciden con Arte Cierre.

Se sustituyeron los 119 enemigos de ruta por cuatro clases originales y los siete jefes por encuentros nuevos. Se corrigieron las apariciones de jefes como enemigos comunes y la altura inicial de los enemigos respecto del terreno. La tarjeta de entrada usa el paisaje y el nombre de cada región. El HUD separa vida y reservas, muestra las teclas configuradas y ofrece indicaciones de equipo y recarga.

Godot validó apoyo en el terreno, detección de jugadores, ataques, cierre de cada encuentro, daño, cámara, guardado y progresión. Los recorridos completos de El Congreso y Bogotham duraron 205,22 s y 217,10 s de juego efectivo con mejoras del mercado. Se revisaron 21 capturas de campaña en `Evidencia_R9_Oleadas`. Arrancó la exportación Windows x64 y se cargaron las siete escenas de su PCK.

## R9 Arte Pintado

Se instalaron las siete escenas canónicas y se conservaron los 21 PNG originales. Cada nivel usa tres pinturas completas a escala uniforme de 1,5. Se trasladaron los 119 enemigos, los siete jefes, las recompensas y los puntos de control a las rutas dibujadas. Se ajustaron las superficies de Estación y Bogotham sobre las escaleras, puentes y pasarelas de sus pinturas.

Pasaron la prueba estructural, los siete recorridos de geometría y cámara, los cambios de sector en cooperativo local, la reanudación, el daño y la progresión con equipo. Se completaron siete partidas automatizadas con enemigos activos y jefes derrotados. Se usaron mejoras y vidas del mercado.

| Nivel | Tiempo de partida | Juego efectivo |
| --- | ---: | ---: |
| El Congreso | 120,12 s | 97,03 s |
| Plaza y Estación | 145,37 s | 117,25 s |
| Medayork | 115,85 s | 96,57 s |
| Bogotham | 205,40 s | 173,97 s |
| El Caribe de los Discursos | 152,23 s | 125,88 s |
| El Reino del Café | 112,20 s | 95,42 s |
| La Ley del Llano | 124,77 s | 104,03 s |

Cinco niveles quedaron por debajo de 120 segundos efectivos en estas partidas. Las capturas de los 21 sectores se guardaron en `Evidencia_R9_Arte_Pintado`. La migración conserva el equipo y lleva los guardados anteriores al punto correspondiente del trazado nuevo y reinicia el estado de los encuentros de la ruta anterior.

La compilación Windows x64 de Entrega_R9_Arte_Pintado arrancó correctamente. Se comprobaron en su PCK las siete escenas canónicas, las posiciones revisadas de suministros y controles, los 21 PNG idénticos píxel a píxel y la exclusión de assets/levels/r9_extensos/.

## R9 Recursos Separados

Las siete escenas canónicas usan los 360 PNG del inventario en 42 distritos conectados. Se verificaron los PNG instalados por SHA-256, la continuidad de cámara en 35 empalmes, el tránsito en solitario y cooperativo, los guardados, el daño y la progresión. Las 21 capturas y la comparación de los empalmes en movimiento están en `Evidencia_R9_Recursos_Separados`.

Se midieron siete partidas automatizadas con Petro y mejoras del mercado. Los enemigos de ruta y los jefes estaban activos. Cada partida terminó con el jefe derrotado. El tiempo efectivo contabiliza los intervalos de desplazamiento o combate.

| Nivel | Tiempo de partida | Juego efectivo |
| --- | ---: | ---: |
| El Congreso | 237,33 s | 220,32 s |
| Plaza y Estación | 290,63 s | 273,40 s |
| Medayork | 254,10 s | 236,30 s |
| Bogotham | 271,67 s | 257,00 s |
| El Caribe de los Discursos | 312,02 s | 293,32 s |
| El Reino del Café | 273,35 s | 256,78 s |
| La Ley del Llano | 280,82 s | 262,98 s |

El ejecutable Windows x64 de `Entrega_R9_Recursos_Separados` arrancó correctamente. La inspección del PCK aislado confirmó las siete escenas, sus 360 texturas y la ausencia de las carpetas de arte de campaña `r9_extensos`, `r9_pintado` y `r9_continuo`. El paquete de Medayork incluye cables y carece de un sprite independiente para la cabina de teleférico de la referencia.

## R9 Corrección Directa

El instalador sustituyó las siete escenas canónicas por cuatro pinturas intactas por nivel. Se corrigieron las superficies y la salida del muelle de Caribe y se ubicaron las reservas de munición de Bogotham y Café en sus arenas. Pasaron la prueba estructural y los 21 cambios de sector con cuatro jugadores locales. Hay 28 capturas de Godot en `Evidencia_R9_Correccion_Directa`. No se ejecutó una sesión LAN.

| Nivel | Tiempo de partida | Juego efectivo |
| --- | ---: | ---: |
| El Congreso | 156,88 s | 140,97 s |
| Plaza y Estación | 163,10 s | 141,83 s |
| Medayork | 159,70 s | 134,75 s |
| Bogotham | 176,40 s | 155,63 s |
| El Caribe de los Discursos | 174,73 s | 153,32 s |
| El Reino del Café | 158,58 s | 139,05 s |
| La Ley del Llano | 177,28 s | 154,60 s |

Las partidas automatizadas usaron a Petro con mejoras del mercado y terminaron con el jefe derrotado en cada nivel.

Godot verificó las siete escenas desde el PCK aislado y el ejecutable Windows arrancó correctamente.

## Recuperación para entrega Windows

Se recuperaron las siete escenas de R8-estable, sus dependencias de arte y el encuadre de campaña. Se corrigió el límite de cámara al final de Caribe. Las escenas recuperadas usan los jefes regionales actuales y cinco enemigos regionales por nivel, además de sus encuentros específicos. Se mantuvieron las tres arenas versus validadas en R8 y los sistemas actuales de combate, armería, HUD y multijugador. La colisión de las rejas se desactiva al derrotar a sus guardias.

Se revisaron capturas de partidas en siete niveles y tres arenas. Pasaron las pruebas de daño, arsenal, combate aéreo, progresión cooperativa y versus. Se comprobaron los jefes y los resultados por tramos. La partida automatizada de Medayork completó el recorrido de principio a fin. Los otros recorridos completos quedan pendientes de validación manual.

## R10 · Enemigos regionales

El Rondador quedó guardado en el commit local `c53f297`. Ariete, Vigía y Bastión recibieron atlas transparentes con 32, 33 y 37 cuadros propios. La selección visual sigue las fases de carga, disparo, retirada, preparación y recuperación existentes. El bloqueo de Bastión es una postura de guardia y conserva las reglas de daño. Las derrotas nuevas se reproducen fuera del cuerpo para retirarlo del combate al mismo tiempo que antes.

La prueba de combate pasó en Godot y desde el PCK de Windows. Quedaron 12 capturas y un video de 25 segundos en `Evidencia_R10_Enemigos`. El ejecutable de `Entrega_R10_Enemigos` arrancó correctamente. Al terminar la grabación, Godot informó un recurso retenido durante el cierre.

## R10.3 · Siete jefes principales

Los cuatro enemigos comunes quedaron en el commit `706348b`. Los siete jefes principales tienen atlas propios de 63 cuadros transparentes cada uno. El Regente se integró primero y se ajustó su apoyo al suelo tras revisar su arena. Se ajustó el cuerpo del Tren Fantasma a la silueta de la locomotora y se mantuvo su zona de contacto. Los avisos, las fases, el ataque y la derrota reproducen cuadros propios desde los estados del encuentro.

Las pruebas se ejecutaron en las arenas de campaña. Los videos muestran los ataques del juego y usan impactos controlados para reproducir los cambios de fase y la derrota. Hay 21 capturas y siete videos en `Evidencia_R103_Jefes`. La compilación Windows está en `Entrega_R103_Jefes`. Godot volvió a advertir sobre un recurso retenido al cerrar algunas grabaciones ya guardadas.

El Arriero alterna dos animaciones de ataque sobre su proyectil raso existente, que es el mismo en ambos patrones de combate.

## R10.4 · Tres minijefes

El Articulado, la Despulpadora de Guardia y el Coloso del Llano tienen atlas propios de 64 cuadros transparentes por encuentro. Los estados de ataque, exposición del núcleo, daño, transición de fase y derrota usan los estados de combate existentes.

Las pruebas en las arenas reales pasaron con uno y dos jugadores locales. Se comprobaron el daño de área, el blindaje fuera de recuperación, el impacto de la pistola durante la ventana vulnerable y la apertura de cada portón al derrotar al minijefe. Se guardaron 15 capturas y tres videos en `Evidencia_R104_Minijefes`. La compilación Windows x64 está en `Entrega_R104_Minijefes`.

## R10.5 · Enemigos regionales

Se incorporaron 16 atlas independientes con 628 cuadros transparentes y se conservó el arte detallado de las otras 17 variantes. La presentación sigue la IA y los relojes de combate existentes. Se revisaron las 220 apariciones de enemigos en las escenas canónicas y se comprobaron ataque, reacción al daño y señal única de derrota de los 16 tipos renovados.

La advertencia de cierre de Movie Maker se reprodujo con `metal_1.wav` y su instancia `AudioStreamPlaybackWAV`. La misma prueba sin grabación, el arranque gráfico normal y los combates de minijefes sin grabación cerraron sin el aviso.

Pasaron las regresiones de los siete jefes y tres minijefes. El ejecutable Windows x64 arrancó y la prueba de enemigos pasó desde su PCK. Los siete videos y sus capturas están en `Evidencia_R105_Regionales`.

## R11.1 · Identidad e interfaces

La rama `R11-remodelacion-integral` parte de `R10-CIERRE`. ColombWar tiene nombre e icono propios en Windows. La ruta de partidas de Windows se conserva. La portada usa los marcos ornamentados con estados de ratón y mando, conserva la plaza y sus mascotas y comparte el tema con los selectores y pantallas de partida.

La entrada de misión se presenta sobre su ilustración original. El HUD de campaña utiliza una hilera inferior de tarjetas para tres y cuatro jugadores, muestra vida, energía, granadas, arma, munición y estado de habilidad, y conserva el espacio de juego en el modo individual. Las capturas de Godot están en `Evidencia_R111_Interfaz`.

Pasaron las pruebas de presentación para uno a cuatro jugadores, navegación, pausa y derrota, selección de personajes, interfaz LAN, resultados de versus y compras y equipamiento con un perfil limpio. Se revisaron capturas de Godot de la configuración de partida y pantalla, dificultad, audio, torneo, mapa, créditos, armería, mercado y victoria de campaña. El icono se comprobó desde el ejecutable Windows x64.

## R11.2 · Armamento

El catálogo híbrido define las velocidades y tiempos de vuelo del rifle y la pistola básicos con los valores que ya usaban los disparos. La armería muestra alcance estimado, daño base, cargador, reserva, cadencia, recarga, precio y efectos especiales a partir del mismo catálogo. El destello adicional sigue el color del arma. La prueba de mercado carga su propio guardado antes de comprar para que el resultado sea independiente del perfil abierto.

Pasaron las pruebas de campaña, combate aéreo, versus y mercado. En el rifle modular, el disparo vertical y diagonal todavía usa el origen auxiliar de la trayectoria porque esas posturas no están resueltas en el arte aprobado. Queda la revisión visual de agarre y alineación por protagonista y arma.

## R11.3 · Sonido de combate

Los golpes con contacto tienen una señal distinta de los fallidos y las habilidades de los cinco protagonistas usan sonidos propios a partir de los recursos existentes. El limitador maestro se comprobó en Godot con una mezcla de estrés de ocho voces. El pico pasó de +6,54 dB a −2,10 dB en esa ejecución, con techo de −1 dB. La prueba de equilibrio de versus pasó sin fallos.

## R11.4 y R11.5 · Progresión y multijugador

Pasaron la transición automatizada de los siete niveles en cooperativo y el flujo de selección de arena, rondas y revancha local. La prueba LAN ahora deja que el invitado reciba el estado del rifle antes de cambiar las tres ranuras y contempla la salida del anfitrión. En dos procesos por modo pasaron la sincronización de munición, arsenal y movimiento para cooperativo y versus, incluida la siguiente ronda de versus.

## R12 · ColombWar v0.2.0-rc1

La candidata para Windows x64 arranca con el PCK separado. Desde el PCK se comprobaron los siete niveles con sus jefes activos, las tres arenas con dos a cuatro participantes y la interfaz de campaña. El ZIP de Windows contiene el ejecutable y el PCK verificados. La entrega local está en `D:/ColombWar-v0.2.0-rc1`.

## R12 · ColombWar v0.2.0-rc2

El joystick táctil usa ocho sectores y libera las acciones al pausar. El rifle de Abelardo conserva el agarre modular en el disparo aéreo con un cuadro contiguo de su atlas. La sesión gráfica con cuatro CPU registró 50,9–57,2 FPS durante 120 segundos. El informe de entrega registra el alcance de las pruebas y los pendientes de campaña, agarres direccionales y dispositivos físicos.

## R12.1 · ColombWar v0.2.0-rc3

El piloto original agotaba munición, elegía guardias fuera de alcance y repetía saltos sin buscar otra ruta. Se reprodujeron y corrigieron tres problemas del arsenal y la navegación de campaña: reservas híbridas sin recarga al recoger cajas, descenso inactivo en plataformas de un solo sentido y lanzamiento de granadas inaccesible. En Caribe, el punto de control interior se activa antes de cerrar el portón.

Terminaron los siete recorridos automatizados desde la entrada, con enemigos activos y jefes derrotados. Pasaron las pruebas de los siete jefes y tres minijefes, y las transiciones cooperativas. Las trazas y compilaciones locales están en `D:/ColombWar-v0.2.0-rc3`.

Plaza y Estación conserva el punto de control al cargar partidas antiguas. Los cinco protagonistas usan agarres articulados para las armas largas en vertical, diagonal y vuelo. Se verificó el cierre normal de música MP3 y WAV con WASAPI. Versus conserva sus atlas durante rondas consecutivas y evita preparar texturas que la arena elegida no usa.

## R13 · ColombWar v0.2.0-rc4

La etiqueta local `R12-APROBADA` conserva `cfb1573`. R13 separa munición de campaña y balance de versus. El catálogo activo usa ocho armas de fuego sin quitar las compras anteriores. Terminaron los siete recorridos de campaña con el nuevo balance.

Versus local añade vidas con reaparición, ajustes de arsenal y habilidades, suministros en las tres arenas, mejoras de CPU y estadísticas de resultados. LAN conserva sus reglas clásicas. La entrega y las evidencias están en `D:/ColombWar-v0.2.0-rc4`.

## R13.1 · ColombWar v0.2.0-rc5

Versus local comienza con cuatro corazones, tres vidas configurables y armas mixtas. El fusil de asalto usa 18 balas y 54 de reserva. La protección de reaparición dura hasta dos segundos y cede al atacar. La CPU comprueba la línea de tiro, se separa, esquiva, usa plataformas y busca suministros. Los suministros llevan iconos y cada jugador tiene un color propio.

Las rondas automatizadas por K.O. con dos, tres y cuatro participantes duraron 29.8, 37.7 y 44.6 segundos en la arena Café. El perfil gráfico con cuatro participantes registró 56.9 FPS de promedio en combate. R13 queda recuperable en la etiqueta local `R13-rc4`. Compilaciones y evidencias en `D:/ColombWar-v0.2.0-rc5`.

## R14 · Campaña cooperativa local

Se retiró la leyenda «DISEÑO APROBADO». La selección por turnos confirma cada jugador desde su mando asignado y conserva los puestos al cambiar de nivel o reconectar. Con un solo mando se mantiene la configuración teclado y mando. Pasaron las pruebas automatizadas de los siete niveles, el selector, guardados, versus y torneo. Los cinco libreros conservaron sus colisiones y visibilidad lógica en la prueba del Congreso. La intermitencia visual y los reemplazos que carecen de una referencia inequívoca quedan pendientes, al igual que la prueba con dos mandos físicos.

## R15 · Interfaz gótica

La portada usa la referencia aprobada con paisaje, panel lateral, logotipo, iconos y botones separados. El tema compartido aplica marcos, estados y tres familias tipográficas con licencia OFL a los menús y al HUD. La entrada «Multijugador» conserva las modalidades locales y LAN, y el acceso a personajes está en Campaña.

La prueba gráfica pasó en 1280 × 720, 1366 × 768, 1920 × 1080 y 2560 × 1440, incluida navegación con teclado, ratón y un evento de mando simulado. Pasaron las regresiones de los siete niveles, guardados, torneo, versus y LAN entre procesos. El ensayo de salto al balcón de embajadores falla también en R13.1. Comparación y registros en `D:/ColombWar-R14-R15`.

## R15.1 · Suministros y rutas del Congreso

La caja verde oliva con cartuchos y el botiquín beige con cruz roja sustituyen los sprites de campaña y multijugador. Se conservaron el tamaño de referencia, las colisiones, las animaciones y las cantidades. Los suministros de munición y salud de multijugador se dibujan sin marco.

El balcón de embajadores bajó 14 píxeles. Los cinco protagonistas completaron el salto desde el Descanso de Honor. Los tres frentes de librero del pasadizo permanecen al 45 % de opacidad cuando se revela y recuperan la opacidad al salir el último jugador. Los cinco libreros transitables conservaron sus colisiones. El piloto completó el Congreso con el jefe derrotado y regresó a la entrada. Las pruebas de recogida, dos jugadores, checkpoints, siete transiciones y regresión de R15 pasaron.

Siguen pendientes las sustituciones del personaje, el enemigo morado y la bandera hasta identificar sus referencias aprobadas. Comparaciones y capturas de candidatos en `D:/ColombWar-R15.1`.

## R16 · Habilidades especiales

Las habilidades y definitivas de Abelardo, Petro, Uribe, Duque y Cepeda usan partículas diferenciadas durante la preparación y el impacto, con sonidos existentes para distinguir el golpe de cada definitiva. Se conservan las transformaciones, el daño y los tiempos de recarga. Pasaron las pruebas automatizadas de las habilidades en multijugador, balance, campaña e inicio cooperativo.

## R17 · Android

RC6 adapta los controles táctiles al tamaño de pantalla y al área segura. La exportación Android conserva orientación horizontal, mandos mediante la entrada existente, ARM64 y el permiso de Internet. Se excluyeron referencias artísticas de desarrollo. La prueba táctil automatizada y la firma de distribución pasaron. APK en D:/ColombWar-v0.2.0-rc6. La clave quedó fuera del repositorio. Pendiente probar el inicio y los mandos Bluetooth en un dispositivo.

## R24 · RC10 Edición feria (candidata)

R23.2 superó importación, controles táctiles, menú/arte base y torneo dedicado de tres procesos. R24 añade revisión automatizada de los siete niveles, reemplazo del rondador antiguo, recuperación de espera de sala y exportación Windows/Android con comprobación de firma RC9. Se conserva RC9 hasta completar el pipeline. No hay verificación física ni despliegue de servidor autónomo.

Android feria: controles principales en arco, evasión a la izquierda y recarga y definitiva visibles. El editor conserva ajustes. NightTouch: TACTIL 0 en tres tamaños simulados.

## RC10.1 — Controles móviles

Integración del cambio adbfaec. Se conserva firma RC10, versionCode 11. Publicación automática únicamente si las pruebas, las dos compilaciones y la coincidencia del certificado son correctas.
