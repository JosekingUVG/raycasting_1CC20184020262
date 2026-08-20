const std = @import("std");

pub fn bufferReader(
    io: std.Io,
    allocator: std.mem.Allocator,
    path: []const u8,
) ![]u8 {

    // ---------------------------------------------------------
    // 1. Abrimos el archivo
    // ---------------------------------------------------------
    const file = try std.Io.Dir.cwd().openFile(io, path, .{});

    // Cuando termine la función, cerramos el archivo.
    defer file.close(io);

    // ---------------------------------------------------------
    // 2. Obtenemos el tamaño del archivo
    // ---------------------------------------------------------
    const file_size = try file.length(io);

    // ---------------------------------------------------------
    // 3. Reservamos memoria exacta para el contenido
    // ---------------------------------------------------------
    const buffer = try allocator.alloc(u8, file_size);
    errdefer allocator.free(buffer);

    // ---------------------------------------------------------
    // 4. Leemos el archivo directamente sobre 'buffer'
    // ---------------------------------------------------------
    // 'buffer' se usa como el buffer interno del reader,
    // así que fill() lo llena directamente, sin copias extra.
    var file_reader = file.reader(io, buffer);
    try file_reader.interface.fill(file_size);

    // ---------------------------------------------------------
    // 5. Devolvemos el contenido leído
    // ---------------------------------------------------------
    return buffer;
}
