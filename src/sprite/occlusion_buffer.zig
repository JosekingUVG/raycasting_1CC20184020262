const std = @import("std");
const ColumnOccluder = @import("column_occluder.zig").ColumnOccluder;

pub const OcclusionBuffer = struct {
    allocator: std.mem.Allocator,
    columns: []ColumnOccluder,

    pub fn init(allocator: std.mem.Allocator, width: i32) !OcclusionBuffer {
        if (width < 0) return error.InvalidOcclusionBufferWidth;
        return .{
            .allocator = allocator,
            .columns = try allocator.alloc(ColumnOccluder, @intCast(width)),
        };
    }

    pub fn deinit(self: *OcclusionBuffer) void {
        self.allocator.free(self.columns);
        self.* = undefined;
    }

    pub fn clear(self: *OcclusionBuffer) void {
        for (self.columns) |*column| column.* = .{};
    }

    pub fn record(self: *OcclusionBuffer, screen_x: i32, depth: f32, top: i32, bottom: i32) void {
        if (screen_x < 0) return;
        const column_index: usize = @intCast(screen_x);
        if (column_index >= self.columns.len) return;
        self.columns[column_index] = .{
            .depth = depth,
            .top = top,
            .bottom = bottom,
        };
    }

    pub fn isOccluded(self: *const OcclusionBuffer, screen_x: i32, depth: f32, screen_y: i32) bool {
        if (screen_x < 0) return false;
        const column_index: usize = @intCast(screen_x);
        if (column_index >= self.columns.len) return false;
        const wall = self.columns[column_index];
        return depth >= wall.depth and screen_y >= wall.top and screen_y < wall.bottom;
    }
};
