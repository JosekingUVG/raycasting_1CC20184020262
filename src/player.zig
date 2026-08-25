const std = @import("std");
const rl = @import("raylib");

const map_module = @import("map.zig");
const Map = map_module.Map;

const config_module = @import("config.zig");
const Config = config_module.Config;

/// Representa al jugador dentro del mapa 2D.
///
/// Guarda su posición y dirección en píxeles/radianes, y sabe
/// cómo procesar entrada del teclado para moverse, rotar y
/// resolver colisiones contra el mapa.
pub const Player = struct {
    /// Posición del jugador en píxeles (espacio del framebuffer).
    x: f32,
    y: f32,

    /// Ángulo hacia el que mira el jugador, en radianes.
    angle: f32,

    /// Campo de visión del jugador, en radianes.
    ///
    /// Lo usan tanto el minimapa (para dibujar el abanico de
    /// rayos) como la vista 3D (para repartir una columna de
    /// pantalla por cada rayo dentro de este ángulo).
    fov: f32,

    /// Radio del jugador usado para las colisiones contra paredes.
    radius: f32,

    /// Velocidad de desplazamiento, en píxeles por segundo.
    move_speed: f32,

    /// Velocidad de rotación, en radianes por segundo.
    rot_speed: f32,

    /// Tamaño en píxeles de una celda del mapa.
    ///
    /// Se guarda aquí porque el jugador necesita convertir su
    /// posición en píxeles a coordenadas de celda para consultar
    /// al mapa durante las colisiones.
    tile_size: f32,

    /// Crear un jugador ubicado en el punto de spawn del mapa.
    pub fn init(
        map: *const Map,
        tile_size: i32,
    ) Player {
        const tile: f32 = @floatFromInt(tile_size);

        return .{
            .x = (@as(f32, @floatFromInt(map.spawn_x)) + 0.5) * tile,
            .y = (@as(f32, @floatFromInt(map.spawn_y)) + 0.5) * tile,
            .angle = -std.math.pi / 2.0, // Mirando "hacia arriba".
            .fov = Config.fovRadians(),
            .radius = tile * Config.player_radius_ratio,
            .move_speed = tile * Config.player_move_speed_tiles_per_second,
            .rot_speed = Config.rotSpeedRadians(),
            .tile_size = tile,
        };
    }

    /// Procesar entrada del jugador para este cuadro: rotación,
    /// movimiento hacia adelante/atrás, strafe lateral, y
    /// resolución de colisiones contra el mapa.
    pub fn update(
        self: *Player,
        map: *const Map,
        delta_time: f32,
    ) void {
        self.handleRotation(delta_time);
        self.handleMovement(map, delta_time);
    }

    /// Rotar al jugador según las teclas de dirección.
    fn handleRotation(
        self: *Player,
        delta_time: f32,
    ) void {
        if (rl.isKeyDown(.a) or rl.isKeyDown(.left)) {
            self.angle -= self.rot_speed * delta_time;
        }

        if (rl.isKeyDown(.d) or rl.isKeyDown(.right)) {
            self.angle += self.rot_speed * delta_time;
        }
    }

    /// Mover al jugador hacia adelante/atrás (W/S) y lateralmente
    /// en strafe (Q/E), resolviendo colisiones contra el mapa.
    fn handleMovement(
        self: *Player,
        map: *const Map,
        delta_time: f32,
    ) void {
        var forward: f32 = 0.0;
        var strafe: f32 = 0.0;

        if (rl.isKeyDown(.w) or rl.isKeyDown(.up)) {
            forward += 1.0;
        }
        if (rl.isKeyDown(.s) or rl.isKeyDown(.down)) {
            forward -= 1.0;
        }

        if (rl.isKeyDown(.e)) {
            strafe += 1.0;
        }
        if (rl.isKeyDown(.q)) {
            strafe -= 1.0;
        }

        if (forward == 0.0 and strafe == 0.0) {
            return;
        }

        const forward_x = @cos(self.angle);
        const forward_y = @sin(self.angle);

        // El strafe se mueve perpendicular a la dirección de vista.
        const strafe_x = @cos(self.angle + std.math.pi / 2.0);
        const strafe_y = @sin(self.angle + std.math.pi / 2.0);

        const distance = self.move_speed * delta_time;

        const dx = (forward_x * forward + strafe_x * strafe) * distance;
        const dy = (forward_y * forward + strafe_y * strafe) * distance;

        self.tryMove(map, dx, dy);
    }

    /// Intentar mover al jugador por (dx, dy), moviendo cada eje
    /// por separado para poder "deslizar" a lo largo de las
    /// paredes en vez de quedar completamente bloqueado.
    fn tryMove(
        self: *Player,
        map: *const Map,
        dx: f32,
        dy: f32,
    ) void {
        if (!self.collidesAt(map, self.x + dx, self.y)) {
            self.x += dx;
        }

        if (!self.collidesAt(map, self.x, self.y + dy)) {
            self.y += dy;
        }
    }

    /// Verificar si el jugador, ubicado en (new_x, new_y),
    /// colisionaría con alguna celda sólida del mapa.
    ///
    /// Se aproxima al jugador como una caja alrededor de su
    /// radio y se comprueban sus cuatro esquinas.
    fn collidesAt(
        self: *const Player,
        map: *const Map,
        new_x: f32,
        new_y: f32,
    ) bool {
        const corners = [_][2]f32{
            .{ -self.radius, -self.radius },
            .{ self.radius, -self.radius },
            .{ -self.radius, self.radius },
            .{ self.radius, self.radius },
        };

        for (corners) |corner| {
            const check_x = new_x + corner[0];
            const check_y = new_y + corner[1];

            const cell_x: i32 = @intFromFloat(@floor(check_x / self.tile_size));
            const cell_y: i32 = @intFromFloat(@floor(check_y / self.tile_size));

            if (map.isSolid(cell_x, cell_y)) {
                return true;
            }
        }

        return false;
    }
};
