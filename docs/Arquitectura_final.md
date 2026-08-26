# Arquitectura final propuesta para `raycasting_1CC20184020262`

## Decisión

La arquitectura final recomendada es un **monolito modular orientado a subsistemas**, con una **frontera hexagonal ligera** alrededor del núcleo del juego y contenido **dirigido por datos**.

En términos prácticos:

- Sigue existiendo un solo ejecutable Zig.
- No hay microservicios, plugins dinámicos ni un framework ECS genérico.
- El código se divide por responsabilidades del juego: mundo, jugador, raycasting, sprites, renderizado, recursos y plataforma.
- Las reglas del juego son Zig puro y no conocen Raylib.
- Raylib queda en el borde: teclado, ventana, imágenes y presentación.
- La geometría, las colocaciones de objetos y los catálogos visuales viven en archivos de datos separados.
- Los objetos visibles usan un modelo de componentes pequeño: transformación, identidad visual y reloj de animación. No hace falta construir un ECS completo.

Esta arquitectura puede ser la arquitectura definitiva del proyecto. Ser un monolito no es un estado temporal ni una desventaja para un juego de este tamaño. Lo importante es que sea modular, comprobable y que sus dependencias tengan una dirección clara.

## Por qué esta arquitectura

### Por qué conservar un monolito

El mapa, jugador, raycasting, sprites y renderer se actualizan dentro del mismo frame y comparten estado con mucha frecuencia. Separarlos en procesos o servicios introduciría serialización, sincronización y fallos distribuidos sin aportar una ventaja real.

Un solo ejecutable proporciona:

- Acceso directo y eficiente al estado del frame.
- Carga y liberación de recursos en un único ciclo de vida.
- Depuración sencilla.
- Distribución simple.
- Menos infraestructura accidental.

### Por qué modular por subsistemas

Separar `enums/`, `structs/` y `functions/` no representa el funcionamiento del juego. Una modificación a las celdas obligaría a saltar entre carpetas técnicas sin saber quién es dueño del concepto.

Los módulos propuestos corresponden a motivos reales de cambio:

- `world`: cambia cuando cambia la representación del nivel.
- `player`: cambia cuando cambia movimiento o control.
- `raycast`: cambia cuando cambia el algoritmo de visibilidad.
- `sprite`: cambia cuando cambia el modelo visual o la animación.
- `render`: cambia cuando cambia la presentación.
- `resources`: cambia cuando cambia el formato de archivos.
- `platform/raylib`: cambia cuando cambia la biblioteca gráfica.

### Por qué una frontera hexagonal ligera

No se propone implementar todas las capas de Clean Architecture. Se toma solamente su regla más útil: las reglas centrales no dependen de dispositivos externos.

El núcleo no debe saber:

- Qué tecla representa “avanzar”.
- Cómo se abre una ventana.
- Cómo se carga una `rl.Image`.
- En qué carpeta se encuentra una arena.
- Cómo se dibuja un píxel.

El núcleo recibe órdenes y datos; los adaptadores traducen teclado, archivos e imágenes a esos datos.

Esto permite probar mapa, movimiento, animaciones y DDA sin abrir una ventana.

### Por qué contenido dirigido por datos

La geometría de una arena, la colocación de sus árboles y enemigos, y las imágenes de cada animación son contenido, no lógica. Agregar un Mini P.E.K.K.A. o mover un árbol no debería exigir modificar y recompilar un `switch` de Zig.

Se separan tres clases de datos:

1. `geometry.txt`: celdas y colisiones del nivel.
2. `objects.zon`: instancias colocadas en coordenadas continuas.
3. Manifiestos de sprites: imágenes, tamaño, ancla y animaciones compartidas.

## Reglas de dependencia

```mermaid
flowchart LR
    Main[main.zig] --> Game[app/game.zig]
    Raylib[platform/raylib] --> Game
    Resources[resources] --> Game
    Game --> Core[core]
    Game --> Render[render]
    Render --> Core
    Render --> Raylib
    Resources --> Core
```

Las reglas obligatorias son:

1. `core/` no importa Raylib.
2. `core/` no abre archivos ni contiene rutas de `assets/`.
3. `core/` no depende de `render/`, `resources/` ni `app/`.
4. `render/` puede leer el estado del núcleo, pero no modificar gameplay.
5. `platform/raylib/` traduce Raylib a las estructuras que necesita la aplicación.
6. `app/` es el único módulo que conoce el ciclo completo: input → update → render.
7. Los archivos de assets no contienen lógica; solo configuración y contenido.

## Estructura final

