# Entrega de arte definitiva para Abelardo

El juego usa dos capas independientes. AnimatedSprite2D muestra el cuerpo y WeaponRig muestra el arma. Los PNG actuales de ambas capas son provisionales. Todos los reemplazos deben usar RGBA, fondo transparente, escala de origen 1× y orientación inicial hacia la derecha.

## Cuerpo

Usar celdas de **40 × 40 px** en una fila, sin márgenes ni separación. Mantener los pies en la fila 37 en reposo y el pivote de cada celda en (20, 20). Los puntos siguientes están medidos desde la esquina superior izquierda de cada celda.

| PNG | Dimensiones | Fotogramas | Punto de agarre actual |
|---|---|---:|---|
| `abelardo_idle_body.png` | 240 × 40 | 6 | (21.5, 26) |
| `abelardo_run_body.png` | 320 × 40 | 8 | (21.5, 26) en fotogramas pares y (21.5, 27) en impares, contando desde cero |
| `abelardo_jump_body.png` | 160 × 40 | 4 | (21.5, 26.5) |
| `abelardo_shoot_body.png` | 200 × 40 | 5 | (21.5, 26) |

Dibujar manos y brazos, sin cañón, culata, sombra de suelo ni fogonazo. Al sustituir las hojas de salto y disparo, actualizar las regiones de ApprovedFrames.tres para usar cada celda en orden. El recurso provisional reutiliza celdas válidas. Quedan pendientes poses de manos para mira diagonal y una hoja independiente de la postura de activación.

## Armas

Entregar cada PNG por separado, en **25 × 12 px**, con el agarre en **(4, 5)**. El punto de cañón es el borde de salida, inmediatamente después del último píxel del tubo. El motor escala ambas capas 2× y refleja la orientación.

| PNG | Punta del cañón |
|---|---|
| `rifle.png` | (18, 5) |
| `shotgun.png` | (19, 5) |
| `machine.png` | (16, 5) |
| `launcher.png` | (21, 5) |
| `power.png` | (20, 5) |
| `triple.png` | (18, 5) |
| `rapid.png` | (14, 5) |

El disparo y el fogonazo toman la posición de MuzzlePoint. Si cambia el diseño del arma, actualizar la coordenada del cañón junto con su PNG.
