# ColombWar

ColombWar es un videojuego 2D de acción con pixel art y sátira política. La campaña recorre siete escenarios inspirados en Colombia, desde el recinto legislativo y los corredores ferroviarios hasta la costa Caribe, el Eje Cafetero y los Llanos. Cada nivel combina plataformas, combate y un jefe regional.

## Qué incluye

- Campaña individual y cooperativa local de dos a cuatro jugadores.
- Cinco personajes jugables con habilidades propias.
- Combate híbrido con armas de fuego y ataques cuerpo a cuerpo, armería, equipamiento y guardado de campaña.
- Versus local en tres arenas, con CPU, entrenamiento y torneo local. El juego también incluye salas por red local (LAN).

## Jugar en Windows

1. Descarga `ColombWar-v0.1.0-win64.zip` desde [GitHub Releases](https://github.com/Camilo082/ColombWar/releases/tag/v0.1.0).
2. Extrae el ZIP en una carpeta con permisos de escritura.
3. Abre `ColombWar.exe`. Conserva `ColombWar.pck` en la misma carpeta.

La compilación está dirigida a Windows x64 y utiliza el renderizador Compatibility. Requiere una GPU y controladores compatibles con OpenGL 3.3 o el backend de compatibilidad de Windows. Se puede jugar con teclado o mando. Para tres o cuatro jugadores humanos locales, conecta mandos adicionales.

## Controles predeterminados

| Acción | Jugador 1 | Jugador 2 sin mando | Mando |
| --- | --- | --- | --- |
| Movimiento | A / D | ← / → | Palanca izquierda o cruceta |
| Apuntar arriba / abajo | W / S | ↑ / ↓ | Palanca izquierda o cruceta |
| Saltar | Espacio | U | A |
| Disparar o ataque ligero | J | I | X |
| Habilidad | K | O | Y |
| Ataque cercano o fuerte | L | H | B |
| Cambiar arma | Q | Y | RB |
| Guardia en versus | G | M | LB |
| Deslizar | C | Coma | Pulsar palanca izquierda |
| Esquivar | Mayús | Punto | Pulsar palanca derecha |

Pulsa abajo y cambiar arma para recargar en campaña. Combina el apuntado con izquierda o derecha para disparar en diagonal. Pulsa **Esc** o **P** para pausar y abre **Opciones → Controles** para consultar o reasignar teclas.

## Abrir el código fuente

El proyecto usa **Godot 4.7.2**, GDScript, escenas 2D y el renderizador GL Compatibility.

1. Clona el repositorio y entra en la carpeta del proyecto.

   ```sh
   git clone https://github.com/Camilo082/ColombWar.git
   cd ColombWar
   ```

2. En el gestor de proyectos de Godot, selecciona **Importar** y abre `project.godot`.
3. Espera a que termine la importación y pulsa **F5** para abrir el menú principal.

Para compilar, instala las plantillas de exportación de la misma versión de Godot y selecciona el preset **Windows** en **Proyecto → Exportar**. El ejecutable necesita el PCK generado junto a él.

## Versión preliminar

La versión 0.1.0 parte de R10.3 e incluye el arte renovado de los cuatro enemigos comunes y los siete jefes principales. Consulta las [notas de la versión](https://github.com/Camilo082/ColombWar/releases/tag/v0.1.0) para descargar la compilación.