```text
.
├── assets/
│   ├── arenas/
│   │   └── frozen/
│   │       ├── arena.zon
│   │       ├── level/
│   │       │   ├── geometry.txt
│   │       │   └── objects.zon
│   │       ├── walls/
│   │       └── sprites_no_animated/
│   │           ├── sprites.zon
│   │           └── arbol_nevado.png
│   ├── enemies_sprites_animated/
│   │   └── mini_pekka/
│   │       ├── sprite.zon
│   │       └── frames/
│   │           ├── idle_001.png
│   │           ├── idle_002.png
│   │           ├── idle_003.png
│   │           └── idle_004.png
│   └── main_characters/
│       └── ice_wizard/
│           ├── sprite.zon
│           ├── front/
│           ├── back/
│           ├── left/
│           └── right/
├── src/
│   ├── main.zig
│   ├── lib.zig
│   ├── app/
│   │   ├── game.zig
│   │   ├── game_state.zig
│   │   └── view_mode.zig
│   ├── config/
│   │   └── game_config.zig
│   ├── core/
│   │   ├── math/
│   │   │   ├── vec2.zig
│   │   │   └── vec3.zig
│   │   ├── world/
│   │   │   ├── cell_kind.zig
│   │   │   ├── appearance_id.zig
│   │   │   ├── cell.zig
│   │   │   ├── map.zig
│   │   │   ├── transform.zig
│   │   │   ├── world_object.zig
│   │   │   └── level.zig
│   │   ├── player/
│   │   │   ├── player.zig
│   │   │   ├── player_command.zig
│   │   │   └── movement_system.zig
│   │   ├── raycast/
│   │   │   ├── ray_hit.zig
│   │   │   └── raycaster.zig
│   │   └── sprite/
│   │       ├── sprite_id.zig
│   │       ├── sprite_facing.zig
│   │       ├── animation_action.zig
│   │       ├── animation_clip.zig
│   │       ├── directional_animation.zig
│   │       ├── sprite_definition.zig
│   │       ├── animation_state.zig
│   │       ├── sprite_instance.zig
│   │       └── animation_system.zig
│   ├── resources/
│   │   ├── arena_manifest.zig
│   │   ├── level_parser.zig
│   │   ├── object_placement_parser.zig
│   │   ├── sprite_manifest_parser.zig
│   │   └── arena_loader.zig
│   ├── render/
│   │   ├── camera.zig
│   │   ├── framebuffer.zig
│   │   ├── column_occluder.zig
│   │   ├── occlusion_buffer.zig
│   │   ├── palette.zig
│   │   ├── wall_renderer.zig
│   │   ├── world_sprite_renderer.zig
│   │   ├── player_sprite_renderer.zig
│   │   ├── minimap_renderer.zig
│   │   └── first_person_renderer.zig
│   └── platform/
│       └── raylib/
│           ├── input_adapter.zig
│           ├── window.zig
│           └── sprite_atlas.zig
├── tests/
│   ├── level_parser_test.zig
│   ├── object_placement_test.zig
│   ├── movement_system_test.zig
│   ├── raycaster_test.zig
│   ├── animation_system_test.zig
│   └── directional_sprite_test.zig
├── build.zig
└── build.zig.zon
```

No es necesario crear todos los archivos de una sola vez. Este es el destino final y también permite una migración por etapas.

## Qué hace cada archivo

### Entrada y aplicación

| Archivo | Responsabilidad |
| --- | --- |
| `src/main.zig` | Crea `Game`, ejecuta el ciclo principal y garantiza `deinit`. No contiene gameplay ni renderizado. |
| `src/lib.zig` | Reexporta la API comprobable del juego para tests. Sustituye el `root.zig` de plantilla. |
| `src/app/game.zig` | Composition root. Inicializa ventana, arena, atlas, renderers y estado. Ejecuta `readInput`, `update` y `render`. |
| `src/app/game_state.zig` | Agrupa el estado mutable de una sesión: `Level`, `Player`, animaciones, cámara y modo de vista. No carga recursos. |
| `src/app/view_mode.zig` | Enum pequeño para `.minimap` y `.first_person`. Se separa porque aplicación, input y render lo comparten. |
| `src/config/game_config.zig` | Valores de ejecución: tamaño lógico de celda, FOV, cámara, velocidades, FPS y límites. Es datos, no un contenedor de lógica. |

`Game` debe ser el único dueño del orden de un frame:

```text
leer input
→ construir PlayerCommand
→ actualizar Player
→ actualizar relojes de animación
→ construir Camera
→ renderizar vista activa
→ presentar framebuffer
```

### Matemática

| Archivo | Responsabilidad |
| --- | --- |
| `core/math/vec2.zig` | Vector 2D puro para posiciones y direcciones del suelo. |
| `core/math/vec3.zig` | Vector 3D lógico para posición `x`, `y`, `z` de sprites. No representa píxeles de pantalla. |

Estos tipos solo deben existir si se comparten. Las coordenadas del mundo se expresan en unidades de celda: una pared estándar mide `1.0` de alto.

### Mundo y nivel

