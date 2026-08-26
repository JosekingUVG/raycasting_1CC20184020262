const std = @import("std");
const rl = @import("raylib");

const map_module = @import("map.zig");
const framebuffer_module = @import("framebuffer.zig");
const player_module = @import("player.zig");
const config_module = @import("config.zig");

const Map = map_module.Map;
const CellType = map_module.CellType;
const Framebuffer = framebuffer_module.Framebuffer;
const Player = player_module.Player;
const Config = config_module.Config;

const colors_module = @import("colors.zig");
const Colors = colors_module.Colors;

/// Indica si un rayo golpeó una cara "vertical" (los lados
/// izquierdo/derecho de una celda) u "horizontal" (los lados
/// arriba/abajo). Sirve para oscurecer una de las dos caras y
/// reforzar la sensación de profundidad en la vista 3D.
pub const HitSide = enum {
    horizontal,
    vertical,
};

/// Resultado de lanzar un único rayo desde el jugador.
pub const RayHit = struct {
    /// Si el rayo llegó a impactar una celda sólida antes de
    /// agotar la distancia máxima.
    hit: bool,

    /// Distancia recorrida en línea recta desde el jugador hasta
    /// el punto de impacto, en píxeles.
    ///
    /// Esta es la distancia "cruda": para dibujar la vista 3D sin
    /// efecto de ojo de pez hay que corregirla multiplicándola por
    /// `cos(ray_angle - player.angle)` antes de usarla.
    distance: f32,

    /// Coordenadas de la celda del mapa donde ocurrió el impacto.
    map_x: i32,
    map_y: i32,

    /// Punto exacto de impacto, en píxeles.
    hit_x: f32,
    hit_y: f32,

    /// Qué cara de la celda golpeó el rayo.
    side: HitSide,

    /// Tipo de celda que fue golpeada (pared, ventana, puerta...).
    tile_type: CellType,
};

/// Lanza rayos desde el jugador y calcula sus impactos contra el
/// mapa. También sabe dibujar el abanico de rayos sobre el
/// minimapa 2D, principalmente como herramienta de depuración.
pub const Raycaster = struct {
    /// Tamaño en píxeles de una celda del mapa.
    tile_size: i32,

    /// Distancia máxima (en píxeles) que puede recorrer un rayo
    /// antes de darse por vencido.
    max_distance: f32,

    /// Cantidad de rayos que se dibujan sobre el minimapa 2D.
    ///
    /// La vista 3D no usa este valor: ahí se lanza un rayo por
    /// cada columna de la pantalla.
    minimap_ray_count: usize,

    /// Color con el que se dibujan los rayos sobre el minimapa.
    ray_color: rl.Color,

    pub fn init(tile_size: i32) Raycaster {
        const tile: f32 = @floatFromInt(tile_size);

        return .{
            .tile_size = tile_size,
            .max_distance = Config.ray_max_distance_tiles * tile,
            .minimap_ray_count = Config.minimap_ray_count,
            .ray_color = Colors.ray_2d,
        };
    }

    /// Lanzar un único rayo desde (player_x, player_y) con un
    /// ángulo dado, usando "Digital Differential Analysis" (DDA)
    /// para saltar de celda en celda hasta encontrar una sólida.
    ///
    /// DDA es mucho más preciso y barato que avanzar el rayo en
    /// pasos fijos: en vez de "caminar" píxel a píxel, calcula
    /// directamente la distancia hasta el siguiente borde de
    /// celda en X y en Y, y siempre avanza al borde más cercano.
    pub fn castRay(
        self: *const Raycaster,
        map: *const Map,
        player_x: f32,
        player_y: f32,
        angle: f32,
    ) RayHit {
        const tile: f32 = @floatFromInt(self.tile_size);

        const dir_x = @cos(angle);
        const dir_y = @sin(angle);

        var map_x: i32 = @intFromFloat(@floor(player_x / tile));
        var map_y: i32 = @intFromFloat(@floor(player_y / tile));

        // Distancia (en píxeles) que hay que avanzar sobre el
        // rayo para cruzar una celda completa en X o en Y.
        const delta_dist_x = if (dir_x == 0.0)
            std.math.inf(f32)
        else
            @abs(tile / dir_x);

        const delta_dist_y = if (dir_y == 0.0)
            std.math.inf(f32)
        else
            @abs(tile / dir_y);

        var step_x: i32 = undefined;
        var step_y: i32 = undefined;

        // Distancia inicial (en píxeles) hasta el primer borde de
        // celda que se cruza en X y en Y.
        var side_dist_x: f32 = undefined;
        var side_dist_y: f32 = undefined;

        if (dir_x < 0.0) {
            step_x = -1;
            side_dist_x =
                (player_x - @as(f32, @floatFromInt(map_x)) * tile) / -dir_x;
        } else {
            step_x = 1;
            side_dist_x =
                (@as(f32, @floatFromInt(map_x + 1)) * tile - player_x) / dir_x;
        }

        if (dir_y < 0.0) {
            step_y = -1;
            side_dist_y =
                (player_y - @as(f32, @floatFromInt(map_y)) * tile) / -dir_y;
        } else {
            step_y = 1;
            side_dist_y =
                (@as(f32, @floatFromInt(map_y + 1)) * tile - player_y) / dir_y;
        }

        var side: HitSide = .vertical;
        var distance: f32 = 0.0;
        var hit_wall = false;

        // Avanzar celda por celda, siempre hacia el borde más
        // cercano, hasta chocar con una celda sólida o agotar la
        // distancia máxima permitida.
        while (distance < self.max_distance) {
            if (side_dist_x < side_dist_y) {
                distance = side_dist_x;
                side_dist_x += delta_dist_x;
                map_x += step_x;
                side = .vertical;
            } else {
                distance = side_dist_y;
                side_dist_y += delta_dist_y;
                map_y += step_y;
                side = .horizontal;
            }

            if (map.blocksRay(map_x, map_y)) {
                hit_wall = true;
                break;
            }
        }

        const hit_x = player_x + dir_x * distance;
        const hit_y = player_y + dir_y * distance;

        const tile_type: CellType = if (map.getCell(map_x, map_y)) |cell|
            cell.cell_type
        else
            .wall;

        return .{
            .hit = hit_wall,
            .distance = distance,
            .map_x = map_x,
            .map_y = map_y,
            .hit_x = hit_x,
            .hit_y = hit_y,
            .side = side,
            .tile_type = tile_type,
        };
    }

    /// Lanzar el abanico de rayos del jugador y dibujarlos sobre
    /// el framebuffer, encima del minimapa 2D. Sirve para
    /// depurar visualmente el campo de visión del jugador.
    pub fn castAndRender(
        self: *const Raycaster,
        framebuffer: *Framebuffer,
        map: *const Map,
        player: *const Player,
    ) void {
        const half_fov = player.fov / 2.0;

        const angle_step = if (self.minimap_ray_count > 1)
            player.fov / @as(f32, @floatFromInt(self.minimap_ray_count - 1))
        else
            0.0;

        var i: usize = 0;

        while (i < self.minimap_ray_count) : (i += 1) {
            const ray_angle =
                player.angle - half_fov +
                angle_step * @as(f32, @floatFromInt(i));

            const hit = self.castRay(
                map,
                player.x,
                player.y,
                ray_angle,
            );

            framebuffer.drawLine(
                .{
                    .x = @intFromFloat(player.x),
                    .y = @intFromFloat(player.y),
                },
                .{
                    .x = @intFromFloat(hit.hit_x),
                    .y = @intFromFloat(hit.hit_y),
                },
                self.ray_color,
            );
        }
    }
};
