const std = @import("std");
const rl = @import("raylib");

const map_module = @import("map.zig");
const framebuffer_module = @import("framebuffer.zig");
const player_module = @import("Player.zig");

const Map = map_module.Map;
const Framebuffer = framebuffer_module.Framebuffer;
const Player = player_module.Player;

/// Lanza un abanico de rayos desde el jugador y dibuja, sobre el
/// mapa 2D, el segmento desde el jugador hasta el punto donde
/// cada rayo impacta una pared.
///
/// Por ahora solo se usa para visualizar el campo de visión del
/// jugador; el mismo cálculo de impacto (`castRay`) es la base
/// que después se puede reutilizar para renderizar una vista en
/// primera persona.
pub const Raycaster = struct {
    /// Tamaño en píxeles de una celda del mapa.
    tile_size: i32,

    /// Campo de visión del jugador, en radianes.
    fov: f32,

    /// Cantidad de rayos que se lanzan a lo largo del FOV.
    num_rays: usize,

    /// Distancia máxima (en píxeles) que puede recorrer un rayo
    /// antes de darse por vencido.
    max_distance: f32,

    /// Distancia, en píxeles, que avanza cada rayo por paso.
    ///
    /// Un valor más pequeño da resultados más precisos pero es
    /// más costoso computacionalmente.
    step_size: f32,

    /// Color con el que se dibujan los rayos.
    ray_color: rl.Color,

    pub fn init(tile_size: i32) Raycaster {
        return .{
            .tile_size = tile_size,
            .fov = std.math.pi / 3.0, // 60 grados
            .num_rays = 60,
            .max_distance = 400.0,
            .step_size = 2.0,
            .ray_color = rl.Color.yellow,
        };
    }

    /// Resultado de lanzar un único rayo.
    pub const RayHit = struct {
        /// Punto de impacto, en píxeles.
        x: f32,
        y: f32,

        /// Distancia recorrida hasta el impacto, en píxeles.
        distance: f32,

        /// Si el rayo llegó a impactar una pared antes de agotar
        /// `max_distance`.
        hit_wall: bool,
    };

    /// Lanzar todos los rayos del jugador y dibujarlos sobre el
    /// framebuffer, encima del mapa.
    pub fn castAndRender(
        self: *const Raycaster,
        framebuffer: *Framebuffer,
        map: *const Map,
        player: *const Player,
    ) void {
        const half_fov = self.fov / 2.0;

        const angle_step = if (self.num_rays > 1)
            self.fov / @as(f32, @floatFromInt(self.num_rays - 1))
        else
            0.0;

        var i: usize = 0;

        while (i < self.num_rays) : (i += 1) {
            const ray_angle =
                player.angle - half_fov +
                angle_step * @as(f32, @floatFromInt(i));

            const hit = self.castRay(map, player, ray_angle);

            framebuffer.drawLine(
                .{
                    .x = @intFromFloat(player.x),
                    .y = @intFromFloat(player.y),
                },
                .{
                    .x = @intFromFloat(hit.x),
                    .y = @intFromFloat(hit.y),
                },
                self.ray_color,
            );
        }
    }

    /// Lanzar un único rayo desde el jugador con un ángulo dado,
    /// avanzando paso a paso hasta encontrar una celda sólida.
    pub fn castRay(
        self: *const Raycaster,
        map: *const Map,
        player: *const Player,
        angle: f32,
    ) RayHit {
        const dir_x = @cos(angle);
        const dir_y = @sin(angle);

        const tile: f32 = @floatFromInt(self.tile_size);

        var distance: f32 = 0.0;

        var hit_x = player.x;
        var hit_y = player.y;
        var hit_wall = false;

        while (distance < self.max_distance) : (distance += self.step_size) {
            hit_x = player.x + dir_x * distance;
            hit_y = player.y + dir_y * distance;

            const cell_x: i32 = @intFromFloat(@floor(hit_x / tile));
            const cell_y: i32 = @intFromFloat(@floor(hit_y / tile));

            if (map.isSolid(cell_x, cell_y)) {
                hit_wall = true;
                break;
            }
        }

        return .{
            .x = hit_x,
            .y = hit_y,
            .distance = distance,
            .hit_wall = hit_wall,
        };
    }
};
