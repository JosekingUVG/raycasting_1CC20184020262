const std = @import("std");

// ArenaMenu es un struct que representa el estado de la arena seleccionable
// en el menú de selección de arenas. Contiene información sobre si el menú está abierto,
//qué arena está actualmente seleccionada y cualquier error de carga que pueda haber ocurrido al intentar cargar
// la arena seleccionada.
pub const ArenaMenu = struct {
    is_open: bool = false,
    selected_index: usize = 0,
    load_error: ?anyerror = null,

    pub fn open(self: *ArenaMenu, active_index: usize) void {
        self.is_open = true;
        self.selected_index = active_index;
        self.load_error = null;
    }

    pub fn close(self: *ArenaMenu) void {
        self.is_open = false;
        self.load_error = null;
    }

    pub fn selectPrevious(self: *ArenaMenu, arena_count: usize) void {
        if (arena_count == 0) return;
        self.selected_index = if (self.selected_index == 0)
            arena_count - 1
        else
            self.selected_index - 1;
        self.load_error = null;
    }

    pub fn selectNext(self: *ArenaMenu, arena_count: usize) void {
        if (arena_count == 0) return;
        self.selected_index = (self.selected_index + 1) % arena_count;
        self.load_error = null;
    }

    pub fn reportLoadError(self: *ArenaMenu, load_error: anyerror) void {
        self.load_error = load_error;
    }
};

test "arena menu wraps selection and returns to active arena" {
    var menu: ArenaMenu = .{};
    menu.open(1);
    try std.testing.expect(menu.is_open);
    try std.testing.expectEqual(@as(usize, 1), menu.selected_index);

    menu.selectNext(3);
    menu.selectNext(3);
    try std.testing.expectEqual(@as(usize, 0), menu.selected_index);

    menu.selectPrevious(3);
    try std.testing.expectEqual(@as(usize, 2), menu.selected_index);
}
