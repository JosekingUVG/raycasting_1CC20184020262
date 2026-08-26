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
        // 1. Distancia al plano de proyección
        // -----------------------------------------------------

        const projection_plane_distance =
            (@as(f32, @floatFromInt(screen_width)) / 2.0) /
            @tan(player.fov / 2.0);

        const half_fov = player.fov / 2.0;

        const tile_f: f32 = @floatFromInt(raycaster.tile_size);

        // -----------------------------------------------------
        // 2. Techo y suelo, texturizados (sky.png / river.png)
        // -----------------------------------------------------
        //
        // A diferencia del rectángulo plano de antes, acá se hace
        // "floor casting": por cada píxel de techo/suelo se
        // calcula qué punto exacto del mundo le corresponde, y se
        // muestrea la textura en ese punto. Así el techo (cielo)
        // y el suelo (río) se ven en perspectiva y se mueven
        // correctamente cuando el jugador camina o gira.

        renderFloorAndCeiling(
            framebuffer,
            map,
            player,
            textures,
            raycaster.tile_size,
            horizon,
            projection_plane_distance,
        );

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

            var wall_height =
                (projection_plane_distance * tile_f) / safe_distance;

            // Antes esto se recortaba a `Config.max_wall_height_ratio`
            // del alto de pantalla, lo que impedía que una pared
            // llegara a cubrir el 100% aunque el jugador estuviera
            // pegado a ella (justo lo que reportaste). El cálculo de
            // arriba ya tenía además un bug: le faltaba multiplicar
            // por `tile_size`, así que ninguna pared se acercaba
            // siquiera al alto de pantalla.
            //
            // Ahora el único límite que queda es de seguridad, para
            // no calcular alturas absurdamente grandes cuando la
            // distancia es casi cero; el recorte visual real a la
            // pantalla lo hace el propio dibujado más abajo.
            const max_height: f32 =
                @as(f32, @floatFromInt(screen_height)) * 20.0;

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

                // La pared puede "medir" más que la pantalla cuando
                // el jugador está muy cerca; acá solo dibujamos la
                // porción visible, sin que eso afecte el tamaño real
                // calculado arriba.
                const visible_top = @max(wall_top, 0);
                const visible_bottom = @min(wall_bottom, screen_height);

                if (visible_bottom > visible_top) {
                    framebuffer.drawRectangle(
                        .{ .x = screen_x, .y = visible_top },
                        1,
                        visible_bottom - visible_top,
                        wall_color,
                    );
                }
            }
        }
    }
};