| Archivo | Responsabilidad |
| --- | --- |
| `core/world/cell_kind.zig` | Enum de comportamiento: piso, pared, río, puerta, etc. Determina navegación y bloqueo de rayos. |
| `core/world/appearance_id.zig` | Identidad visual lógica: pared primaria, secundaria, puente, río, etc. No contiene `rl.Color` ni rutas. |
| `core/world/cell.zig` | Combina `CellKind` y `AppearanceId`. Más adelante puede conservar estado de puerta. |
| `core/world/map.zig` | Ancho, alto y celdas. Expone `getCell`, `isSolid`, `blocksRay` y consultas de límites. No parsea texto. |
| `core/world/transform.zig` | Posición continua `x/y/z` y ángulo de orientación de un objeto. |
| `core/world/world_object.zig` | Instancia lógica colocada en el nivel: ID, clase, transformación y `SpriteInstance`. Puede representar decoración, enemigo u objetivo. |
| `core/world/level.zig` | Agregado del nivel: `Map`, spawn y lista de `WorldObject`. Es el mundo cargado, no el formato del archivo. |

`geometry.txt` solo crea `Map`. `objects.zon` crea `WorldObject`. Un árbol puede ocupar visualmente varias celdas sin convertirse en una celda.

Una clase básica de objeto es suficiente por ahora:

```zig
pub const WorldObjectKind = enum {
    decoration,
    enemy,
    objective,
};
```

No proporciona comportamiento por sí misma. Un enemigo estático puede ser `.enemy`, actualizar su animación y no tener IA.

### Jugador

| Archivo | Responsabilidad |
| --- | --- |
| `core/player/player.zig` | Estado jugable: posición, orientación, radio, velocidad y sprite visual asociado. No consulta el teclado. |
| `core/player/player_command.zig` | Intención de un frame: avanzar, desplazarse lateralmente y girar. |
| `core/player/movement_system.zig` | Aplica `PlayerCommand`, `delta_time` y colisiones del mapa sobre `Player`. |

`PlayerCommand` desacopla teclado y gameplay:

```zig
pub const PlayerCommand = struct {
    forward: f32 = 0.0,
    strafe: f32 = 0.0,
    turn: f32 = 0.0,
};
```

`input_adapter.zig` decide que W significa `forward = 1`. `movement_system.zig` no sabe si la orden vino del teclado, un test o un control.

### Raycasting

| Archivo | Responsabilidad |
| --- | --- |
| `core/raycast/ray_hit.zig` | Resultado de DDA: distancia, impacto, celda, punto y lado golpeado. `Side` puede estar anidado aquí. |
| `core/raycast/raycaster.zig` | Ejecuta DDA contra `Map` y devuelve `RayHit`. No dibuja, no conoce colores y no recibe un framebuffer. |

La API ideal es semejante a:

```zig
pub fn cast(
    self: *const Raycaster,
    map: *const Map,
    origin: Vec2,
    angle: f32,
) RayHit;
```

El abanico visible en el minimapa pertenece a `minimap_renderer.zig`, no al algoritmo DDA.

### Modelo de sprites y animación

| Archivo | Responsabilidad |
| --- | --- |
| `core/sprite/sprite_id.zig` | Identificador estable de una definición visual, por ejemplo `enemy.mini_pekka`. |
| `core/sprite/sprite_facing.zig` | Enum `.front`, `.back`, `.left`, `.right`. Describe qué imagen debe ver la cámara. |
| `core/sprite/animation_action.zig` | Acción visual: inicialmente `.idle` y `.walk`; puede crecer con ataque o muerte. |
| `core/sprite/animation_clip.zig` | Secuencia ordenada de frames lógicos, FPS y repetición. No contiene `rl.Image`. |
| `core/sprite/directional_animation.zig` | Agrupa cuatro clips: front, back, left y right para una acción. |
| `core/sprite/sprite_definition.zig` | Definición compartida: ID, tamaño mundial, ancla y animaciones disponibles. |
| `core/sprite/animation_state.zig` | Acción actual, tiempo acumulado y estado de reproducción de una instancia. |
| `core/sprite/sprite_instance.zig` | Referencia a `SpriteDefinition` más su `AnimationState`. No duplica imágenes. |
| `core/sprite/animation_system.zig` | Avanza relojes, cambia entre `idle`/`walk` y calcula el frame lógico. |

La separación importante es:

```text
SpriteDefinition  = datos compartidos por todos los Mini P.E.K.K.A.
SpriteInstance    = estado de un Mini P.E.K.K.A. concreto
Transform         = dónde está y hacia dónde mira
WorldObject       = une Transform y SpriteInstance
```

Diez Mini P.E.K.K.A. comparten una sola definición y un solo conjunto de imágenes. Cada uno conserva su propio reloj de animación, posición y orientación.

Un reloj basado en tiempo es preferible a guardar únicamente el índice:

```zig
pub const AnimationState = struct {
    action: AnimationAction = .idle,
    elapsed: f32 = 0.0,
    playing: bool = true,
};
```

El frame se obtiene con:

```text
frame = floor(elapsed * frames_per_second) mod frame_count
```

Esto permite cambiar de `front` a `left` sin reiniciar innecesariamente la fase de la animación.

### Recursos

