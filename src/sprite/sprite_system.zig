const std = @import("std");
const rl = @import("raylib");
const Player = @import("../core/player/player.zig").Player;
const Framebuffer = @import("../render/framebuffer.zig").Framebuffer;
const ArenaSpriteSources = @import("../resources/arena_sprite_sources.zig").ArenaSpriteSources;
const AnimationSystem = @import("animation_system.zig");
const ImageBounds = @import("image_bounds.zig").ImageBounds;
const LoadedSpriteDefinition = @import("loaded_sprite_definition.zig").LoadedSpriteDefinition;
const OcclusionBuffer = @import("occlusion_buffer.zig").OcclusionBuffer;
const ProjectedSprite = @import("projected_sprite.zig").ProjectedSprite;
const SpriteAssetDefinition = @import("sprite_asset_definition.zig").SpriteAssetDefinition;
const SpriteCatalog = @import("sprite_catalog.zig").SpriteCatalog;
const SpritePlacements = @import("sprite_placements.zig").SpritePlacements;
const SpriteRuntimeInstance = @import("sprite_runtime_instance.zig").SpriteRuntimeInstance;
const ZonLoader = @import("zon_loader.zig");

pub const SpriteSystem = struct {
    allocator: std.mem.Allocator,
    catalogs: []SpriteCatalog,
    placements: ?SpritePlacements,
    definitions: []LoadedSpriteDefinition,
    images: []rl.Image,
    instances: []SpriteRuntimeInstance,
    projected: []ProjectedSprite,
    occlusion: OcclusionBuffer,

    pub fn init(
        io: std.Io,
        allocator: std.mem.Allocator,
        sources: ArenaSpriteSources,
        screen_width: i32,
    ) !SpriteSystem {
        const local_catalog_count: usize = if (sources.arena_catalog == null) 0 else 1;
        const catalog_count = local_catalog_count + sources.shared_catalogs.len;
        if (sources.objects == null and catalog_count == 0) {
            return initEmpty(allocator, screen_width);
        }

        const objects_path = sources.objects orelse return error.MissingSpriteObjectsManifest;
        if (catalog_count == 0) return error.MissingSpriteCatalogManifest;

        const catalogs = try allocator.alloc(SpriteCatalog, catalog_count);
        errdefer allocator.free(catalogs);

        var loaded_catalogs: usize = 0;
        errdefer for (catalogs[0..loaded_catalogs]) |catalog| {
            std.zon.parse.free(allocator, catalog);
        };

        if (sources.arena_catalog) |catalog_path| {
            catalogs[loaded_catalogs] = try ZonLoader.load(SpriteCatalog, io, allocator, catalog_path);
            loaded_catalogs += 1;
        }
        for (sources.shared_catalogs) |catalog_path| {
            catalogs[loaded_catalogs] = try ZonLoader.load(SpriteCatalog, io, allocator, catalog_path);
            loaded_catalogs += 1;
        }

        try validateCatalogs(catalogs);

        const placements = try ZonLoader.load(SpritePlacements, io, allocator, objects_path);
        errdefer std.zon.parse.free(allocator, placements);
        try validatePlacements(placements);

        var definition_count: usize = 0;
        var image_count: usize = 0;
        for (catalogs) |catalog| {
            definition_count += catalog.sprites.len;
            for (catalog.sprites) |definition| image_count += frameCountFor(definition);
        }

        const definitions = try allocator.alloc(LoadedSpriteDefinition, definition_count);
        errdefer allocator.free(definitions);
        const images = try allocator.alloc(rl.Image, image_count);
        errdefer allocator.free(images);

        var loaded_images: usize = 0;
        errdefer for (images[0..loaded_images]) |image| rl.unloadImage(image);

        var loaded_definitions: usize = 0;
        for (catalogs) |catalog| {
            for (catalog.sprites) |definition| {
                const first_frame = loaded_images;
                if (definition.image) |image_path| {
                    images[loaded_images] = try loadImage(allocator, image_path);
                    loaded_images += 1;
                } else {
                    for (definition.frames) |frame_path| {
                        images[loaded_images] = try loadImage(allocator, frame_path);
                        loaded_images += 1;
                    }
                }

                definitions[loaded_definitions] = .{
                    .id = definition.id,
                    .clip = .{
                        .first_frame = first_frame,
                        .frame_count = loaded_images - first_frame,
                        .frames_per_second = definition.frames_per_second,
                    },
                    .world_width = definition.world_width,
                    .world_height = definition.world_height,
                    .image_bounds = try ImageBounds.fromFrames(images[first_frame..loaded_images]),
                };
                loaded_definitions += 1;
            }
        }

        const instances = try allocator.alloc(SpriteRuntimeInstance, placements.objects.len);
        errdefer allocator.free(instances);
        for (placements.objects, 0..) |placement, index| {
            instances[index] = .{
                .kind = placement.kind,
                .position = placement.position,
                .sprite = .{
                    .definition_index = findDefinition(definitions, placement.sprite) orelse
                        return error.UnknownSpriteDefinition,
                },
            };
        }

        const projected = try allocator.alloc(ProjectedSprite, instances.len);
        errdefer allocator.free(projected);
        var occlusion = try OcclusionBuffer.init(allocator, screen_width);
        errdefer occlusion.deinit();

        return .{
            .allocator = allocator,
            .catalogs = catalogs,
            .placements = placements,
            .definitions = definitions,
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
        self.allocator.free(self.definitions);
        if (self.placements) |placements| std.zon.parse.free(self.allocator, placements);
        for (self.catalogs) |catalog| std.zon.parse.free(self.allocator, catalog);
        self.allocator.free(self.catalogs);
        self.* = undefined;
    }

    pub fn update(self: *SpriteSystem, delta_time: f32) void {
        for (self.instances) |*instance| {
            AnimationSystem.update(&instance.sprite.animation, delta_time);
        }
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
        if (self.definitions.len == 0) return;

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
            const definition = self.definitions[instance.sprite.definition_index];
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
                .definition_index = instance.sprite.definition_index,
                .image_index = instance.sprite.animation.currentFrame(definition.clip),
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
        const definition = self.definitions[sprite.definition_index];
        const bounds = definition.image_bounds;
        const image = self.images[sprite.image_index];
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
        const image_width: f32 = @floatFromInt(bounds.width);
        const image_height: f32 = @floatFromInt(bounds.height);

        var screen_x = visible_left;
        while (screen_x < visible_right) : (screen_x += 1) {
            const u = (@as(f32, @floatFromInt(screen_x)) + 0.5 - sprite.left) / projected_width;
            const texture_x = bounds.left + clampInt(
                @intFromFloat(@floor(u * image_width)),
                0,
                bounds.width - 1,
            );

            var screen_y = visible_top;
            while (screen_y < visible_bottom) : (screen_y += 1) {
                if (self.occlusion.isOccluded(screen_x, sprite.depth, screen_y)) continue;

                const v = (@as(f32, @floatFromInt(screen_y)) + 0.5 - sprite.top) / projected_height;
                const texture_y = bounds.top + clampInt(
                    @intFromFloat(@floor(v * image_height)),
                    0,
                    bounds.height - 1,
                );
                framebuffer.drawPixelAlpha(
                    .{ .x = screen_x, .y = screen_y },
                    image.getColor(texture_x, texture_y),
                );
            }
        }
    }
};

fn initEmpty(allocator: std.mem.Allocator, screen_width: i32) !SpriteSystem {
    const catalogs = try allocator.alloc(SpriteCatalog, 0);
    errdefer allocator.free(catalogs);
    const definitions = try allocator.alloc(LoadedSpriteDefinition, 0);
    errdefer allocator.free(definitions);
    const images = try allocator.alloc(rl.Image, 0);
    errdefer allocator.free(images);
    const instances = try allocator.alloc(SpriteRuntimeInstance, 0);
    errdefer allocator.free(instances);
    const projected = try allocator.alloc(ProjectedSprite, 0);
    errdefer allocator.free(projected);
    var occlusion = try OcclusionBuffer.init(allocator, screen_width);
    errdefer occlusion.deinit();

    return .{
        .allocator = allocator,
        .catalogs = catalogs,
        .placements = null,
        .definitions = definitions,
        .images = images,
        .instances = instances,
        .projected = projected,
        .occlusion = occlusion,
    };
}

fn validateCatalogs(catalogs: []const SpriteCatalog) !void {
    for (catalogs, 0..) |catalog, catalog_index| {
        for (catalog.sprites, 0..) |definition, definition_index| {
            try validateDefinition(definition);

            for (catalog.sprites[0..definition_index]) |previous| {
                if (std.mem.eql(u8, previous.id, definition.id)) {
                    return error.DuplicateSpriteDefinitionId;
                }
            }
            for (catalogs[0..catalog_index]) |previous_catalog| {
                for (previous_catalog.sprites) |previous| {
                    if (std.mem.eql(u8, previous.id, definition.id)) {
                        return error.DuplicateSpriteDefinitionId;
                    }
                }
            }
        }
    }
}

fn validateDefinition(definition: SpriteAssetDefinition) !void {
    if (definition.id.len == 0) return error.InvalidSpriteDefinition;
    if (definition.world_width <= 0.0 or definition.world_height <= 0.0) {
        return error.InvalidSpriteWorldSize;
    }

    const has_image = definition.image != null;
    const has_frames = definition.frames.len > 0;
    if (has_image == has_frames) return error.InvalidSpriteFrameSource;

    if (definition.image) |image_path| {
        if (image_path.len == 0) return error.InvalidSpriteImagePath;
    } else {
        if (definition.frames_per_second <= 0.0) return error.InvalidSpriteFrameRate;
        for (definition.frames) |frame_path| {
            if (frame_path.len == 0) return error.InvalidSpriteImagePath;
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

fn frameCountFor(definition: SpriteAssetDefinition) usize {
    return if (definition.image == null) definition.frames.len else 1;
}

fn loadImage(allocator: std.mem.Allocator, path: []const u8) !rl.Image {
    const null_terminated_path = try allocator.dupeZ(u8, path);
    defer allocator.free(null_terminated_path);
    return rl.loadImage(null_terminated_path);
}

fn findDefinition(definitions: []const LoadedSpriteDefinition, id: []const u8) ?usize {
    for (definitions, 0..) |definition, index| {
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