/// Dibujar el techo (cielo) y el suelo (río) de la vista 3D
/// haciendo "floor casting": el equivalente, para suelo/techo, de
/// lo que `castRay` + `drawTexturedWallColumn` hacen para las
/// paredes.
///
/// La diferencia clave es que para las paredes alcanza con **un
/// rayo por columna** (la distancia es la misma en toda la
/// columna), mientras que para el suelo y el techo la distancia
/// cambia **en cada fila** de cada columna, así que hace falta
/// calcular un punto del mundo distinto por cada píxel.
///
/// Para cada píxel (screen_x, screen_y) por debajo o por encima
/// del horizonte:
///
/// 1. Se calcula `p`, la distancia en píxeles de pantalla entre
///    esa fila y el horizonte.
/// 2. Con `p` se obtiene la distancia (perpendicular, "corregida")
///    hasta el punto del mundo que cae en esa fila, usando el
///    mismo tipo de relación de triángulos semejantes que
///    `wall_height = projection_plane_distance * tile_size /
///    distance` usa para las paredes.
/// 3. Esa distancia corregida se vuelve a convertir en distancia
///    real a lo largo del rayo (el paso inverso de la corrección
///    de ojo de pez que ya se aplica a las paredes).
/// 4. Con la distancia real y el ángulo del rayo se obtiene el
///    punto (world_x, world_y) exacto del mundo.
///
/// El techo siempre usa `sky.png` (es un fondo, no depende de
/// ninguna celda del mapa). El suelo, en cambio, sí depende de la
/// celda: si el punto calculado cae sobre una celda `river`, se
/// muestrea `river.png`; para cualquier otra celda (piso normal,
/// puente, etc.) se pinta el color sólido de siempre.
fn renderFloorAndCeiling(
    framebuffer: *Framebuffer,
    map: *const Map,
    player: *const Player,
    textures: *const Textures,
    tile_size: i32,
    horizon: i32,
    projection_plane_distance: f32,
) void {
    const screen_width = framebuffer.width;
    const screen_height = framebuffer.height;

    const half_fov = player.fov / 2.0;
    const tile: f32 = @floatFromInt(tile_size);

    // Altura de la cámara sobre el suelo, en las mismas unidades
    // que usa `wall_height = projection_plane_distance * tile_size
    // / distance` para las paredes: como ahí una pared "completa"
    // mide `tile_size`, la cámara queda a la mitad de esa altura.
    // Este es el valor que hace que el suelo/techo calcen
    // exactamente con la base/tope de cada pared en el horizonte;
    // si algo se ve "despegado" del piso de las paredes, este es
    // el número a ajustar.
    const camera_height: f32 = tile / 2.0;

    const sky_image = textures.sky;
    const river_image = textures.river;

    const sky_width_f: f32 = @floatFromInt(sky_image.width);
    const sky_height_f: f32 = @floatFromInt(sky_image.height);
    const river_width_f: f32 = @floatFromInt(river_image.width);
    const river_height_f: f32 = @floatFromInt(river_image.height);

    var screen_x: i32 = 0;

    while (screen_x < screen_width) : (screen_x += 1) {
        const camera_x =
            @as(f32, @floatFromInt(screen_x)) /
            @as(f32, @floatFromInt(screen_width));

        const ray_angle =
            player.angle - half_fov + camera_x * player.fov;

        const cos_ray = @cos(ray_angle);
        const sin_ray = @sin(ray_angle);

        // Mismo factor que corrige el ojo de pez en las paredes,
        // pero usado al revés: partimos de la distancia
        // "corregida" (perpendicular) y recuperamos la distancia
        // real a lo largo del rayo.
        const fisheye = @cos(ray_angle - player.angle);
        const safe_fisheye = if (@abs(fisheye) < 0.0001) 0.0001 else fisheye;

        // ---------------------------------------------------
        // Suelo: color sólido de siempre, salvo sobre celdas
        // `river`, donde se muestrea river.png
        // ---------------------------------------------------

        var floor_y: i32 = horizon;

        while (floor_y < screen_height) : (floor_y += 1) {
            const p: f32 = @floatFromInt(@max(floor_y - horizon, 1));

            const corrected_distance =
                (camera_height * projection_plane_distance) / p;

            const distance = corrected_distance / safe_fisheye;

            const world_x = player.x + cos_ray * distance;
            const world_y = player.y + sin_ray * distance;

            const cell_x: i32 = @intFromFloat(@floor(world_x / tile));
            const cell_y: i32 = @intFromFloat(@floor(world_y / tile));

            const is_river = if (map.getCell(cell_x, cell_y)) |cell|
                cell.cell_type == .river
            else
                false;

            const color = if (is_river) blk: {
                const tex_x = wrapTexCoord(world_x, tile, river_width_f);
                const tex_y = wrapTexCoord(world_y, tile, river_height_f);

                break :blk river_image.getColor(tex_x, tex_y);
            } else Colors.floor_3d;

            framebuffer.drawPixel(
                .{ .x = screen_x, .y = floor_y },
                color,
            );
        }

        // ---------------------------------------------------
        // Techo (cielo): de justo arriba del horizonte hacia arriba
        // ---------------------------------------------------

        var ceiling_y: i32 = horizon - 1;

        while (ceiling_y >= 0) : (ceiling_y -= 1) {
            const p: f32 = @floatFromInt(@max(horizon - ceiling_y, 1));

            const corrected_distance =
                (camera_height * projection_plane_distance) / p;

            const distance = corrected_distance / safe_fisheye;

            const world_x = player.x + cos_ray * distance;
            const world_y = player.y + sin_ray * distance;

            const tex_x = wrapTexCoord(world_x, tile, sky_width_f);
            const tex_y = wrapTexCoord(world_y, tile, sky_height_f);

            const color = sky_image.getColor(tex_x, tex_y);

            framebuffer.drawPixel(
                .{ .x = screen_x, .y = ceiling_y },
                color,
            );
        }
    }
}

/// Convertir una coordenada del mundo (en píxeles) en una
/// coordenada de textura (en píxeles de la imagen), repitiendo
/// ("wrapping") la textura cada `tile` unidades.
///
/// Usa `coord - floor(coord)` en vez de `@mod` para obtener la
/// parte fraccionaria, porque eso sigue dando un resultado en
/// [0, 1) incluso con coordenadas negativas (cuando el rayo cae
/// del lado negativo del mapa).
fn wrapTexCoord(world_coord: f32, tile: f32, image_size_f: f32) i32 {
    const tiles = world_coord / tile;
    const fraction = tiles - @floor(tiles);

    const raw: i32 = @intFromFloat(fraction * image_size_f);
    const max_index: i32 = @intFromFloat(image_size_f - 1.0);

    return clampInt(raw, 0, max_index);
}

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

    // La pared puede "medir" más que la pantalla cuando el jugador
    // está muy cerca. Solo recorremos la porción realmente visible
    // (para no perder tiempo dibujando fuera de pantalla), pero el
    // `progress` de la textura más abajo sigue usando el alto
    // completo (`column_height`) sin recortar, para que la textura
    // no se distorsione ni salte al llegar al borde.
    const visible_top = @max(wall_top, 0);
    const visible_bottom = @min(wall_bottom, framebuffer.height);

    if (visible_top >= visible_bottom) {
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

    var y: i32 = visible_top;

    while (y < visible_bottom) : (y += 1) {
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
