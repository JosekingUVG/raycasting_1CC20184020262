const std = @import("std");
const rl = @import("raylib");

const map_module = @import("map.zig");
const framebuffer_module = @import("framebuffer.zig");
const player_module = @import("player.zig");
const raycaster_module = @import("raycaster.zig");
const config_module = @import("config.zig");

const Map = map_module.Map;
const Cell = map_module.Cell;
const CellType = map_module.CellType;
const Appearance = map_module.Appearance;

const Framebuffer = framebuffer_module.Framebuffer;
const Player = player_module.Player;

const Raycaster = raycaster_module.Raycaster;
const RayHit = raycaster_module.RayHit;
const HitSide = raycaster_module.HitSide;

const Config = config_module.Config;

const colors_module = @import("colors.zig");
const Colors = colors_module.Colors;

const textures_module = @import("textures.zig");
const Textures = textures_module.Textures;

pub const Renderer = struct {
    /// Tamaño en píxeles de una celda del mapa.
    ///
    /// Por ejemplo:
    /// tile_size = 32
    ///
    /// significa que cada celda se dibuja como un
    /// rectángulo de 32 × 32 píxeles.
    tile_size: i32,

    /// Desplazamiento horizontal del mapa en la pantalla.
    offset_x: i32,

    /// Desplazamiento vertical del mapa en la pantalla.
    offset_y: i32,

    /// Crear un Renderer.
    pub fn init(tile_size: i32) Renderer {
        return .{
            .tile_size = tile_size,
            .offset_x = 0,
            .offset_y = 0,
        };
    }

    /// Cambiar la posición donde comienza a dibujarse el mapa.
    pub fn setOffset(
        self: *Renderer,
        x: i32,
        y: i32,
    ) void {
        self.offset_x = x;
        self.offset_y = y;
    }

    /// Dibujar todas las celdas del mapa.
    pub fn renderMap(
        self: *const Renderer,
        framebuffer: *Framebuffer,
        map: *const Map,
    ) void {
        for (map.cells, 0..) |cell, index| {
            // -----------------------------------------
            // Coordenadas de la celda dentro del mapa
            // -----------------------------------------

            const map_x = index % map.width;
            const map_y = index / map.width;

            // -----------------------------------------
            // Convertir coordenadas del mapa a píxeles
            // -----------------------------------------

            const pixel_x =
                self.offset_x +
                @as(i32, @intCast(map_x)) * self.tile_size;

            const pixel_y =
                self.offset_y +
                @as(i32, @intCast(map_y)) * self.tile_size;

            // -----------------------------------------
            // Dibujar una celda
            // -----------------------------------------

            self.renderCell(
                framebuffer,
                cell,
                pixel_x,
                pixel_y,
            );
        }
    }

    /// Dibujar una sola celda.
    ///
    /// Esta función separa el recorrido del mapa de la forma
    /// específica en la que se dibuja una celda.
    ///
    /// Actualmente utiliza colores.
    /// Posteriormente podrá utilizar texturas.
    fn renderCell(
        self: *const Renderer,
        framebuffer: *Framebuffer,
        cell: Cell,
        pixel_x: i32,
        pixel_y: i32,
    ) void {
        drawCellColor(
            framebuffer,
            cell,
            pixel_x,
            pixel_y,
            self.tile_size,
        );
    }

    /// Dibujar al jugador sobre el mapa: un cuerpo (círculo
    /// aproximado con un pequeño cuadrado) y una línea que indica
    /// hacia dónde está mirando.
    pub fn renderPlayer(
        self: *const Renderer,
        framebuffer: *Framebuffer,
        player: *const Player,
    ) void {
        const pixel_x: i32 =
            self.offset_x + @as(i32, @intFromFloat(player.x));

        const pixel_y: i32 =
            self.offset_y + @as(i32, @intFromFloat(player.y));

        // -----------------------------------------
        // Cuerpo del jugador
        // -----------------------------------------

        const body_radius: i32 = @intFromFloat(@max(player.radius, 2.0));

        framebuffer.drawRectangle(
            .{
                .x = pixel_x - body_radius,
                .y = pixel_y - body_radius,
            },
            body_radius * 2,
            body_radius * 2,
            Colors.player_body_2d,
        );

        // -----------------------------------------
        // Línea de dirección
        // -----------------------------------------

        const direction_length: f32 =
            @as(f32, @floatFromInt(self.tile_size)) * 1.5;

        const direction_x =
            pixel_x + @as(i32, @intFromFloat(@cos(player.angle) * direction_length));

        const direction_y =
            pixel_y + @as(i32, @intFromFloat(@sin(player.angle) * direction_length));

        framebuffer.drawLine(
            .{ .x = pixel_x, .y = pixel_y },
            .{ .x = direction_x, .y = direction_y },
            Colors.player_direction_2d,
        );
    }

    /// Dibujar la vista 3D simulada del jugador: se lanza un rayo
    /// por cada columna de la pantalla y se dibuja como una línea
    /// vertical cuya altura depende de la distancia hasta la
    /// pared golpeada. Es la clásica técnica de raycasting al
    /// estilo Wolfenstein 3D.
    pub fn renderView3D(
        self: *const Renderer,
        framebuffer: *Framebuffer,
        map: *const Map,
        player: *const Player,
        raycaster: *const Raycaster,
        textures: *const Textures,
    ) void {
        _ = self;

        const screen_width = framebuffer.width;
        const screen_height = framebuffer.height;
        const horizon = @divTrunc(screen_height, 2);

        // -----------------------------------------------------
        // 1. Techo y suelo
        // -----------------------------------------------------

        framebuffer.drawRectangle(
            .{ .x = 0, .y = 0 },
            screen_width,
            horizon,
            Colors.ceiling_3d,
        );

        framebuffer.drawRectangle(
            .{ .x = 0, .y = horizon },
            screen_width,
            screen_height - horizon,
            Colors.floor_3d,
        );

        // -----------------------------------------------------
        // 2. Distancia al plano de proyección
        // -----------------------------------------------------

        const projection_plane_distance =
            (@as(f32, @floatFromInt(screen_width)) / 2.0) /
            @tan(player.fov / 2.0);

        const half_fov = player.fov / 2.0;

        // -----------------------------------------------------
        // 3. Un rayo por columna de pantalla
        // -----------------------------------------------------

        var screen_x: i32 = 0;

        while (screen_x < screen_width) : (screen_x += 1) {
            const camera_x =
                @as(f32, @floatFromInt(screen_x)) /
                @as(f32, @floatFromInt(screen_width));

            const ray_angle =
                player.angle - half_fov + camera_x * player.fov;

            const hit = raycaster.castRay(
                map,
                player.x,
                player.y,
                ray_angle,
            );

            if (!hit.hit) {
                continue;
            }

            // -------------------------------------------------
            // 4. Corregir el efecto de ojo de pez
            // -------------------------------------------------

            const corrected_distance =
                hit.distance * @cos(ray_angle - player.angle);

            const safe_distance = @max(corrected_distance, 0.001);

            // -------------------------------------------------
            // 5. Altura de la pared en esta columna
            // -------------------------------------------------

            var wall_height = projection_plane_distance / safe_distance;

            const max_height: f32 =
                @as(f32, @floatFromInt(screen_height)) *
                Config.max_wall_height_ratio;

            wall_height = @min(wall_height, max_height);

            const wall_height_i32: i32 = @intFromFloat(wall_height);

            const wall_top =
                horizon - @divTrunc(wall_height_i32, 2);

            const wall_bottom =
                horizon + @divTrunc(wall_height_i32, 2);

            // -------------------------------------------------
            // 6. Textura (o color de respaldo) según la celda
            //    golpeada y la cara que golpeó el rayo
            // -------------------------------------------------

            const hit_cell = map.getCell(hit.map_x, hit.map_y);
            const appearance = if (hit_cell) |cell|
                cell.appearance
            else
                Appearance.wall_primary;

            if (textures.imageFor(appearance)) |image| {
                drawTexturedWallColumn(
                    framebuffer,
                    image,
                    raycaster.tile_size,
                    screen_x,
                    wall_top,
                    wall_bottom,
                    hit,
                );
            } else {
                const wall_color = colorFromHit(hit.tile_type, hit.side);

                framebuffer.drawRectangle(
                    .{ .x = screen_x, .y = wall_top },
                    1,
                    wall_bottom - wall_top,
                    wall_color,
                );
            }
        }
    }
};

