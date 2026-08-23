const rl = @import("raylib");
const std = @import("std");

const bufferReader = @import("bufferReader.zig").bufferReader;
const Map = @import("map.zig").Map;
const Framebuffer = @import("framebuffer.zig").Framebuffer;
const Renderer = @import("Render.zig").Renderer;

/// Ejecuta el visualizador del minimapa completo:
/// carga el mapa, abre la ventana, y corre el ciclo principal
/// de renderizado hasta que el usuario cierra la ventana.
pub fn run(init: std.process.Init) !void {
    // ---------------------------------------------------------
    // Recursos principales
    // ---------------------------------------------------------

    const io = init.io;
    const allocator = init.arena.allocator();

    // ---------------------------------------------------------
    // 1. Leer el archivo del mapa
    // ---------------------------------------------------------

    const content = try bufferReader(
        io,
        allocator,
        "assets/levelstxt/L3_map.txt",
    );
    defer allocator.free(content);

    // ---------------------------------------------------------
    // 2. Convertir los caracteres en un Map
    // ---------------------------------------------------------

    var map = try Map.init(
        allocator,
        content,
    );
    defer map.deinit(allocator);

    std.debug.print(
        "Mapa cargado: {d} x {d}\n",
        .{ map.width, map.height },
    );

    // ---------------------------------------------------------
    // 3. Configurar tamaño del mapa en pantalla
    // ---------------------------------------------------------

    const tile_size: i32 = 8;

    const screen_width: i32 =
        @as(i32, @intCast(map.width)) * tile_size;

    const screen_height: i32 =
        @as(i32, @intCast(map.height)) * tile_size;

    // ---------------------------------------------------------
    // 4. Abrir la ventana
    // ---------------------------------------------------------

    rl.initWindow(
        screen_width,
        screen_height,
        "Visualizador del mapa L3",
    );
    defer rl.closeWindow();

    rl.setTargetFPS(60);

    // ---------------------------------------------------------
    // 5. Crear framebuffer y renderer
    // ---------------------------------------------------------

    var framebuffer = try Framebuffer.init(
        allocator,
        screen_width,
        screen_height,
    );
    defer framebuffer.deinit(allocator);

    var renderer = Renderer.init(tile_size);
    renderer.setOffset(0, 0);

    // ---------------------------------------------------------
    // 6. Ciclo principal
    // ---------------------------------------------------------

    while (!rl.windowShouldClose()) {
        // Limpiamos el framebuffer antes de volver a dibujar.
        framebuffer.clear(rl.Color.black);

        // El Renderer convierte cada celda en un rectángulo.
        renderer.renderMap(
            &framebuffer,
            &map,
        );

        // Mostrar el framebuffer dentro de la ventana.
        rl.beginDrawing();
        defer rl.endDrawing();

        rl.clearBackground(rl.Color.black);

        framebuffer.render();
    }
}
