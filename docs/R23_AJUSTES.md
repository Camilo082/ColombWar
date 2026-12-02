# R23.1 — Ajustes de pruebas RC9

- Salida en red por START, Escape, F8 y pausa táctil. Menú local: continuar, confirmar salida y (solo anfitrión sin torneo) terminar la partida para todos y volver a la sala. No pausa la simulación global.
- Opciones → Controles → Personalizar controles táctiles: arrastrar, ajustar tamaño individual, visibilidad y opacidad, guardar en user://touch_layout.cfg o restaurar. ABAJO, ULT. y REC. se ocultan por defecto; se pueden reactivar. Joystick y pausa no se pueden ocultar. El joystick ya incluye abajo; definitiva y recarga conservan sus acciones combinadas. Revisar zonas seguras y solapamientos en teléfonos reales.
- Enemigos base y lentos reciben gráficos regionales existentes; carga de respaldo para actores base sin referencia. Sin cambiar IA, daño, velocidad ni cantidad. Se sincronizan las poses regionales en la red. FastEnemy ya tenía recurso regional; no se certifica eliminación de todos los genéricos sin capturas y revisión de los siete niveles.
- RC9 continúa publicada sin cambios. Playit funciona según la prueba manual del usuario en dos dispositivos por el endpoint público desde una sola red física (combate, daño, habilidades, ganador y cooperativo). No se ha probado otra red.
- CI anterior falló en movimiento remoto; se modifica la prueba para esperar combate y mover hacia el centro. No se presume que esté solucionado hasta ejecutar.
- No hay APK/EXE RC10 ni servidor dedicado desplegado.

## R23.2

- Conexión rápida al túnel Playit existente (dominio público y puerto 2143). Puerto de alojamiento independiente, por defecto 24680. Se pide contraseña de al menos 8 caracteres al alojar por Internet desde la interfaz. El botón no afirma que el túnel esté en línea hasta conectarse. No se almacena ninguna contraseña.
- Indicador RTT de ENet después de autenticarse, estado real de conexión. Android selecciona táctil por defecto. Menú de pausa con navegación explícita por cruceta.
- Evita sprites genéricos de respaldo cuando el actor ya posee un conjunto de animaciones propio y sincroniza fotogramas de esos conjuntos con invitados. Prueba automatizada para cuatro variantes base.
- Si cambia el tamaño de pantalla y el diseño guardado solapa controles, se usa temporalmente la distribución segura sin borrar la configuración del usuario.
- Identificador 0.2.0-rc10-dev (no release). Las pruebas siguen pendientes. No hay creación simultánea de salas ni servicio autónomo desplegado. No publicar APK ni anunciar disponibilidad hasta validación.
