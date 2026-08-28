const std = @import("std");
const GameConfig = @import("../config/game_config.zig").GameConfig;
const Player = @import("../core/player/player.zig").Player;
const Raycaster = @import("../core/raycast/raycaster.zig").Raycaster;
const TextureStore = @import("../platform/raylib/texture_store.zig").TextureStore;
const Framebuffer = @import("../render/framebuffer.zig").Framebuffer;
const MinimapRenderer = @import("../render/minimap_renderer.zig").MinimapRenderer;
const ArenaLoader = @import("../resources/arena_loader.zig");
const ArenaManifest = @import("../resources/arena_manifest.zig").ArenaManifest;
const FileReader = @import("../resources/file_reader.zig");
const LevelParser = @import("../resources/level_parser.zig");
const SpriteSystem = @import("../sprite/sprite_system.zig").SpriteSystem;
const GameState = @import("game_state.zig").GameState;

pub const ArenaSession = struct {
    allocator: std.mem.Allocator,
    manifest: ArenaManifest,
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

    pub fn load(
        io: std.Io,
        allocator: std.mem.Allocator,
        manifest_path: []const u8,
    ) !ArenaSession {
        var manifest = try ArenaLoader.loadManifest(io, allocator, manifest_path);
        errdefer manifest.deinit(allocator);

        const content = try FileReader.readAll(io, allocator, manifest.level);
        defer allocator.free(content);

        var map = try LevelParser.parse(allocator, content);
        errdefer map.deinit(allocator);

        const minimap_width = @as(i32, @intCast(map.width)) * GameConfig.tile_size;
        const minimap_height = @as(i32, @intCast(map.height)) * GameConfig.tile_size;
        const view3d_width = minimap_width * GameConfig.view3d_scale;
        const view3d_height = minimap_height * GameConfig.view3d_scale;

        var textures = try TextureStore.init(allocator, manifest.textures);
        errdefer textures.deinit();

        var sprites = try SpriteSystem.init(io, allocator, manifest.sprites, view3d_width);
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
            .manifest = manifest,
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

    pub fn deinit(self: *ArenaSession) void {
        self.sprites.deinit();
        self.textures.deinit();
        self.framebuffer_3d.deinit();
        self.framebuffer_2d.deinit();
        self.state.map.deinit(self.allocator);
        self.manifest.deinit(self.allocator);
        self.* = undefined;
    }
};
