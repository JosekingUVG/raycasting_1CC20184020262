const std = @import("std");
const rl = @import("raylib");
const GameConfig = @import("../config/game_config.zig").GameConfig;
const MovementSystem = @import("../core/player/movement_system.zig");
const Input = @import("../platform/raylib/input_adapter.zig");
const FirstPersonRenderer = @import("../render/first_person_renderer.zig").FirstPersonRenderer;
const ArenaMenuRenderer = @import("../render/arena_menu_renderer.zig").ArenaMenuRenderer;
const ArenaCatalog = @import("../resources/arena_catalog.zig").ArenaCatalog;
const ArenaMenu = @import("arena_menu.zig").ArenaMenu;
const ArenaSession = @import("arena_session.zig").ArenaSession;

pub const Game = struct {
    io: std.Io,
    allocator: std.mem.Allocator,
    arena_catalog: ArenaCatalog,
    arena_menu: ArenaMenu,
    active_arena_index: usize,
    session: ArenaSession,

    pub fn init(process_init: std.process.Init) !Game {
        // Las arenas pueden cambiar durante la ejecución, por lo que sus
        // asignaciones deben poder liberarse individualmente.
        const allocator = std.heap.page_allocator;

        var arena_catalog = try ArenaCatalog.discover(
            process_init.io,
            allocator,
            "assets/arenas",
        );
        errdefer arena_catalog.deinit();

        const frozen_index = arena_catalog.indexOf("frozen") orelse
            return error.FrozenArenaNotFound;
        var session = try ArenaSession.load(
            process_init.io,
            allocator,
            arena_catalog.entries[frozen_index].manifest_path,
        );
        errdefer session.deinit();

        rl.initWindow(session.minimap_width, session.minimap_height, "Raycasting - arenas");
        errdefer rl.closeWindow();
        rl.setTargetFPS(GameConfig.target_fps);

        return .{
            .io = process_init.io,
            .allocator = allocator,
            .arena_catalog = arena_catalog,
            .arena_menu = .{},
            .active_arena_index = frozen_index,
            .session = session,
        };
    }

    pub fn deinit(self: *Game) void {
        self.session.deinit();
        self.arena_catalog.deinit();
        rl.closeWindow();
        self.* = undefined;
    }

    pub fn run(self: *Game) void {
        while (!rl.windowShouldClose()) {
            self.update(rl.getFrameTime());
            self.render();
        }
    }

    fn update(self: *Game, delta_time: f32) void {
        if (self.arena_menu.is_open) {
            self.updateArenaMenu();
            return;
        }

        if (Input.arenaMenuPressed()) {
            self.arena_menu.open(self.active_arena_index);
            return;
        }

        if (Input.viewModePressed()) {
            self.session.state.view_mode = self.session.state.view_mode.toggle();
            self.resizeWindowForCurrentView();
        }

        MovementSystem.update(
            &self.session.state.player,
            &self.session.state.map,
            Input.readPlayerCommand(),
            delta_time,
        );
        self.session.sprites.update(delta_time);
    }

    fn updateArenaMenu(self: *Game) void {
        if (Input.menuPreviousPressed()) {
            self.arena_menu.selectPrevious(self.arena_catalog.entries.len);
        }
        if (Input.menuNextPressed()) {
            self.arena_menu.selectNext(self.arena_catalog.entries.len);
        }
        if (!Input.arenaMenuPressed()) return;

        const selected_index = self.arena_menu.selected_index;
        if (selected_index == self.active_arena_index) {
            self.arena_menu.close();
            return;
        }

        self.switchArena(selected_index) catch |load_error| {
            self.arena_menu.reportLoadError(load_error);
        };
    }

    fn switchArena(self: *Game, selected_index: usize) !void {
        var next_session = try ArenaSession.load(
            self.io,
            self.allocator,
            self.arena_catalog.entries[selected_index].manifest_path,
        );

        // Conservar la vista en la que se abrió el menú.
        next_session.state.view_mode = self.session.state.view_mode;
        self.session.deinit();
        self.session = next_session;
        self.active_arena_index = selected_index;
        self.resizeWindowForCurrentView();
        self.arena_menu.close();
    }

    fn resizeWindowForCurrentView(self: *const Game) void {
        switch (self.session.state.view_mode) {
            .minimap => rl.setWindowSize(self.session.minimap_width, self.session.minimap_height),
            .first_person => rl.setWindowSize(self.session.view3d_width, self.session.view3d_height),
        }
    }

    fn render(self: *Game) void {
        switch (self.session.state.view_mode) {
            .minimap => {
                self.session.framebuffer_2d.clear(rl.Color.black);
                self.session.minimap_renderer.render(
                    &self.session.framebuffer_2d,
                    &self.session.state.map,
                    &self.session.state.player,
                    &self.session.raycaster,
                );
            },
            .first_person => {
                self.session.framebuffer_3d.clear(rl.Color.black);
                FirstPersonRenderer.render(
                    &self.session.framebuffer_3d,
                    &self.session.state.map,
                    &self.session.state.player,
                    &self.session.raycaster,
                    &self.session.textures,
                    &self.session.sprites,
                );
            },
        }

        rl.beginDrawing();
        rl.clearBackground(rl.Color.black);
        switch (self.session.state.view_mode) {
            .minimap => self.session.framebuffer_2d.present(),
            .first_person => self.session.framebuffer_3d.present(),
        }
        ArenaMenuRenderer.render(
            &self.arena_menu,
            &self.arena_catalog,
            self.active_arena_index,
            rl.getScreenWidth(),
            rl.getScreenHeight(),
        );
        rl.endDrawing();
    }
};
