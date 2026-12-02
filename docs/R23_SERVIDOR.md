# R23 — Servidor dedicado experimental

Base: RC9, a86b58e. Rama independiente: r23/servidor-publico.

## Alcance de esta primera entrega

- Una sala dedicada por proceso Godot, hasta 8 clientes reales. El servidor (peer 1) no juega.
- Combate de 2–4 participantes y torneo de eliminación de 2–8; los modos locales/LAN conservan su flujo.
- El primer cliente admitido organiza la sala; si se desconecta se elige otro.
- El servidor comprueba el organizador y conserva la autoridad sobre reglas, entradas y resultados.
- Conexión por IP/dominio y código de invitación preconfigurado; no requiere VPN si el endpoint UDP es públicamente alcanzable.
- La campaña cooperativa dedicada, creación dinámica de salas por código corto, directorio de salas, cifrado integral del transporte y publicación automática quedan pendientes. No confundir esta sala de invitación con un servicio de matchmaking.
- **Sin ejecutar aún**: este commit requiere pruebas Godot, validación de seguridad y un alojamiento antes de anunciar disponibilidad pública. RC9 no se modifica.

## Prueba local (antes de exponer puertos)

Usar el mismo Godot que el proyecto y el repositorio completo. Importar recursos:

`godot --headless --path . --editor --import`

En tres terminales, en este orden:

```
godot --headless --path . --script res://tests/R23Dedicated.gd -- server
godot --headless --path . --script res://tests/R23Dedicated.gd -- organizer
godot --headless --path . --script res://tests/R23Dedicated.gd -- guest
```

Dejar que el organizador se conecte antes de lanzar guest. Esperado: R23_DEDICATED OK en las tres terminales. El test simula el veredicto del combate para verificar el avance, no sustituye una partida real. Ejecutar también tests/NightLan.gd y tests/R21Tournament.gd con sus argumentos existentes para regresiones.

## Iniciar una sala privada de prueba

En Linux, con el ejecutable Godot compatible instalado y los recursos previamente importados:

```bash
export COLOMBWAR_PORT=24680
export COLOMBWAR_ROOM_CODE="$(python3 -c 'import secrets; print(secrets.token_urlsafe(24))')"
godot --headless --path /ruta/al/proyecto -- --colombwar-server
```

Esperado: R23_ROOM_READY. Compartir el código por un canal privado. El código no se guarda en Git ni se imprime en el registro del servidor. No usar una contraseña personal. Abrir UDP 24680 solo para los participantes de la prueba. No desactivar el firewall.

Los clientes deben ejecutar compilaciones de **esta misma rama**, debido a los RPC nuevos. Multijugador → Partida por Internet → IP o dominio → código de invitación → Conectar. Registrar alias, personaje y control. El organizador inicia combate o torneo. El código es una contraseña de la sala, no un código de búsqueda ni un mecanismo de cifrado de ENet.

Para preconfigurar un endpoint real después del despliegue, añadir en project.godot:

```ini
[network]
colombwar/public_host="DOMINIO_REAL"
colombwar/public_port=24680
```

No añadir un dominio ficticio en una release.

## Alojamiento

Se requiere una máquina Linux con IP pública y UDP entrante, con recursos suficientes tras medir CPU/RAM. GitHub Pages y GitHub Actions no son alojamiento persistente de partidas.

Hay una unidad systemd de ejemplo en deploy/colombwar-room.service. Requiere crear un usuario sin privilegios colombwar, instalar el binario en /opt/colombwar/godot, poner el proyecto importado en /opt/colombwar/game y crear /etc/colombwar/room.env (permisos 0600, administrado por root). Variables: COLOMBWAR_PORT y COLOMBWAR_ROOM_CODE. Revisar rutas y permisos antes de instalar la unidad. No se ha desplegado ni activado. No exponer como servicio abierto hasta verificar protección frente a abuso, autenticación del servidor, cifrado, límites de conexión y mensajes RPC, aislamiento y recuperación de recursos.

## Criterios antes de RC10

1. Prueba de tres procesos y regresiones LAN.
2. Partidas reales Windows–Android desde dos redes distintas, con el servidor como autoridad.
3. Probar 8 clientes, registro, expulsión/reconexión y salida del organizador; verificar CPU y RAM.
4. Revisar seguridad del transporte y protección de recursos. Validar mensajes y cuotas.
5. Completar las salas dinámicas y el descubrimiento por código si se desea servicio público general.
6. Exportar Windows y Android con la firma original, aumentar versión y publicar solo después de validar. Actualizar la web sin cambiar su URL ni QR.

No se han generado APK, EXE ni release RC10 con este commit.