| Archivo | Responsabilidad |
| --- | --- |
| `resources/arena_manifest.zig` | Estructura que describe rutas de geometría, objetos, paredes, paleta y catálogos de sprites de una arena. |
| `resources/level_parser.zig` | Convierte bytes de `geometry.txt` en `Map`; valida ancho, caracteres y spawn. |
| `resources/object_placement_parser.zig` | Convierte `objects.zon` en colocaciones continuas. Valida IDs y coordenadas. |
| `resources/sprite_manifest_parser.zig` | Lee definiciones, clips y rutas de frames sin cargar imágenes. |
| `resources/arena_loader.zig` | Coordina los parsers y devuelve arena, nivel y manifiestos listos para que la aplicación cargue imágenes. |

`arena_loader.zig` puede leer archivos, pero no debe crear `rl.Image`. Esa operación queda en el adaptador Raylib.

### Renderizado

| Archivo | Responsabilidad |
| --- | --- |
| `render/camera.zig` | Vista derivada del jugador: posición, altura ocular, ángulo y FOV. |
| `render/framebuffer.zig` | Buffer, píxeles, rectángulos, líneas y mezcla alfa. No define gameplay. |
| `render/column_occluder.zig` | Distancia y tramo vertical ocupado por el muro más cercano en una columna. |
| `render/occlusion_buffer.zig` | Un `ColumnOccluder` por columna de pantalla. Se reutiliza cada frame. |
| `render/palette.zig` | Traduce `AppearanceId` a colores de respaldo. |
| `render/wall_renderer.zig` | Lanza un rayo por columna, dibuja pared y rellena `OcclusionBuffer`. |
| `render/world_sprite_renderer.zig` | Proyecta árboles, enemigos y objetos como billboards; selecciona dirección, frame, transparencia y oclusión. |
| `render/player_sprite_renderer.zig` | Dibuja la representación animada del jugador en minimapa, cámara externa o como overlay de primera persona. |
| `render/minimap_renderer.zig` | Dibuja mapa, rayos de depuración, objetos y sprite del jugador en vista superior. |
| `render/first_person_renderer.zig` | Orquesta cielo/suelo, paredes, sprites del mundo y overlay del jugador. |

`first_person_renderer.zig` no implementa DDA ni animación. Solo determina el orden de presentación:

```text
cielo y suelo
→ paredes y oclusores
→ sprites del mundo
→ sprite propio del jugador o viewmodel
→ interfaz
```

### Adaptador Raylib

| Archivo | Responsabilidad |
| --- | --- |
| `platform/raylib/input_adapter.zig` | Convierte teclas Raylib en `PlayerCommand` y cambios de `ViewMode`. |
| `platform/raylib/window.zig` | Inicializa, redimensiona y cierra la ventana; controla inicio y fin de dibujo. |
| `platform/raylib/sprite_atlas.zig` | Carga cada archivo gráfico una sola vez y resuelve un frame lógico a `rl.Image`. Libera todos los recursos. |

`SpriteAtlas` es infraestructura. `SpriteDefinition` conserva IDs de frames; el atlas traduce esos IDs a imágenes concretas.

## Datos de assets

### Manifiesto de arena

`assets/arenas/frozen/arena.zon`:

```zig
.{
    .id = "frozen",
    .geometry = "level/geometry.txt",
    .objects = "level/objects.zon",
    .sprite_manifests = &.{
        "sprites_no_animated/sprites.zon",
        "../../enemies_sprites_animated/mini_pekka/sprite.zon",
        "../../main_characters/ice_wizard/sprite.zon",
    },
    .walls = .{
        .primary = "walls/wall_primary.png",
        .secondary = "walls/wall_secondary.png",
        .bridge = "walls/muro_puente.png",
    },
}
```

Las rutas se resuelven relativas al manifiesto, no al current working directory global.

### Definición de árbol

`assets/arenas/frozen/sprites_no_animated/sprites.zon`:

```zig
.{
    .sprites = &.{
        .{
            .id = "frozen.snow_tree",
            .world_width = 1.3,
            .world_height = 2.7,
            .anchor = .bottom_center,
            .animations = .{
                .idle = .{
                    .front = .{
                        .frames = &.{"arbol_nevado.png"},
                        .fps = 0.0,
                        .loop = false,
                    },
                },
            },
        },
    },
}
```

Un árbol de altura `2.7` es 2.7 veces más alto que una pared estándar. Su base permanece en `z = 0` gracias al ancla `.bottom_center`.

Para un billboard simétrico solo hace falta `front`; el parser puede reutilizarlo para las cuatro direcciones.

### Definición de Mini P.E.K.K.A.

`assets/enemies_sprites_animated/mini_pekka/sprite.zon`:

```zig
.{
    .sprites = &.{
        .{
            .id = "enemy.mini_pekka",
            .world_width = 0.8,
            .world_height = 1.1,
            .anchor = .bottom_center,
            .animations = .{
                .idle = .{
                    .front = .{
                        .frames = &.{
                            "frames/idle_001.png",
                            "frames/idle_002.png",
                            "frames/idle_003.png",
                            "frames/idle_004.png",
                        },
                        .fps = 6.0,
                        .loop = true,
                    },
                },
            },
        },
    },
}
```

La lista explícita determina `1 → 2 → 3 → 4 → 1`. No se debe depender del orden devuelto por el filesystem.