/// Dibujar una columna de pared texturizada.
///
/// Es el equivalente "con textura" de dibujar un rectángulo de un
/// color plano: en vez de un solo color, se recorre pixel por
/// pixel muestreando la imagen de la pared.
///
/// - La coordenada horizontal de la textura (`tex_x`) es fija
///   para toda la columna: depende de en qué punto exacto de la
///   cara de la pared golpeó el rayo (`hit.hit_x`/`hit.hit_y`),
///   no de en qué píxel de pantalla estamos.
/// - La coordenada vertical (`tex_y`) sí cambia en cada píxel:
///   recorre la imagen de arriba a abajo a medida que bajamos por
///   la columna, sin importar cuán alta o baja se dibuje.
fn drawTexturedWallColumn(
    framebuffer: *Framebuffer,
    image: rl.Image,
    tile_size: i32,
    screen_x: i32,
    wall_top: i32,
    wall_bottom: i32,
    hit: RayHit,
) void {
    const column_height = wall_bottom - wall_top;

    if (column_height <= 0) {
        return;
    }

    // -------------------------------------------------------
    // Coordenada horizontal de textura (u)
    // -------------------------------------------------------
    //
    // Si el rayo golpeó una cara "vertical" (los lados
    // izquierdo/derecho de una celda), lo que varía a lo largo de
    // esa pared es la coordenada Y del impacto. Si golpeó una
    // cara "horizontal" (arriba/abajo), lo que varía es la X.

    const tile: f32 = @floatFromInt(tile_size);

    const wall_coord = switch (hit.side) {
        .vertical => hit.hit_y / tile,
        .horizontal => hit.hit_x / tile,
    };

    // Parte fraccionaria: en qué punto (0.0 a 1.0) de la celda
    // golpeada cayó el rayo.
    const wall_fraction = wall_coord - @floor(wall_coord);

    const image_width_f: f32 = @floatFromInt(image.width);
    const image_height_f: f32 = @floatFromInt(image.height);

    const tex_x = clampInt(
        @as(i32, @intFromFloat(wall_fraction * image_width_f)),
        0,
        image.width - 1,
    );

    // -------------------------------------------------------
    // Recorrer la columna de pantalla, muestreando una fila de
    // textura distinta por cada píxel.
    // -------------------------------------------------------

    const column_height_f: f32 = @floatFromInt(column_height);

    var y: i32 = wall_top;

    while (y < wall_bottom) : (y += 1) {
        const progress: f32 =
            @as(f32, @floatFromInt(y - wall_top)) / column_height_f;

        const tex_y = clampInt(
            @as(i32, @intFromFloat(progress * image_height_f)),
            0,
            image.height - 1,
        );

        var color = image.getColor(tex_x, tex_y);

        // Mismo truco que con los colores planos: oscurecer la
        // cara horizontal para reforzar la sensación de
        // profundidad.
        if (hit.side == .horizontal) {
            color = darken(color);
        }

        framebuffer.drawPixel(
            .{ .x = screen_x, .y = y },
            color,
        );
    }
}

