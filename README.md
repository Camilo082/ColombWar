# Videojuego Colombia

Campaña run and gun en pixel art y modo versus centrado en combate cuerpo a cuerpo, con cooperativo y partidas locales de dos a cuatro jugadores.

## Elenco oficial

Abelardo, Petro, Uribe, Duque y Cepeda son los cinco personajes jugables. Las partidas anteriores conservan sus identificadores de personaje. Una partida guardada con el personaje retirado carga a Abelardo y conserva su progreso.

## Abrir el proyecto

1. Instala Godot 4.7.2, la versión utilizada para verificar esta entrega.
2. Extrae el proyecto manteniendo la estructura de carpetas. En el gestor de Godot selecciona **Importar** y abre `project.godot`.
3. Espera a que termine la importación de recursos y pulsa **F6** para ejecutar la escena abierta o **F5** para arrancar el juego desde su menú.
4. En **Versus → Combate local**, configura jugadores, duración y victorias. Selecciona y confirma un personaje por jugador. Usa **Versus → Configuración → Elegir arena** para cambiar de escenario.

## Controles predeterminados

| Acción | Jugador 1 | Jugador 2 sin mando | Mando |
|---|---|---|---|
| Mover y apuntar | A/D y W/S | Flechas | Palanca izquierda o cruceta |
| Saltar | Espacio | U | A |
| Disparar (campaña) / Ligero (versus) | J | I | X |
| Habilidad | K | O | Y |
| Golpe (campaña) / Fuerte (versus) | L | H | B |
| Granada (campaña) / Guardia (versus) | G | M | LB |
| Cambiar arma | Q | Y | RB |
| Deslizar | C | Coma | Pulsar palanca izquierda |
| Esquivar | Shift | Punto | Pulsar palanca derecha |

En versus, pulsa ligero tres veces con ritmo y a distancia corta para encadenar impactos sobre el mismo rival. Arriba + fuerte realiza un lanzador; en el aire, ligero o fuerte ejecutan un golpe aéreo. Fuerte consume energía en tierra. Mantén Guardia (G/M/LB), o abajo + deslizar. Pulsa habilidad para activar el poder propio; fuerte + habilidad activa la definitiva de Duque o Cepeda cuando cumple sus requisitos. El cambio de arma y el disparo ordinario están reservados para campaña. Las teclas pueden reasignarse. Pausa con Esc o P. Los jugadores 3 y 4 pueden usar mandos o CPU. Consulta **Opciones → Controles** para ver y cambiar asignaciones.

## Prueba gráfica

En Windows, con el ejecutable de consola de Godot, ejecuta el script del menú desde la raíz del proyecto. Cambia los tres argumentos por `1280 720 2` y `1920 1080 4` para cubrir los demás personajes y resoluciones.

```powershell
godot --windowed --fixed-fps 60 --script res://tests/RevisionMenuFlow.gd -- 960 540 0
```

El identificador de salida esperado es `REVISION_MENU 0`. Para exportar builds instala las plantillas correspondientes a la versión de Godot y elige una ruta de salida local.



En **Versus → Cooperativo local**, elige entre dos y cuatro jugadores antes de continuar al selector.

### Controles R8

En versus, el cambio de arma recorre puños, rifle, pistola y cuchillo. Abajo + cambio recarga el arma actual. Campaña y cooperativo inician con el kit híbrido. Usa arriba o abajo para apuntar y combina con izquierda o derecha para las diagonales. El kit permite disparar, cambiar de arma, recargar y usar el cuchillo en el aire. La acción básica dispara o golpea según la ranura. Con arma de fuego, el ataque cercano usa cuchillo. Arriba + habilidad activa el segundo poder. Ataque cercano + habilidad activa la definitiva con la energía llena. El entrenamiento reconoce el rifle y la pistola seleccionados en el mercado.
