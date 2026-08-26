const rl = @import("raylib");
const std = @import("std");

const bufferReader = @import("bufferReader.zig").bufferReader;
const Map = @import("map.zig").Map;
const Framebuffer = @import("framebuffer.zig").Framebuffer;
const Renderer = @import("Render.zig").Renderer;
const Player = @import("player.zig").Player;
const Raycaster = @import("raycaster.zig").Raycaster;
const Config = @import("config.zig").Config;
const Textures = @import("textures.zig").Textures;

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
        "assets/arenas/frozen/level/level.txt",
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

    const tile_size: i32 = Config.tile_size;

    // Tamaño de la ventana en modo minimapa (2D).
    const screen_width: i32 =
        @as(i32, @intCast(map.width)) * tile_size;

    const screen_height: i32 =
        @as(i32, @intCast(map.height)) * tile_size;

    // Tamaño de la ventana en modo 3D: Config.view3d_scale veces
    // más grande que el minimapa.
    const view3d_width: i32 = screen_width * Config.view3d_scale;
    const view3d_height: i32 = screen_height * Config.view3d_scale;

    // ---------------------------------------------------------
    // 4. Abrir la ventana
    // ---------------------------------------------------------

    // Arranca en modo minimapa, así que la ventana arranca con
    // el tamaño "normal".
    rl.initWindow(
        screen_width,
        screen_height,
        "Visualizador del mapa L3",
    );
    defer rl.closeWindow();

    rl.setTargetFPS(Config.target_fps);

    // ---------------------------------------------------------
    // 5. Crear framebuffers y renderer
    // ---------------------------------------------------------

    // Un framebuffer por modo, cada uno con el tamaño que le
    // corresponde a su ventana. Cambiar de modo solo implica
    // dibujar en el framebuffer correspondiente y redimensionar
    // la ventana con rl.setWindowSize().
    var framebuffer_2d = try Framebuffer.init(
        allocator,
        screen_width,
        screen_height,
    );
    defer framebuffer_2d.deinit(allocator);

    var framebuffer_3d = try Framebuffer.init(
        allocator,
        view3d_width,
        view3d_height,
    );
    defer framebuffer_3d.deinit(allocator);

    var renderer = Renderer.init(tile_size);
    renderer.setOffset(0, 0);

    // ---------------------------------------------------------
    // 6. Crear jugador y raycaster
    // ---------------------------------------------------------

    var player = Player.init(&map, tile_size);
    const raycaster = Raycaster.init(tile_size);

    // Texturas de pared de la arena actual, cargadas una sola vez
    // al iniciar. `renderView3D` las usa para dibujar cada
    // columna de pared; si una apariencia todavía no tiene arte
    // propio, cae de vuelta a un color plano (ver textures.zig).
    var textures = try Textures.init();
    defer textures.deinit();

    // ---------------------------------------------------------
    // 7. Ciclo principal
    // ---------------------------------------------------------

    // Controla qué vista se dibuja: minimapa 2D (con el jugador y
    // sus rayos) o la proyección 3D en primera persona. Se
    // alterna con la tecla M.
    var show_minimap = true;

    while (!rl.windowShouldClose()) {
        const delta_time = rl.getFrameTime();

        // Alternar entre minimapa 2D y vista 3D. Además de
        // cambiar qué se dibuja, redimensionamos la ventana real
        // al tamaño que le corresponde a cada modo.
        if (rl.isKeyPressed(.m)) {
            show_minimap = !show_minimap;

            if (show_minimap) {
                rl.setWindowSize(screen_width, screen_height);
            } else {
                rl.setWindowSize(view3d_width, view3d_height);
            }
        }

        // Procesar entrada del jugador y resolver colisiones.
        // Esto es independiente de qué vista esté activa: el
        // jugador siempre se mueve sobre el mapa 2D. Como el
        // desplazamiento se multiplica por delta_time, la
        // velocidad real (celdas por segundo) no cambia aunque
        // se baje Config.target_fps.
        player.update(
            &map,
            delta_time,
        );

        if (show_minimap) {
            framebuffer_2d.clear(rl.Color.black);

            // El Renderer convierte cada celda en un rectángulo.
            renderer.renderMap(
                &framebuffer_2d,
                &map,
            );

            // El Raycaster dibuja los rayos del campo de visión.
            raycaster.castAndRender(
                &framebuffer_2d,
                &map,
                &player,
            );

            // Dibujar al jugador encima del mapa y los rayos.
            renderer.renderPlayer(
                &framebuffer_2d,
                &player,
            );
        } else {
            framebuffer_3d.clear(rl.Color.black);

            // Proyección 3D en primera persona.
            renderer.renderView3D(
                &framebuffer_3d,
                &map,
                &player,
                &raycaster,
                &textures,
            );
        }

        // Mostrar el framebuffer del modo activo dentro de la
        // ventana.
        rl.beginDrawing();
        defer rl.endDrawing();

        rl.clearBackground(rl.Color.black);

        if (show_minimap) {
            framebuffer_2d.render();
        } else {
            framebuffer_3d.render();
        }
    }
}
