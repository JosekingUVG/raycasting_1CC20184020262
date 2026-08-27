const std = @import("std");
const rl = @import("raylib");
const GameConfig = @import("../config/game_config.zig").GameConfig;
const Player = @import("../core/player/player.zig").Player;
const MovementSystem = @import("../core/player/movement_system.zig");
const Raycaster = @import("../core/raycast/raycaster.zig").Raycaster;
const ArenaLoader = @import("../resources/arena_loader.zig");
const ArenaManifest = @import("../resources/arena_manifest.zig").ArenaManifest;
const FileReader = @import("../resources/file_reader.zig");
const LevelParser = @import("../resources/level_parser.zig");
const Framebuffer = @import("../render/framebuffer.zig").Framebuffer;
const FirstPersonRenderer = @import("../render/first_person_renderer.zig").FirstPersonRenderer;
const MinimapRenderer = @import("../render/minimap_renderer.zig").MinimapRenderer;
const Input = @import("../platform/raylib/input_adapter.zig");
const TextureStore = @import("../platform/raylib/texture_store.zig").TextureStore;
const SpriteSystem = @import("../sprite/sprite_system.zig").SpriteSystem;
const GameState = @import("game_state.zig").GameState;

pub const Game = struct {
    allocator: std.mem.Allocator,
    arena_manifest: ArenaManifest,
    state: GameState,
    raycaster: Raycaster,
    minimap_renderer: MinimapRenderer,
    framebuffer_2d: Framebuffer,
    framebuffer_3d: Framebuffer,
    textures: TextureStore,
    sprites: SpriteSystem,
    minimap_width: i32,
    minimap_height: i32,
    view3d_width: i32,
    view3d_height: i32,

    pub fn init(process_init: std.process.Init) !Game {
        const allocator = process_init.arena.allocator();
        var arena_manifest = try ArenaLoader.loadManifest(
            process_init.io,
            allocator,
            "assets/arenas/frozen/arena.zon",
        );
        errdefer arena_manifest.deinit(allocator);

        const content = try FileReader.readAll(
            process_init.io,
            allocator,
            arena_manifest.level,
        );
        defer allocator.free(content);

        var map = try LevelParser.parse(allocator, content);
        errdefer map.deinit(allocator);

        const minimap_width = @as(i32, @intCast(map.width)) * GameConfig.tile_size;
        const minimap_height = @as(i32, @intCast(map.height)) * GameConfig.tile_size;
        const view3d_width = minimap_width * GameConfig.view3d_scale;
        const view3d_height = minimap_height * GameConfig.view3d_scale;

        rl.initWindow(minimap_width, minimap_height, "Visualizador del mapa L3");
        errdefer rl.closeWindow();
        rl.setTargetFPS(GameConfig.target_fps);

        var textures = try TextureStore.init(
            allocator,
            arena_manifest.textures,
        );
        errdefer textures.deinit();

        var sprites = try SpriteSystem.init(
            process_init.io,
            allocator,
            arena_manifest.sprites,
            view3d_width,
        );
        errdefer sprites.deinit();

        const player = Player.init(
            &map,
            GameConfig.tile_size,
            GameConfig.fovRadians(),
            GameConfig.player_radius_ratio,
            GameConfig.player_move_speed_tiles_per_second,
            GameConfig.rotSpeedRadians(),
        );

        return .{
            .allocator = allocator,
            .arena_manifest = arena_manifest,
            .state = .{ .map = map, .player = player },
            .raycaster = Raycaster.init(GameConfig.tile_size, GameConfig.ray_max_distance_tiles),
            .minimap_renderer = MinimapRenderer.init(GameConfig.tile_size, GameConfig.minimap_ray_count),
            .framebuffer_2d = Framebuffer.init(minimap_width, minimap_height),
            .framebuffer_3d = Framebuffer.init(view3d_width, view3d_height),
            .textures = textures,
            .sprites = sprites,
            .minimap_width = minimap_width,
            .minimap_height = minimap_height,
            .view3d_width = view3d_width,
            .view3d_height = view3d_height,
        };
    }

    pub fn deinit(self: *Game) void {
        self.sprites.deinit();
        self.textures.deinit();
        self.framebuffer_3d.deinit();
        self.framebuffer_2d.deinit();
        self.state.map.deinit(self.allocator);
        self.arena_manifest.deinit(self.allocator);
        rl.closeWindow();
        self.* = undefined;
    }

    pub fn run(self: *Game) void {
        while (!rl.windowShouldClose()) {
            self.update(rl.getFrameTime());
            self.render();
        }
    }

    fn update(self: *Game, delta_time: f32) void {
        if (Input.viewModePressed()) {
            self.state.view_mode = self.state.view_mode.toggle();
            switch (self.state.view_mode) {
                .minimap => rl.setWindowSize(self.minimap_width, self.minimap_height),
                .first_person => rl.setWindowSize(self.view3d_width, self.view3d_height),
            }
        }

        MovementSystem.update(
            &self.state.player,
            &self.state.map,
            Input.readPlayerCommand(),
            delta_time,
        );
        self.sprites.update(delta_time);
    }

    fn render(self: *Game) void {
        switch (self.state.view_mode) {
            .minimap => {
                self.framebuffer_2d.clear(rl.Color.black);
                self.minimap_renderer.render(
                    &self.framebuffer_2d,
                    &self.state.map,
                    &self.state.player,
                    &self.raycaster,
                );
            },
            .first_person => {
                self.framebuffer_3d.clear(rl.Color.black);
                FirstPersonRenderer.render(
                    &self.framebuffer_3d,
                    &self.state.map,
                    &self.state.player,
                    &self.raycaster,
                    &self.textures,
                    &self.sprites,
                );
            },
        }

        rl.beginDrawing();
        rl.clearBackground(rl.Color.black);
        switch (self.state.view_mode) {
            .minimap => self.framebuffer_2d.present(),
            .first_person => self.framebuffer_3d.present(),
        }
        rl.endDrawing();
    }
};
