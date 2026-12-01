# R10 · Rondador

El Rondador ahora usa 15 cuadros propios de 40×40 en un atlas de 160×200. La patrulla tiene cuatro pasos, la alerta dos cuadros de preparación, la persecución cuatro zancadas, el ataque tres cuadros de golpe y el daño dos cuadros de retroceso. La extensión del brazo distingue el golpe y la inclinación hacia atrás con destellos distingue el impacto. La derrota conserva el efecto existente.

## Archivos modificados

- `scripts/Enemy.gd` admite un `SpriteFrames` opcional y conserva la selección anterior cuando la propiedad está vacía.
- `scripts/r9_extensos/RegionalRaider.gd` asigna el recurso exclusivo al rol 0. Su IA, detección, vida, hitbox y parámetros de combate conservan sus valores.

## Archivos nuevos

- `assets/enemy/r10/rondador.png` y `assets/enemy/r10/rondador.png.import` contienen la hoja y su configuración de importación.
- `assets/enemy/r10/RondadorFrames.tres` define las cinco animaciones.
- `tests/R10Rondador.gd` y su archivo `.uid` cubren la patrulla, la alerta, la persecución, el golpe con daño, la reacción al impacto y la derrota.
- `R10_RONDADOR_01.md` registra el cambio y la verificación.

## Verificación en Godot

La prueba comprobó los 15 cuadros distintos, los cinco estados en juego y la señal de derrota. Ariete, Vigía y Bastión siguieron cargando sus cuatro poses anteriores. Se conservaron los escenarios, los fondos, las cámaras, el HUD, las armas y los demás enemigos.

Para repetir la prueba, ejecuta `godot --headless --path . --fixed-fps 60 --script res://tests/R10Rondador.gd`. El resultado fue `R10_RONDADOR_FAILS 0`.

También pasaron las regresiones de daño de campaña y de progresión por los siete niveles (`R9_DANO_CAMPANA_FAILS 0` y `R8_SIETE_NIVELES_FAILS 0`).

## Pendiente

Ariete, Vigía y Bastión siguen con el sistema de cuatro poses. Su migración queda pendiente de recursos propios por estado.
