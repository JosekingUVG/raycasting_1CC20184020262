const std = @import("std");
const Map = @import("map.zig").Map;
const WorldObject = @import("world_object.zig").WorldObject;

pub const Level = struct {
    map: Map,
    objects: []WorldObject,

    pub fn deinit(self: *Level, allocator: std.mem.Allocator) void {
        self.map.deinit(allocator);
        allocator.free(self.objects);
        self.* = undefined;
    }
};
