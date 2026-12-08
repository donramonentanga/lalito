# Tuanis Ball 3D — versión 0.1

Juego para Android hecho con **Godot 4.7** (renderizador Compatibility).
Dos modos independientes:

- **Bloques**: rompecabezas de 8 columnas (de 8 a 16 filas, según el alto del celular) con fondo azul de neón y bloques de colores. Las piezas caen al fondo al soltarlas. Se arrastran
  piezas desde la bandeja (un toque las gira 90°) y se limpian filas y
  columnas completas.
- **Ritmo**: Tuanis avanza solo al compás de la música por la selva. Tocar la
  pantalla = saltar (mantener presionado = saltar seguido). Al chocar, se
  reinicia desde el inicio y suma un intento. El protagonista es Lalito, un abuelo campesino.

Ing. Mauricio Araya · mauricioarro@gmail.com

## Abrir y probar en la computadora

1. Descargar Godot 4.7 (versión estándar) desde godotengine.org.
2. En el gestor de proyectos: **Importar** → elegir `project.godot`.
3. Presionar **F5**. El mouse funciona como dedo.
   Teclado: flechas y espacio (en Ritmo, espacio o flecha arriba para saltar).
   Para ver Ritmo como en el teléfono, cambiar el tamaño de la ventana a horizontal.

## Pruebas automáticas

```
godot --headless -s res://tests/test_logic.gd    # lógica de Bloques y nivel de Ritmo
godot --headless -s res://tests/test_scenes.gd   # juega las dos escenas solo
```

`test_logic.gd` comprueba que el nivel de Ritmo se pueda terminar aun
decidiendo los saltos cada 0,1 s (no exige precisión de un solo cuadro).

## Exportar para Google Play

1. Instalar JDK 17 y Android SDK (Android Studio sirve).
2. En Godot: **Editor → Configuración del editor → Exportar → Android**: rutas del JDK y del SDK.
3. **Proyecto → Instalar plantilla de compilación de Android**.
4. **Proyecto → Exportar**: ya existe el preajuste "Android (Google Play)"
   (formato AAB, compilación Gradle, nombre de paquete `com.mauricioaraya.tuanisball3d`).
5. Crear un keystore de publicación y escribirlo en *Keystore → Release*.
6. Exportar con **Export Project** (sin "Export With Debug") → `build/tuanis_ball_3d.aab`.
7. Subir el `.aab` en Play Console. Godot 4.7 usa por defecto Target SDK 36,
   que es lo que pide Google Play para apps nuevas desde el 31 de agosto de 2026.

## Estructura

| Archivo | Qué hace |
| --- | --- |
| `scripts/game_data.gd` | Autoload: récords, intentos, sonido, guardado |
| `scripts/main_menu.gd` | Menú principal |
| `scripts/blocks_logic.gd` | Reglas de Bloques (sin gráficos) |
| `scripts/blocks_mode.gd` | Escena 3D de Bloques, arrastre y efectos |
| `scripts/neon.gd` | Estilo neón: bloques biselados, cuadrícula, resplandores |
| `scripts/rhythm_sim.gd` | Física de Ritmo (sin gráficos) |
| `scripts/rhythm_level.gd` | Nivel "Selva Tuanis" en texto |
| `scripts/rhythm_mode.gd` | Escena 3D de Ritmo, música y reinicios |
| `scripts/jungle.gd` | Escenario natural de Ritmo: árboles, palmeras, río, cascadas, montañas, nubes |
| `scripts/critters.gd` | Pájaros y mariposas animados |
| `scripts/ui_icons.gd` | Íconos del menú dibujados por código (cubos, notas, estrella, trofeo, sonido) |
| `scripts/abuelo.gd` | Personaje: Lalito, el abuelo campesino (menú y Ritmo) |
| `scripts/hud.gd` | Marcador, pausa y pantalla final |
| `scripts/mk.gd` | Ayudantes para mallas, escenarios e interfaz |
| `scripts/synth.gd` | Música y sonidos generados por código |

## Editar el nivel de Ritmo

En `scripts/rhythm_level.gd` cada sección tiene tres filas de texto
(altura 2, altura 1, suelo). `#` bloque, `^` púa, `_` hueco, `.` vacío.
Cada 4 columnas ≈ 1 tiempo de música. Después de cambiarlo, correr
`test_logic.gd` para confirmar que se puede terminar.
