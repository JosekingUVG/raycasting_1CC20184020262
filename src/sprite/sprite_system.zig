const std = @import("std");
const rl = @import("raylib");
const Player = @import("../core/player/player.zig").Player;
const Framebuffer = @import("../render/framebuffer.zig").Framebuffer;
const ArenaSpriteSources = @import("../resources/arena_sprite_sources.zig").ArenaSpriteSources;
const OcclusionBuffer = @import("occlusion_buffer.zig").OcclusionBuffer;
const ProjectedSprite = @import("projected_sprite.zig").ProjectedSprite;
const SpriteCatalog = @import("sprite_catalog.zig").SpriteCatalog;
const SpritePlacements = @import("sprite_placements.zig").SpritePlacements;
const StaticSpriteInstance = @import("static_sprite_instance.zig").StaticSpriteInstance;
const ZonLoader = @import("zon_loader.zig");

pub const SpriteSystem = struct {
    allocator: std.mem.Allocator,
    catalog: ?SpriteCatalog,
    placements: ?SpritePlacements,
    images: []rl.Image,
    instances: []StaticSpriteInstance,
    projected: []ProjectedSprite,
    occlusion: OcclusionBuffer,

    pub fn init(
        io: std.Io,
        allocator: std.mem.Allocator,
        sources: ArenaSpriteSources,
        screen_width: i32,
    ) !SpriteSystem {
        if (sources.objects == null and sources.arena_catalog == null) {
            return initEmpty(allocator, screen_width);
        }

        const objects_path = sources.objects orelse return error.MissingSpriteObjectsManifest;
        const catalog_path = sources.arena_catalog orelse return error.MissingSpriteCatalogManifest;

        const catalog = try ZonLoader.load(SpriteCatalog, io, allocator, catalog_path);
        errdefer std.zon.parse.free(allocator, catalog);

        const placements = try ZonLoader.load(SpritePlacements, io, allocator, objects_path);
        errdefer std.zon.parse.free(allocator, placements);

        try validateCatalog(catalog);
        try validatePlacements(placements);

        const images = try allocator.alloc(rl.Image, catalog.sprites.len);
        errdefer allocator.free(images);

        var loaded_images: usize = 0;
        errdefer for (images[0..loaded_images]) |image| rl.unloadImage(image);

        for (catalog.sprites, 0..) |definition, index| {
            const image_path = try allocator.dupeZ(u8, definition.image);
            defer allocator.free(image_path);
            images[index] = try rl.loadImage(image_path);
            loaded_images += 1;
        }

        const instances = try allocator.alloc(StaticSpriteInstance, placements.objects.len);
        errdefer allocator.free(instances);

        for (placements.objects, 0..) |placement, index| {
            instances[index] = .{
                .definition_index = findDefinition(catalog, placement.sprite) orelse
                    return error.UnknownSpriteDefinition,
                .position = placement.position,
            };
        }

        const projected = try allocator.alloc(ProjectedSprite, instances.len);
        errdefer allocator.free(projected);

        var occlusion = try OcclusionBuffer.init(allocator, screen_width);
        errdefer occlusion.deinit();

        return .{
            .allocator = allocator,
            .catalog = catalog,
            .placements = placements,
            .images = images,
            .instances = instances,
            .projected = projected,
            .occlusion = occlusion,
        };
    }

    pub fn deinit(self: *SpriteSystem) void {
        self.occlusion.deinit();
        self.allocator.free(self.projected);
        self.allocator.free(self.instances);
        for (self.images) |image| rl.unloadImage(image);
        self.allocator.free(self.images);
        if (self.placements) |placements| std.zon.parse.free(self.allocator, placements);
        if (self.catalog) |catalog| std.zon.parse.free(self.allocator, catalog);
        self.* = undefined;
    }

    pub fn beginFrame(self: *SpriteSystem) void {
        self.occlusion.clear();
    }

    pub fn recordWallColumn(
        self: *SpriteSystem,
        screen_x: i32,
        depth: f32,
        top: i32,
        bottom: i32,
    ) void {
        self.occlusion.record(screen_x, depth, top, bottom);
    }

    pub fn render(
        self: *SpriteSystem,
        framebuffer: *Framebuffer,
        player: *const Player,
        projection: f32,
        horizon: i32,
        tile_size: i32,
    ) void {
        const catalog = self.catalog orelse return;
        const tile: f32 = @floatFromInt(tile_size);
        const near_plane = tile * 0.05;
        const forward_x = @cos(player.angle);
        const forward_y = @sin(player.angle);
        const right_x = -forward_y;
        const right_y = forward_x;
        const half_width = @as(f32, @floatFromInt(framebuffer.width)) / 2.0;
        const horizon_f: f32 = @floatFromInt(horizon);
        const camera_z = tile / 2.0;

        var visible_count: usize = 0;
        for (self.instances) |instance| {
            const definition = catalog.sprites[instance.definition_index];
            const world_x = instance.position.x * tile;
            const world_y = instance.position.y * tile;
            const delta_x = world_x - player.x;
            const delta_y = world_y - player.y;
            const depth = delta_x * forward_x + delta_y * forward_y;
            if (depth <= near_plane) continue;

            const lateral = delta_x * right_x + delta_y * right_y;
            const center_x = half_width + lateral * projection / depth;
            const projected_width = definition.world_width * tile * projection / depth;
            const base_z = instance.position.z * tile;
            const top_z = base_z + definition.world_height * tile;
            const top = horizon_f - (top_z - camera_z) * projection / depth;
            const bottom = horizon_f - (base_z - camera_z) * projection / depth;
            const left = center_x - projected_width / 2.0;
            const right = center_x + projected_width / 2.0;

            if (right <= 0.0 or left >= @as(f32, @floatFromInt(framebuffer.width))) continue;
            if (bottom <= 0.0 or top >= @as(f32, @floatFromInt(framebuffer.height))) continue;
            if (right <= left or bottom <= top) continue;

            self.projected[visible_count] = .{
                .definition_index = instance.definition_index,
                .depth = depth,
                .left = left,
                .right = right,
                .top = top,
                .bottom = bottom,
            };
            visible_count += 1;
        }

        sortBackToFront(self.projected[0..visible_count]);
        for (self.projected[0..visible_count]) |sprite| {
            self.drawProjected(framebuffer, sprite);
        }
    }

    fn drawProjected(self: *const SpriteSystem, framebuffer: *Framebuffer, sprite: ProjectedSprite) void {
        const image = self.images[sprite.definition_index];
        const visible_left: i32 = @intFromFloat(@floor(@max(sprite.left, 0.0)));
        const visible_right: i32 = @intFromFloat(@ceil(@min(
            sprite.right,
            @as(f32, @floatFromInt(framebuffer.width)),
        )));
        const visible_top: i32 = @intFromFloat(@floor(@max(sprite.top, 0.0)));
        const visible_bottom: i32 = @intFromFloat(@ceil(@min(
            sprite.bottom,
            @as(f32, @floatFromInt(framebuffer.height)),
        )));
        const projected_width = sprite.right - sprite.left;
        const projected_height = sprite.bottom - sprite.top;
        const image_width: f32 = @floatFromInt(image.width);
        const image_height: f32 = @floatFromInt(image.height);

        var screen_x = visible_left;
        while (screen_x < visible_right) : (screen_x += 1) {
            const u = (@as(f32, @floatFromInt(screen_x)) + 0.5 - sprite.left) / projected_width;
            const texture_x = clampInt(@intFromFloat(@floor(u * image_width)), 0, image.width - 1);

            var screen_y = visible_top;
            while (screen_y < visible_bottom) : (screen_y += 1) {
                if (self.occlusion.isOccluded(screen_x, sprite.depth, screen_y)) continue;

                const v = (@as(f32, @floatFromInt(screen_y)) + 0.5 - sprite.top) / projected_height;
                const texture_y = clampInt(@intFromFloat(@floor(v * image_height)), 0, image.height - 1);
                framebuffer.drawPixelAlpha(
                    .{ .x = screen_x, .y = screen_y },
                    image.getColor(texture_x, texture_y),
                );
            }
        }
    }
};

