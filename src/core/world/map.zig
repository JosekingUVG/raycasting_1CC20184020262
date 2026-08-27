const std = @import("std");
const Cell = @import("cell.zig").Cell;

pub const Map = struct {
    width: usize,
    height: usize,
    cells: []Cell,
    spawn_x: usize,
    spawn_y: usize,

    pub fn init(
        width: usize,
        height: usize,
        cells: []Cell,
        spawn_x: usize,
        spawn_y: usize,
    ) Map {
        return .{
            .width = width,
            .height = height,
            .cells = cells,
            .spawn_x = spawn_x,
            .spawn_y = spawn_y,
        };
    }

    pub fn deinit(self: *Map, allocator: std.mem.Allocator) void {
        allocator.free(self.cells);
        self.* = undefined;
    }

    pub fn getCell(self: *const Map, x: i32, y: i32) ?Cell {
        if (x < 0 or y < 0) return null;

        const ux: usize = @intCast(x);
        const uy: usize = @intCast(y);
        if (ux >= self.width or uy >= self.height) return null;

        return self.cells[uy * self.width + ux];
    }

    pub fn isSolid(self: *const Map, x: i32, y: i32) bool {
        const cell = self.getCell(x, y) orelse return true;
        return cell.kind.isSolid();
    }

    pub fn blocksRay(self: *const Map, x: i32, y: i32) bool {
        const cell = self.getCell(x, y) orelse return true;
        return cell.kind.blocksRay();
    }

    pub fn isWalkable(self: *const Map, x: i32, y: i32) bool {
        return !self.isSolid(x, y);
    }
};
