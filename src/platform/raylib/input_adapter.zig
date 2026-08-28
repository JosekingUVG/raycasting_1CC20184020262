const rl = @import("raylib");
const PlayerCommand = @import("../../core/player/player_command.zig").PlayerCommand;

pub fn readPlayerCommand() PlayerCommand {
    var command: PlayerCommand = .{};
    if (rl.isKeyDown(.w) or rl.isKeyDown(.up)) command.forward += 1.0;
    if (rl.isKeyDown(.s) or rl.isKeyDown(.down)) command.forward -= 1.0;
    if (rl.isKeyDown(.e)) command.strafe += 1.0;
    if (rl.isKeyDown(.q)) command.strafe -= 1.0;
    if (rl.isKeyDown(.a) or rl.isKeyDown(.left)) command.turn -= 1.0;
    if (rl.isKeyDown(.d) or rl.isKeyDown(.right)) command.turn += 1.0;
    return command;
}

pub fn viewModePressed() bool {
    return rl.isKeyPressed(.m);
}

pub fn arenaMenuPressed() bool {
    return rl.isKeyPressed(.enter);
}

pub fn menuPreviousPressed() bool {
    return rl.isKeyPressed(.up);
}

pub fn menuNextPressed() bool {
    return rl.isKeyPressed(.down);
}