Si Mini P.E.K.K.A. solo tiene una perspectiva, el mismo clip se usa en las cuatro direcciones. Si después aparecen imágenes direccionales, se agregan sin modificar renderer ni gameplay.

### Definición del jugador

`assets/main_characters/ice_wizard/sprite.zon`:

```zig
.{
    .sprites = &.{
        .{
            .id = "player.ice_wizard",
            .world_width = 0.8,
            .world_height = 1.2,
            .anchor = .bottom_center,
            .animations = .{
                .idle = .{
                    .front = .{ .frames = &.{"front/front_001.png"}, .fps = 0.0 },
                    .back = .{ .frames = &.{"back/back_001.png"}, .fps = 0.0 },
                    .left = .{ .frames = &.{"left/left_001.png"}, .fps = 0.0 },
                    .right = .{ .frames = &.{"right/right_001.png"}, .fps = 0.0 },
                },
                .walk = .{
                    .front = .{
                        .frames = &.{
                            "front/front_001.png",
                            "front/front_002.png",
                            "front/front_003.png",
                            "front/front_004.png",
                        },
                        .fps = 8.0,
                        .loop = true,
                    },
                    .back = .{
                        .frames = &.{
                            "back/back_001.png",
                            "back/back_002.png",
                            "back/back_003.png",
                            "back/back_004.png",
                        },
                        .fps = 8.0,
                        .loop = true,
                    },
                    .left = .{
                        .frames = &.{
                            "left/left_001.png",
                            "left/left_002.png",
                            "left/left_003.png",
                            "left/left_004.png",
                        },
                        .fps = 8.0,
                        .loop = true,
                    },
                    .right = .{
                        .frames = &.{
                            "right/right_001.png",
                            "right/right_002.png",
                            "right/right_003.png",
                            "right/right_004.png",
                        },
                        .fps = 8.0,
                        .loop = true,
                    },
                },
            },
        },
    },
}
```

Las listas anteriores son ejemplos: el manifiesto final debe incluir todos los frames disponibles en el orden visual correcto.

### Colocación de objetos

`assets/arenas/frozen/level/objects.zon`:

```zig
.{
    .objects = &.{
        .{
            .id = "tree_01",
            .kind = .decoration,
            .sprite = "frozen.snow_tree",
            .position = .{ .x = 4.5, .y = 7.25, .z = 0.0 },
            .facing_degrees = 0.0,
        },
        .{
            .id = "mini_pekka_01",
            .kind = .enemy,
            .sprite = "enemy.mini_pekka",
            .position = .{ .x = 12.5, .y = 8.5, .z = 0.0 },
            .facing_degrees = 180.0,
            .animation = .idle,
            .animation_phase = 0.0,
        },
        .{
            .id = "mini_pekka_02",
            .kind = .enemy,
            .sprite = "enemy.mini_pekka",
            .position = .{ .x = 14.0, .y = 8.5, .z = 0.0 },
            .facing_degrees = 180.0,
            .animation = .idle,
            .animation_phase = 0.5,
        },
    },
}
```

`animation_phase` opcional evita que todos los enemigos reproduzcan exactamente el mismo frame al mismo tiempo.

## Cómo funciona el renderizado de sprites 3D

### 1. Espacio mundial

El mundo usa unidades de celda:

- Ancho de una celda: `1.0`.
- Altura de un muro estándar: `1.0`.
- Cámara del jugador: por ejemplo `z = 0.5`.
- Árbol: `world_height = 2.7`.
- Mini P.E.K.K.A.: `world_height = 1.1`.

El tamaño visual no cambia colisiones automáticamente. Una decoración de 2.7 unidades puede no bloquear movimiento. Si más adelante debe bloquear, se le añade un collider lógico separado.

### 2. Transformación hacia la cámara

Para un sprite en `(x, y)`:

```text
relative = sprite.position - camera.position
depth    = dot(relative, camera.forward)
lateral  = dot(relative, camera.right)
```

- `depth <= near_plane`: está detrás o demasiado cerca; no se dibuja.
- `lateral` decide su posición horizontal.
- `depth` determina escala y orden.

```text
screen_x = center_x + lateral × projection_plane / depth
```

La posición vertical usa `z`:

```text
screen_y(world_z) = horizon
                    - (world_z - camera_z)
                    × projection_plane / depth
```

Por tanto:

```text
top    = screen_y(sprite.z + sprite.height)
bottom = screen_y(sprite.z)
```

Un sprite más alto que una pared llega al cielo naturalmente; no necesita una clase especial.

### 3. Oclusión correcta para sprites altos

`wall_renderer.zig` llena por columna:

```zig
pub const ColumnOccluder = struct {
    depth: f32,
    top: i32,
    bottom: i32,
};
```

Para cada píxel del sprite:

- Si el sprite está más cerca que el muro, se dibuja.
- Si está detrás y el píxel cae entre `top` y `bottom`, el muro lo oculta.
- Si está detrás pero el píxel está por encima de `top`, puede verse sobre el muro.

