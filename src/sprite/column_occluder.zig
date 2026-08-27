const std = @import("std");

pub const ColumnOccluder = struct {
    depth: f32 = std.math.inf(f32),
    top: i32 = 0,
    bottom: i32 = 0,
};