fn clampInt(value: i32, min: i32, max: i32) i32 {
    return std.math.clamp(value, min, max);
}

/// Dibujar temporalmente una celda utilizando un color.
///
/// Más adelante esta función puede ser reemplazada por una
/// función como `drawCellTexture`.
fn drawCellColor(
    framebuffer: *Framebuffer,
    cell: Cell,
    pixel_x: i32,
    pixel_y: i32,
    tile_size: i32,
) void {
    const maybe_color = colorFromCell(cell);

    // Las celdas exteriores no necesitan dibujarse.
    const color = maybe_color orelse return;

    framebuffer.drawRectangle(
        .{
            .x = pixel_x,
            .y = pixel_y,
        },
        tile_size,
        tile_size,
        color,
    );
}

/// Obtener temporalmente el color que representa una celda.
///
/// Retorna `null` cuando la celda no debe dibujarse.
fn colorFromCell(cell: Cell) ?rl.Color {
    // Algunos tipos tienen una representación especial que no
    // depende de CellStyle.
    return switch (cell.cell_type) {
        .empty => null,

        .player_spawn => Colors.player_spawn_2d,

        else => colorFromAppearance(cell.appearance),
    };
}

/// Color base de una pared golpeada por un rayo, según el tipo
/// de celda. A diferencia de `colorFromAppearance`, esta función solo
/// conoce el `CellType` (que es lo que expone `RayHit`), no el
/// `Appearance` detallado de `renderMap`.
fn baseColorFromCellType(cell_type: CellType) rl.Color {
    return switch (cell_type) {
        .wall => Colors.wall_3d,
        .bridge_wall => Colors.bridge_wall_3d,
        .door => Colors.door_3d,

        // Estas celdas no deberían ser golpeadas por un rayo
        // (no son sólidas), pero se cubre el caso por seguridad.
        .empty, .floor, .bridge_floor, .river, .player_spawn => Colors.fallback_3d,
    };
}

/// Oscurecer un color según `Colors.horizontal_face_shade`.
///
/// Se usa para diferenciar las caras "horizontales" de las
/// "verticales" en la vista 3D, un truco clásico de raycasting
/// para reforzar la sensación de profundidad sin necesitar
/// iluminación real.
fn darken(color: rl.Color) rl.Color {
    const shade = Colors.horizontal_face_shade;

    return .{
        .r = @intFromFloat(@as(f32, @floatFromInt(color.r)) * shade),
        .g = @intFromFloat(@as(f32, @floatFromInt(color.g)) * shade),
        .b = @intFromFloat(@as(f32, @floatFromInt(color.b)) * shade),
        .a = color.a,
    };
}

/// Color final de una columna de pared en la vista 3D, combinando
/// el tipo de celda golpeada con la cara que golpeó el rayo.
fn colorFromHit(cell_type: CellType, side: HitSide) rl.Color {
    const base_color = baseColorFromCellType(cell_type);

    return switch (side) {
        .vertical => base_color,
        .horizontal => darken(base_color),
    };
}

/// Convertir la apariencia lógica de una celda en un color.
///
/// Esta función es temporal. Su propósito es permitirnos
/// comprobar visualmente que el mapa fue leído correctamente.
fn colorFromAppearance(appearance: Appearance) ?rl.Color {
    return switch (appearance) {
        .none => null,

        .wall_primary => Colors.wall_primary_2d,
        .wall_secondary => Colors.wall_secondary_2d,
        .wall_extra_primary => Colors.wall_extra_primary_2d,
        .wall_extra_secondary => Colors.wall_extra_secondary_2d,
        .bridge_wall => Colors.bridge_wall_2d,
        .bridge_floor => Colors.bridge_floor_2d,
        .river => Colors.river_2d,
        .door => Colors.door_2d,
        .floor => Colors.floor_2d,
        .sky => null,
    };
}
