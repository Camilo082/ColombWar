# ColombWar v0.2.0-rc1

## Implementado

- R10.5 incorporó 16 atlas regionales y conservó los escenarios recuperados y los protagonistas aprobados.
- R11.1 renovó la identidad de ColombWar, los menús, la entrada de misión, la pausa, el resultado de campaña y el HUD de cooperativo.
- R11.2 unificó los datos de disparo usados por la armería y mejoró la presentación de las armas. R11.3 diferenció impactos y habilidades e incorporó un limitador de audio.
- R11.5 corrigió la prueba LAN para observar por separado los dos estados sucesivos del arsenal.

## Verificación

- En Godot se revisaron visualmente los menús, las pantallas de partida y el HUD de uno a cuatro jugadores.
- Las pruebas automatizadas cubrieron transiciones entre los siete niveles, combate local, sincronización LAN en dos procesos y apertura desde el PCK de los siete niveles y las tres arenas. El ejecutable x64 arrancó y se comprobó el contenido del ZIP contra los binarios exportados.

## Pendiente

Quedan las partidas completas de campaña jugadas de principio a fin, la matriz visual de agarres del rifle en vertical y diagonal, los mandos físicos, el APK y las mediciones de rendimiento sostenido. El aviso de recursos retenidos se ha observado al cerrar Movie Maker durante la grabación.

## Entrega local

`D:/ColombWar-v0.2.0-rc1` contiene el ejecutable, el PCK, el ZIP de Windows y el ZIP de fuentes. Los cambios y las pruebas están en la rama `R11-remodelacion-integral`. Los hitos son `c5d3ad9` (R10.5), `5bc62b4` (R11.1), `d8bbaf7` (R11.2), `1dda576` (R11.3) y `1799719` (R11.5).