Esto es indispensable para un árbol de 2.7 unidades. Un depth buffer con una sola distancia que oculte toda la columna borraría incorrectamente la copa situada sobre el muro.

Si después se implementan paredes de alturas arbitrarias, pisos 3D o múltiples niveles verticales, se puede evolucionar a un depth buffer por píxel. Para el juego actual, distancia más tramo vertical por columna es suficiente.

### 4. Transparencia y orden

Los objetos se ordenan de mayor a menor `depth`. Después se dibujan por columnas:

1. Ignorar píxeles con alpha `0`.
2. Mezclar píxeles con alpha parcial.
3. Aplicar la prueba de oclusión.
4. Recortar contra los límites del framebuffer.

El atlas carga cada imagen una sola vez; el renderer nunca abre archivos durante un frame.

## Convención exacta de `front`, `back`, `left` y `right`

La convención indicada queda definida así:

- `front`: el personaje mira de frente hacia la cámara; vemos su cara.
- `back`: el personaje mira en dirección opuesta; vemos su espalda.
- `left`: el personaje mira hacia el lado izquierdo de la pantalla.
- `right`: el personaje mira hacia el lado derecho de la pantalla.

No describe desde qué lado la cámara observa el cuerpo; describe hacia dónde parece mirar el personaje en la imagen final.

### Selección para un objeto del mundo

Se comparan la orientación del objeto y la cámara:

```text
entity_forward = dirección a la que mira el objeto
to_camera      = dirección desde el objeto hacia la cámara
camera_right   = derecha visible de la cámara

frontness = dot(entity_forward, to_camera)
sideness  = dot(entity_forward, camera_right)
```

Selección:

```text
si abs(frontness) >= abs(sideness):
    frontness > 0  → front
    frontness <= 0 → back
si no:
    sideness > 0   → right
    sideness <= 0  → left
```

Esto da cuatro sectores de 90 grados. Puede añadirse histéresis de unos grados si al rotar la cámara el sprite alterna demasiado cerca de un límite.

### Selección para el jugador en minimapa o cámara externa

En un minimapa con Y creciendo hacia abajo:

```text
dirección dominante hacia abajo    → front
dirección dominante hacia arriba   → back
dirección dominante hacia izquierda → left
dirección dominante hacia derecha   → right
```

Esto respeta la definición visual: al mirar hacia abajo de la pantalla vemos el frente; al mirar hacia arriba vemos la espalda.

## `sprite_player`

El jugador lógico y su sprite no deben ser dos jugadores diferentes.

```text
Player
├── posición y orientación
├── movimiento y colisión
└── SpriteInstance
    ├── sprite_id = player.ice_wizard
    ├── action = idle o walk
    └── reloj de animación
```

`movement_system.zig` actualiza posición y orientación. `animation_system.zig` elige:

- `.idle` cuando no hay desplazamiento.
- `.walk` cuando hay desplazamiento.

`player_sprite_renderer.zig` decide cómo presentar esa misma instancia.

### En minimapa

El sprite se dibuja en la posición del jugador, reemplazando el cuadrado azul actual. La dirección se decide con el ángulo del jugador y los ejes del mapa.

### En primera persona

La cámara ocupa la misma posición que el jugador. Por ello, el cuerpo completo no puede proyectarse como un billboard normal: su profundidad sería cero.

Hay dos opciones válidas:

1. **Overlay/viewmodel**: dibujar después del mundo un sprite anclado a la pantalla. Es apropiado para manos, arma o una representación frontal fija.
2. **Cámara externa**: desplazar la cámara detrás del jugador y renderizarlo como objeto del mundo. Esto convierte la vista en tercera persona.

Si se mantiene primera persona, `player_sprite_renderer.zig` debe usar overlay. Las animaciones `front/back/left/right` completas se aprovechan principalmente en minimapa, selección de personaje, escenas o una cámara externa. No se debe intentar proyectar un billboard en la misma posición de la cámara.

## Flujo completo de carga

```mermaid
sequenceDiagram
    participant Game
    participant ArenaLoader
    participant Parsers
    participant Atlas
    participant State

    Game->>ArenaLoader: load("frozen")
    ArenaLoader->>Parsers: parse arena.zon
    ArenaLoader->>Parsers: parse geometry.txt
    ArenaLoader->>Parsers: parse objects.zon
    ArenaLoader->>Parsers: parse sprite manifests
    ArenaLoader-->>Game: Level + logical definitions + paths
    Game->>Atlas: load all unique frame paths
    Atlas-->>Game: image handles
    Game->>State: create Player and WorldObjects
```

No se cargan imágenes dentro de `WorldObject`, `Player` o render loops.

## Flujo completo de un frame

```mermaid
sequenceDiagram
    participant Game
    participant Input
    participant Movement
    participant Animation
    participant Renderer
    participant Raycaster
    participant Atlas

    Game->>Input: readPlayerCommand()
    Input-->>Game: PlayerCommand
    Game->>Movement: apply(player, map, command, dt)
    Game->>Animation: update(player sprite, world sprites, dt)
    Game->>Renderer: render(state)
    Renderer->>Raycaster: cast per wall column
    Raycaster-->>Renderer: RayHit
    Renderer->>Atlas: resolve selected frames
    Renderer-->>Game: completed framebuffer
```