fn initEmpty(allocator: std.mem.Allocator, screen_width: i32) !SpriteSystem {
    const images = try allocator.alloc(rl.Image, 0);
    errdefer allocator.free(images);
    const instances = try allocator.alloc(StaticSpriteInstance, 0);
    errdefer allocator.free(instances);
    const projected = try allocator.alloc(ProjectedSprite, 0);
    errdefer allocator.free(projected);
    var occlusion = try OcclusionBuffer.init(allocator, screen_width);
    errdefer occlusion.deinit();

    return .{
        .allocator = allocator,
        .catalog = null,
        .placements = null,
        .images = images,
        .instances = instances,
        .projected = projected,
        .occlusion = occlusion,
    };
}

fn validateCatalog(catalog: SpriteCatalog) !void {
    for (catalog.sprites, 0..) |definition, index| {
        if (definition.id.len == 0 or definition.image.len == 0) return error.InvalidSpriteDefinition;
        if (definition.world_width <= 0.0 or definition.world_height <= 0.0) {
            return error.InvalidSpriteWorldSize;
        }
        for (catalog.sprites[0..index]) |previous| {
            if (std.mem.eql(u8, previous.id, definition.id)) return error.DuplicateSpriteDefinitionId;
        }
    }
}

fn validatePlacements(placements: SpritePlacements) !void {
    for (placements.objects, 0..) |placement, index| {
        if (placement.id.len == 0 or placement.sprite.len == 0) return error.InvalidSpritePlacement;
        for (placements.objects[0..index]) |previous| {
            if (std.mem.eql(u8, previous.id, placement.id)) return error.DuplicateSpritePlacementId;
        }
    }
}

fn findDefinition(catalog: SpriteCatalog, id: []const u8) ?usize {
    for (catalog.sprites, 0..) |definition, index| {
        if (std.mem.eql(u8, definition.id, id)) return index;
    }
    return null;
}

fn sortBackToFront(sprites: []ProjectedSprite) void {
    var index: usize = 1;
    while (index < sprites.len) : (index += 1) {
        const current = sprites[index];
        var position = index;
        while (position > 0 and sprites[position - 1].depth < current.depth) : (position -= 1) {
            sprites[position] = sprites[position - 1];
        }
        sprites[position] = current;
    }
}

fn clampInt(value: i32, min: i32, max: i32) i32 {
    return std.math.clamp(value, min, max);
}
