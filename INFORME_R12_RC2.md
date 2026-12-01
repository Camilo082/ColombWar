# ColombWar v0.2.0-rc2 · Pruebas de entrega

Compilaciones locales para la feria, a partir de `b9c83ee`. Windows x64 usa `ColombWar.exe` y `ColombWar.pck` en la misma carpeta. El APK arm64 usa una firma de depuración y admite Android 7.0 o superior según su manifiesto. Se verificó la firma v2/v3 y el manifiesto con las herramientas del SDK.

| Área | Resultado |
| --- | --- |
| Windows | Arranque gráfico del ejecutable. El PCK aislado cargó los siete niveles con sus jefes vivos y las tres arenas con 2, 3 y 4 participantes. |
| Campaña | Se intentaron los siete niveles con enemigos activos e inputs automatizados. El piloto se atascó o perdió sus vidas antes del jefe en los siete casos. El segundo intento en El Congreso también terminó por derrota. Queda pendiente completar la campaña de principio a fin. |
| Versus y CPU | Pasaron las pruebas de rondas, equipos, guardia, contraataque, revancha, torneo y habilidades de los cinco protagonistas. En una sesión gráfica con cuatro CPU hubo 154 puntos de daño registrados en 14 instancias de arena. |
| Local | Pasaron el montaje de equipos y los resultados de versus para 2, 3 y 4 participantes. La regresión gráfica de campaña verificó la composición del HUD para 1 a 4 participantes. |
| Armamento | Pasaron 80 de 80 disparos de rifle y pistola en suelo, en ocho direcciones y con desplazamiento previo para las seis direcciones con componente horizontal. También pasó la pistola aérea en ocho direcciones para los cinco protagonistas y la diagonal en vuelo con seis armas principales. Una matriz automatizada recorrió los agarres modulares de diez armas largas y seis secundarias para los cinco protagonistas. Se corrigió el disparo aéreo del rifle de Abelardo con una pose existente. Los tiros de armas largas en vertical y diagonal conservan el origen auxiliar de la trayectoria y la revisión visual de esas posturas sigue pendiente. |
| Interfaz y controles | Pasaron la navegación con eventos de mando simulados, el foco y estados de botones, el HUD, la pausa, la derrota, la configuración de partida y el flujo de resultados de versus. Las capturas incluyen portada, HUD, pausa, derrota y combate. La inspección de pantallas fue parcial. |
| Guardado y mercado | Pasaron la recuperación de ranuras desde respaldo, la protección de guardados de versión desconocida, la persistencia de saldo y la compra y equipamiento de armas con un perfil aislado. |
| LAN | Dos procesos en el mismo equipo verificaron movimiento del invitado, sincronización de munición y de las tres ranuras y cambio de ronda de versus. Faltan las pruebas entre equipos físicos y bajo latencia o pérdida de paquetes. |
| Táctil y Android | Los eventos simulados verificaron el apuntado vertical y diagonal, la pulsación simultánea y la liberación de entradas al pausar. ADB mostró cero dispositivos conectados. Quedan pendientes la instalación y las pruebas en Android y con mandos físicos. |

## Rendimiento y cierre

- En 120 segundos de versus con cuatro CPU en la arena de Café, sobre Intel HD Graphics 520 con ANGLE, se midieron 50,9–57,2 FPS por ventana de muestreo y 17,6–18,8 ms en el percentil 95 de tiempo por fotograma. La captura del viewport es de 960 × 540.
- Godot registró 79,2–83,3 MiB de memoria estática, 1.173–1.179 recursos y 125–131 nodos en las muestras. El contador de memoria de vídeo osciló entre 273,4 y 410,8 MiB. Las muestras de este ensayo no muestran crecimiento sostenido de nodos ni de recursos. La prueba no cubre sesiones largas de campaña.
- En la portada del ejecutable de Windows, tras el arranque, el conjunto de trabajo del proceso fue de aproximadamente 257 MiB y la memoria privada de 226 MiB.
- Al cerrar una prueba de menú sin ventana se reprodujo una advertencia por `AudioStreamMP3` y su playback de `cumbia menu.mp3`. Queda pendiente distinguir la retención del cierre de la prueba de una fuga durante el juego.

Los binarios, capturas, registros y scripts auxiliares están en `D:/ColombWar-v0.2.0-rc2`. El código fuente actualizado se conserva en el worktree de `R11-remodelacion-integral`.
