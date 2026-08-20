const rl = @import("raylib");
const std = @import("std");
const bufferReader = @import("bufferReader.zig").bufferReader;

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const allocator = init.arena.allocator(); // o el allocator que uses

    const content = try bufferReader(io, allocator, "levels/level1.txt");
    defer allocator.free(content);

    // Imprimimos el contenido del archivo en la consola
    std.debug.print("Contenido del archivo:\n{s}\n", .{content});
    // imprimir el contenido del archivo en la consola como string
    // std.debug.print("Contenido del archivo: {s}\n", .{content});
    //std.debug.print("Contenido del archivo:\n{any}\n", .{content});

}