## Cómo cambiar los archivos actuales

### `src/main.zig`

Actual: importa `minimapa.zig` y llama `run`.

Final:

- Importar `app/game.zig`.
- Crear `Game.init(init)`.
- Ejecutar `game.run()`.
- Liberar con `game.deinit()`.

No debe conocer `Map`, `Player`, `Textures` ni framebuffers.

### `src/minimapa.zig`

Actual: carga mapa, crea ventana, framebuffers, jugador, raycaster y texturas; contiene todo el loop.

Migración:

- Renombrar su responsabilidad principal a `app/game.zig`.
- Mover teclado a `platform/raylib/input_adapter.zig`.
- Mover carga a `resources/arena_loader.zig`.
- Mover vista 2D a `render/minimap_renderer.zig`.
- Mover vista 3D a `render/first_person_renderer.zig`.
- Conservar en `Game` únicamente orquestación y ciclo de vida.

Al terminar, `minimapa.zig` deja de existir.

### `src/map.zig`

Actual: contiene `CellType`, `Appearance`, `Cell`, `Map` y el parser.

Migración:

- `CellType` → `core/world/cell_kind.zig` y renombrarlo `CellKind`.
- `Appearance` → `core/world/appearance_id.zig`.
- `Cell` → `core/world/cell.zig`.
- `Map` y consultas → `core/world/map.zig`.
- `cellFromChar`, BOM, filas y spawn → `resources/level_parser.zig`.

`Map` deja de conocer que `#` significa pared.

### `src/player.zig`

Actual: estado, teclado, movimiento y colisión.

Migración:

- Conservar estado en `core/player/player.zig`.
- Mover llamadas `rl.isKeyDown` a `input_adapter.zig`.
- Mover movimiento y colisión a `movement_system.zig`.
- Agregar referencia lógica al sprite y `AnimationState` del jugador.

`Player` deja de importar Raylib y recibe órdenes.

### `src/Player.zig`

Eliminarlo. Debe existir una sola versión en minúscula durante la transición y después quedar únicamente el nuevo `core/player/player.zig`.

### `src/raycaster.zig`

Actual: define `HitSide`, `RayHit`, DDA y `castAndRender`.

Migración:

- `RayHit` y `Side` → `core/raycast/ray_hit.zig`.
- `castRay` → `core/raycast/raycaster.zig`.
- `castAndRender` → `render/minimap_renderer.zig`.
- Eliminar imports de `Framebuffer`, `Colors` y Raylib.

### `src/Raycaster.zig`

Eliminarlo por la misma colisión de nombres.

### `src/Render.zig`

Actual: mapa 2D, jugador, vista 3D, paredes, texturas, colores y sombreado.

Migración:

- `renderMap` y rayos 2D → `minimap_renderer.zig`.
- `renderPlayer` → `player_sprite_renderer.zig`.
- Fondo y orden de primera persona → `first_person_renderer.zig`.
- Proyección de paredes → `wall_renderer.zig`.
- Muestreo y sombreado de pared puede quedar privado en `wall_renderer.zig`.
- Proyección de árboles/enemigos → `world_sprite_renderer.zig`.
- Mapeo de colores → `palette.zig`.

Cuando sus consumidores hayan migrado, eliminar `Render.zig`.

### `src/framebuffer.zig`

Conservarlo en `render/framebuffer.zig`, pero:

- Extraer o eliminar `Polygon` si continúa sin consumidores.
- Mantener `Vec2` privado o usar `core/math/vec2.zig` si realmente se comparte.
- Añadir `drawPixelAlpha` para sprites semitransparentes.
- Evitar recrear la textura más veces de lo necesario por frame.

### `src/textures.zig`

Actual: rutas de `frozen`, carga de imágenes y elección por `Appearance`.

Migración:

- Rutas y definiciones → manifiestos ZON.
- Carga y liberación Raylib → `platform/raylib/sprite_atlas.zig`.
- Selección de paredes → `wall_renderer.zig` y manifiesto de arena.
- Selección de frames animados → `SpriteDefinition` + `SpriteAtlas`.

Al terminar, `textures.zig` desaparece; no se reemplaza por otro archivo monolítico.

### `src/colors.zig`

Mover las traducciones visuales a `render/palette.zig`. Los colores siguen siendo un respaldo útil cuando falta una textura. `core/world/appearance_id.zig` nunca debe importar Raylib.

### `src/config.zig`

Mover a `config/game_config.zig`. Convertir valores que deban variar entre arenas en datos del manifiesto; conservar aquí únicamente configuración global del juego.

### `src/bufferReader.zig`

Integrar su lectura como helper privado de `arena_loader.zig` o renombrarlo a un módulo de archivo con nombre Zig idiomático. No necesita seguir siendo un módulo público.

### `src/root.zig`

Eliminar el ejemplo de suma. Crear `src/lib.zig` que reexporte módulos reales del núcleo para que `zig build test` pruebe el juego.

