# Lógica del jugador y del movimiento

Este documento explica cómo se crea el jugador, cómo se guarda su estado y cómo se calcula el desplazamiento dentro del mapa.

## 1. Punto de entrada: creación del jugador

La instancia del jugador no aparece de forma aislada; se crea dentro del ciclo de inicialización del juego en [../src/app/game.zig](../src/app/game.zig).

El flujo del inicio es este:

1. Se carga el archivo del mapa.
2. Se parsea su geometría con el lector de niveles.
3. Se construye el estado del juego con `map` y `player`.
4. Se crea el `Raycaster` y los renderers.
5. Se inicializa el jugador usando la posición de spawn del mapa.

La definición del jugador está en [../src/core/player/player.zig](../src/core/player/player.zig):

```zig
pub const Player = struct {
    x: f32,
    y: f32,
    angle: f32,
    fov: f32,
    radius: f32,
    move_speed: f32,
    rot_speed: f32,
    tile_size: f32,
    sprite: ?SpriteInstance = null,
};
```

El constructor hace lo siguiente:

```zig
const tile: f32 = @floatFromInt(tile_size);
return .{
    .x = (@as(f32, @floatFromInt(map.spawn_x)) + 0.5) * tile,
    .y = (@as(f32, @floatFromInt(map.spawn_y)) + 0.5) * tile,
    .angle = -std.math.pi / 2.0,
    .fov = fov,
    .radius = tile * radius_ratio,
    .move_speed = tile * move_speed_tiles_per_second,
    .rot_speed = rotation_speed,
    .tile_size = tile,
};
```

### Qué significa esto

- El jugador nace en el centro de la celda de spawn: `(+ 0.5) * tile`.
- La orientación inicial es `-pi/2`, es decir, mirando hacia arriba.
- `radius` define el tamaño del “círculo de colisión” del jugador.
- `move_speed` se expresa en pixels por segundo, no en tiles por segundo.
- `tile_size` se usa tanto para físicas como para la representación del mapa.

## 2. Estado del juego

El estado del juego se guarda en [../src/app/game_state.zig](../src/app/game_state.zig):

```zig
pub const GameState = struct {
    map: Map,
    player: Player,
    view_mode: ViewMode = .minimap,
};
```

La idea es sencilla: el juego no guarda un “estado enorme” disperso; guarda únicamente lo necesario para que el sistema de render y movimiento opere sobre un estado central y legible.

## 3. Entrada del jugador

La entrada del teclado se transforma en un comando en [../src/platform/raylib/input_adapter.zig](../src/platform/raylib/input_adapter.zig):

```zig
pub const PlayerCommand = struct {
    forward: f32 = 0.0,
    strafe: f32 = 0.0,
    turn: f32 = 0.0,
};
```

Con esto:

- `forward` representa movimiento hacia delante/atrás.
- `strafe` representa desplazamiento lateral.
- `turn` representa giro izquierda/derecha.

Se interpreta así:

- `W`/`↑`: `forward += 1`
- `S`/`↓`: `forward -= 1`
- `A`/`←`: `turn -= 1`
- `D`/`→`: `turn += 1`
- `E`: `strafe += 1`
- `Q`: `strafe -= 1`

## 4. Movimiento con trigonometría

La lógica real del desplazamiento está en [../src/core/player/movement_system.zig](../src/core/player/movement_system.zig):

```zig
player.angle += command.turn * player.rot_speed * delta_time;

const forward_x = @cos(player.angle);
const forward_y = @sin(player.angle);
const strafe_x = @cos(player.angle + std.math.pi / 2.0);
const strafe_y = @sin(player.angle + std.math.pi / 2.0);
const distance = player.move_speed * delta_time;
const dx = (forward_x * command.forward + strafe_x * command.strafe) * distance;
const dy = (forward_y * command.forward + strafe_y * command.strafe) * distance;
```

### Cómo se calcula la dirección

La dirección del movimiento se descompone en dos ejes:

- Dirección hacia delante: $(\cos(\theta), \sin(\theta))$
- Dirección lateral: $(\cos(\theta + \pi/2), \sin(\theta + \pi/2))$

Esto permite combinar movimiento frontal + lateral en una sola operación vectorial:

$$
\Delta x = (\cos(\theta) \cdot f + \cos(\theta + \pi/2) \cdot s) \cdot v \cdot \Delta t
$$

$$
\Delta y = (\sin(\theta) \cdot f + \sin(\theta + \pi/2) \cdot s) \cdot v \cdot \Delta t
$$

Donde:

- $\theta$ es el ángulo del jugador.
- $f$ es el valor de avance (`forward`).
- $s$ es el valor de desplazamiento lateral (`strafe`).
- $v$ es la velocidad de movimiento.
- $\Delta t$ es el delta time.

## 5. Colisiones

Antes de mover al jugador, el sistema comprueba si la nueva posición colisiona con un bloque del mapa.

```zig
fn tryMove(player: *Player, map: *const Map, dx: f32, dy: f32) void {
    if (!collidesAt(player, map, player.x + dx, player.y)) player.x += dx;
    if (!collidesAt(player, map, player.x, player.y + dy)) player.y += dy;
}
```

Este método aplica el movimiento por separado en X e Y para evitar que el jugador atraviese paredes diagonales.

La colisión se verifica tomando cuatro esquinas del personaje:

```zig
const corners = [_][2]f32{
    .{ -player.radius, -player.radius },
    .{ player.radius, -player.radius },
    .{ -player.radius, player.radius },
    .{ player.radius, player.radius },
};
```

Luego, para cada esquina, calcula su celda del mapa:

```zig
const cell_x: i32 = @intFromFloat(@floor((x + corner[0]) / player.tile_size));
const cell_y: i32 = @intFromFloat(@floor((y + corner[1]) / player.tile_size));
```

Si cualquiera de esas celdas es sólida, la posición queda bloqueada.

## 6. Regla de comportamiento

La lógica genera una separación clara entre:

- entrada del usuario,
- cálculo del vector de desplazamiento,
- comprobación de colisiones,
- actualización del estado del jugador.

Eso hace que el sistema sea fácil de testear y de mantener.

## 7. Resumen del flujo

El flujo del jugador es:

```text
Input -> PlayerCommand -> player.angle += turn * rot_speed * dt
                   -> direction vector from angle
                   -> dx / dy based on forward + strafe
                   -> tryMove with collision checks
                   -> update player.x, player.y
```

En otras palabras, el jugador no “teletransporta” en el mapa; siempre se mueve con una velocidad temporal, una orientación angular y una validación física de espacio libre.
