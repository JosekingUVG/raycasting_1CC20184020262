const std = @import("std");

const minimapa = @import("minimapa.zig");

pub fn main(init: std.process.Init) !void {
    try minimapa.run(init);
}
