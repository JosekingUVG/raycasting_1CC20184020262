const std = @import("std");
const rl = @import("raylib");
const ArenaMenu = @import("../app/arena_menu.zig").ArenaMenu;
const ArenaCatalog = @import("../resources/arena_catalog.zig").ArenaCatalog;

pub const ArenaMenuRenderer = struct {
    pub fn render(
        menu: *const ArenaMenu,
        catalog: *const ArenaCatalog,
        active_index: usize,
        screen_width: i32,
        screen_height: i32,
    ) void {
        if (!menu.is_open) return;

        const panel_margin: i32 = 18;
        const panel_width = @max(screen_width - panel_margin * 2, 1);
        const panel_height = @max(screen_height - panel_margin * 2, 1);
        rl.drawRectangle(0, 0, screen_width, screen_height, .{ .r = 0, .g = 0, .b = 0, .a = 180 });
        rl.drawRectangle(
            panel_margin,
            panel_margin,
            panel_width,
            panel_height,
            .{ .r = 20, .g = 28, .b = 38, .a = 245 },
        );
        rl.drawRectangleLines(
            panel_margin,
            panel_margin,
            panel_width,
            panel_height,
            .{ .r = 110, .g = 190, .b = 255, .a = 255 },
        );

        rl.drawText("SELECCIONAR ARENA", panel_margin + 16, panel_margin + 14, 22, rl.Color.white);

        const row_height: i32 = 28;
        const list_top = panel_margin + 52;
        const list_bottom = screen_height - panel_margin - 50;
        const visible_rows_i32 = @max(@divTrunc(list_bottom - list_top, row_height), 1);
        const visible_rows: usize = @intCast(visible_rows_i32);
        const start_index = if (menu.selected_index >= visible_rows)
            menu.selected_index - visible_rows + 1
        else
            0;
        const end_index = @min(start_index + visible_rows, catalog.entries.len);

        var line_buffer: [256]u8 = undefined;
        for (catalog.entries[start_index..end_index], start_index..) |entry, index| {
            const is_selected = index == menu.selected_index;
            const is_active = index == active_index;
            const prefix: []const u8 = if (is_selected) ">" else " ";
            const suffix: []const u8 = if (is_active) "  [actual]" else "";
            const label = std.fmt.bufPrintZ(&line_buffer, "{s} {s}{s}", .{ prefix, entry.name, suffix }) catch continue;
            const row: i32 = @intCast(index - start_index);
            const y = list_top + row * row_height;

            if (is_selected) {
                rl.drawRectangle(
                    panel_margin + 10,
                    y - 3,
                    panel_width - 20,
                    row_height,
                    .{ .r = 45, .g = 78, .b = 105, .a = 255 },
                );
            }
            const color = if (is_selected)
                rl.Color.yellow
            else if (is_active)
                rl.Color.green
            else
                rl.Color.light_gray;
            rl.drawText(label, panel_margin + 18, y, 20, color);
        }

        if (menu.load_error) |load_error| {
            const error_text = std.fmt.bufPrintZ(
                &line_buffer,
                "No se pudo cargar: {s}",
                .{@errorName(load_error)},
            ) catch "No se pudo cargar la arena";
            rl.drawText(error_text, panel_margin + 16, screen_height - panel_margin - 43, 16, rl.Color.red);
        } else {
            rl.drawText(
                "Flechas: elegir   ENTER: cargar/cerrar",
                panel_margin + 16,
                screen_height - panel_margin - 35,
                15,
                rl.Color.light_gray,
            );
        }
    }
};
