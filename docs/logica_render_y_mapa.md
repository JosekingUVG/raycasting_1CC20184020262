# Lógica del mapa y del render

Este documento explica cómo se representa el mapa, cómo se genera la vista 2D y cómo se convierte la información del mundo en una proyección 3D.

## 1. El mapa como cuadrícula

El mapa principal es una matriz de celdas definida en [../src/core/world/map.zig](../src/core/world/map.zig):

```zig
pub const Map = struct {
    width: usize,
    height: usize,
    cells: []Cell,
    spawn_x: usize,
    spawn_y: usize,
};
```

Cada celda contiene un tipo lógico y una apariencia visual:

```zig
pub const Cell = struct {
    kind: CellKind,
    appearance: AppearanceId,
};
```

Las celdas no son solo “bloques”; también tienen comportamiento:

- si son sólidas,
- si bloquean el rayo,
- si son transitable,
- si representan un suelo o una pared.

La semántica está en [../src/core/world/cell_kind.zig](../src/core/world/cell_kind.zig).

## 2. Cómo se interpreta un mapa

El parseo del mundo se hace desde texto en [../src/resources/level_parser.zig](../src/resources/level_parser.zig).

El parser:

- elimina BOM,
- normaliza líneas,
- valida que todos los renglones tengan el mismo ancho,
- convierte cada carácter del mapa a una `Cell`,
- detecta exactamente un `P` como punto de spawn.

Ejemplo de conversión:

```zig
return switch (character) {
    '#' => cell(.wall, .wall_primary),
    'R' => cell(.wall, .wall_secondary),
    'B' => cell(.bridge_wall, .bridge_wall),
    '=' => cell(.bridge_floor, .bridge_floor),
    '~' => cell(.river, .river),
    'D' => cell(.door, .door),
    '.' => cell(.floor, .floor),
    'P' => cell(.player_spawn, .none),
    ' ' => cell(.empty, .none),
    else => error.InvalidMapCharacter,
};
```

Esto permite separar la representación del juego de la apariencia visual concreta. El mapa dice “qué es” y la arena dice “cómo se ve”.

## 3. Vista mínima del mapa

La vista 2D se renderiza en [../src/render/minimap_renderer.zig](../src/render/minimap_renderer.zig).

La lógica es esta:

1. dibuja el mapa en cuadrícula,
2. dibuja los rayos desde el jugador,
3. dibuja el avatar del jugador,
4. repite cada frame.

La parte importante es la línea de rayos:

```zig
const half_fov = player.fov / 2.0;
const step = if (self.ray_count > 1)
    player.fov / @as(f32, @floatFromInt(self.ray_count - 1))
else
    0.0;

const angle = player.angle - half_fov + step * @as(f32, @floatFromInt(i));
const hit = raycaster.castRay(map, player.x, player.y, angle);
```

Se lanza una serie de rayos alrededor del ángulo del jugador y cada uno se dibuja como una línea de la posición del jugador hasta el punto de impacto:

```zig
framebuffer.drawLine(
    .{ .x = @intFromFloat(player.x), .y = @intFromFloat(player.y) },
    .{ .x = @intFromFloat(hit.hit_x), .y = @intFromFloat(hit.hit_y) },
    Palette.ray_2d,
);
```

Esto permite ver la geometría del rayo sobre el mapa.

## 4. Rendereo 3D

La vista “primera persona” está en [../src/render/first_person_renderer.zig](../src/render/first_person_renderer.zig).

El render 3D hace este cálculo por columna:

```zig
const camera_x = @as(f32, @floatFromInt(screen_x)) / @as(f32, @floatFromInt(width));
const ray_angle = player.angle - half_fov + camera_x * player.fov;
const hit = raycaster.castRay(map, player.x, player.y, ray_angle);
```

Esto significa que cada columna de pantalla representa un rayo con un ángulo ligeramente distinto. El resultado del rayo indica la pared visible en esa dirección.

## 5. Proyección perspectiva

La base de la proyección es esta:

```zig
const projection = (@as(f32, @floatFromInt(width)) / 2.0) / @tan(player.fov / 2.0);
```

Esto suele leerse como la distancia focal virtual. La pared se dibuja con una altura que depende de la distancia real:

```zig
const corrected_distance = hit.distance * @cos(ray_angle - player.angle);
const safe_distance = @max(corrected_distance, 0.001);
var wall_height = (projection * tile) / safe_distance;
```

Es decir:

$$
H = \frac{P \cdot T}{D}
$$

- $P$ = distancia de proyección,
- $T$ = tamaño del tile,
- $D$ = distancia corregida de la pared.

Cuanto más lejos está una pared, más pequeña se dibuja.

## 6. Suelo y techo

Además de las paredes, el renderer pinta suelo y cielo en [../src/render/first_person_renderer.zig](../src/render/first_person_renderer.zig).

La lógica usa una dirección de rayo por cada columna de pantalla y, a partir del ángulo, calcula un punto del mundo en cada altura de pantalla:

```zig
const distance = ((camera_height * projection) / p) / safe_fisheye;
const world_x = player.x + cos_ray * distance;
const world_y = player.y + sin_ray * distance;
```

Esto permite mapear un punto de la pantalla a una posición del mundo para dibujar el suelo y el cielo en una proyección pseudo-3D.

## 7. Texturas y apariencia

Cuando hay una textura disponible, el raycast convierte la intersección con la pared en un valor de textura apropiado:

```zig
const wall_coord = switch (hit.side) {
    .vertical => hit.hit_y / tile,
    .horizontal => hit.hit_x / tile,
};
const fraction = wall_coord - @floor(wall_coord);
```

Ese `fraction` se usa para elegir qué parte exacta de la textura se pinta en la columna de la pared.

## 8. Flujo completo del render

La secuencia general es:

```text
Game.update() -> MovementSystem.update()
Game.render() -> selecciona vista minimapa o 3D

Si vista 2D:
    dibujar mapa
    dibujar rayos
    dibujar jugador

Si vista 3D:
    dibujar suelo y cielo
    por cada columna:
        lanzar rayo
        calcular distancia
        proyectar altura de pared
        colorear o texturizar columna
```

## 9. Relación con la arquitectura

La renderización depende del estado del juego, pero no debe decidir la lógica del juego. El render solo lee:

- posición del jugador,
- mapa,
- configuración del FOV,
- texturas y apariencia,
- distancia de impacto del rayo.

Eso mantiene el sistema claro: el núcleo calcula el mundo, y el render lo presenta.

## 10. Resumen

El proyecto combina tres ideas principales:

1. un mapa representado como cuadrícula,
2. un jugador con posición, ángulo y velocidad,
3. un sistema de raycasting que proyecta la información del mundo a una escena 3D.

El resultado final es una vista pseudo-3D con colisiones, campo de visión, movimiento realista y una comprensión geométrica limpia de cada elemento del juego.