### `build.zig`

Modificar para:

- Usar `src/lib.zig` como módulo comprobable.
- Ejecutar tests del núcleo.
- Instalar o copiar `assets/` junto al ejecutable.
- Permitir un asset root configurable en ejecución.
- No depender del binario versionado en `zig-out/`.

### `zig-out/`

Eliminarlo del índice de Git y mantenerlo en `.gitignore`. Es salida reproducible, no código fuente.

## Estrategia de migración sin detener el desarrollo

### Etapa 1 — estabilización

1. Resolver duplicados por mayúsculas/minúsculas.
2. Quitar `zig-out/` del repositorio.
3. Crear `lib.zig` y tests reales.
4. Mantener el comportamiento visual intacto.

### Etapa 2 — núcleo puro

1. Separar `Map` de su parser.
2. Introducir `PlayerCommand`.
3. Extraer `MovementSystem`.
4. Hacer `Raycaster` independiente de render.

### Etapa 3 — renderer dividido

1. Crear `WallRenderer` y `OcclusionBuffer`.
2. Mover minimapa a su renderer.
3. Crear `FirstPersonRenderer` como orquestador.
4. Conservar colores y texturas actuales mientras se comprueba equivalencia.

### Etapa 4 — primer sprite estático

1. Crear `objects.zon`.
2. Cargar `frozen.snow_tree`.
3. Proyectarlo como billboard.
4. Comprobar altura `2.7`, transparencia y oclusión sobre muros.

### Etapa 5 — animación

1. Crear `AnimationClip`, `AnimationState` y `AnimationSystem`.
2. Cargar los cuatro frames de Mini P.E.K.K.A.
3. Reproducir `1 → 2 → 3 → 4 → 1` sin IA.
4. Probar múltiples instancias con imágenes compartidas y fases diferentes.

### Etapa 6 — sprite del jugador

1. Asociar `player.ice_wizard` a `Player`.
2. Elegir `.idle` o `.walk` según movimiento.
3. Aplicar la convención visual front/back/left/right.
4. Sustituir el cuadrado del minimapa.
5. Elegir explícitamente overlay de primera persona o cámara externa; no mezclar ambos modelos.

### Etapa 7 — manifiestos completos

1. Eliminar rutas codificadas de `textures.zig`.
2. Cargar arena, paredes, objetos y sprites desde manifiestos.
3. Normalizar nombres de frames en un commit mecánico separado.
4. Validar que todo frame referenciado exista.

## Pruebas necesarias

| Prueba | Qué garantiza |
| --- | --- |
| Parser de geometría | Ancho consistente, caracteres válidos y un único spawn. |
| Parser de objetos | IDs únicos, referencias existentes y coordenadas válidas. |
| Movimiento | `PlayerCommand` mueve y colisiona sin Raylib. |
| DDA | Distancia, celda y lado correctos. |
| Animación | Secuencia, FPS, loop, pausa y cambio de acción. |
| Dirección | Cámara enfrente → `front`; detrás → `back`; dirección en pantalla → `left/right`. |
| Proyección | Sprite centrado, lateral, detrás de cámara y parcialmente fuera de pantalla. |
| Oclusión alta | Copa de árbol detrás de muro permanece visible sobre el muro. |
| Catálogo | Todos los IDs y archivos declarados existen y no se cargan duplicados. |
| Player sprite | `idle`/`walk` y dirección siguen posición y orientación del mismo `Player`. |

## Criterios de arquitectura terminada

La migración está completa cuando:

- El proyecto sigue siendo un ejecutable monolítico.
- Un clon produce árbol limpio en Windows y Linux.
- `core/` no importa Raylib ni contiene rutas de assets.
- `Map` no conoce caracteres del archivo.
- `Player` no consulta teclas.
- `Raycaster` no dibuja.
- `Render.zig`, `textures.zig` y `minimapa.zig` han sido reemplazados por módulos enfocados.
- La geometría vive en `geometry.txt` y las instancias en `objects.zon`.
- Árboles y decoraciones pueden tener posición y altura continuas.
- Enemigos inmóviles pueden animarse sin IA.
- Todos los frames se cargan una sola vez y se comparten entre instancias.
- `front` siempre significa que el personaje mira hacia la cámara.
- El sprite del jugador usa el mismo estado y posición que el jugador lógico.
- Los assets conservan su agrupación por arena y personaje, pero sus nombres y manifiestos son consistentes.

## Conclusión

La arquitectura ideal no es abandonar el monolito, sino darle límites internos estables. El mapa representa geometría; el nivel combina geometría y objetos; los sprites son instancias visuales independientes de las celdas; la animación avanza por tiempo; el raycaster solo calcula; y los renderers convierten ese estado en píxeles.

Esta división permite terminar las funciones pendientes —pantallas, sprites altos, enemigos animados y jugador direccional— sin que cada una agrande los mismos tres archivos. También deja una ruta clara para añadir posteriormente IA, colisiones de entidades, puertas animadas o varias arenas sin reemplazar la arquitectura otra vez.
