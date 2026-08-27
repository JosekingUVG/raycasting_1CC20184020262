pub const SpriteAssetDefinition = struct {
    id: []const u8,
    image: ?[]const u8,
    frames: []const []const u8,
    frames_per_second: f32,
    world_width: f32,
    world_height: f32,
};
