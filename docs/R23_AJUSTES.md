# R23.1 — Ajustes de pruebas RC9

- Salida en red por START, Escape, F8 y pausa táctil. Menú local: continuar, confirmar salida y (solo anfitrión sin torneo) terminar la partida para todos y volver a la sala. No pausa la simulación global.
- Opciones → Controles → Personalizar controles táctiles: arrastrar, ajustar tamaño individual, visibilidad y opacidad, guardar en user://touch_layout.cfg o restaurar. ABAJO, ULT. y REC. se ocultan por defecto; se pueden reactivar. Joystick y pausa no se pueden ocultar. El joystick ya incluye abajo; definitiva y recarga conservan sus acciones combinadas. Revisar zonas seguras y solapamientos en teléfonos reales.
- Enemigos base y lentos reciben gráficos regionales existentes; carga de respaldo para actores base sin referencia. Sin cambiar IA, daño, velocidad ni cantidad. Se sincronizan las poses regionales en la red. FastEnemy ya tenía recurso regional; no se certifica eliminación de todos los genéricos sin capturas y revisión de los siete niveles.
- RC9 continúa publicada sin cambios. Playit funciona según la prueba manual del usuario en dos dispositivos por el endpoint público desde una sola red física (combate, daño, habilidades, ganador y cooperativo). No se ha probado otra red.
- CI anterior falló en movimiento remoto; se modifica la prueba para esperar combate y mover hacia el centro. No se presume que esté solucionado hasta ejecutar.
- No hay APK/EXE RC10 ni servidor dedicado desplegado.
