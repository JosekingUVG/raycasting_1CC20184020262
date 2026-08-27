const std = @import("std");
const Game = @import("app/game.zig").Game;

pub fn main(init: std.process.Init) !void {
    var game = try Game.init(init);
    defer game.deinit();
    game.run();
}
