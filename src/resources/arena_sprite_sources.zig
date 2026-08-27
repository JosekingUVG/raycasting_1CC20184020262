pub const ArenaSpriteSources = struct {
    /// Archivo con las instancias y coordenadas de los objetos del nivel.
    objects: ?[]const u8,

    /// Catálogo de decoraciones exclusivas de la arena.
    arena_catalog: ?[]const u8,

    /// Catálogos reutilizables, por ejemplo enemigos y personajes.
    shared_catalogs: []const []const u8,
};
