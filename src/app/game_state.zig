const Map = @import("../core/world/map.zig").Map;
const Player = @import("../core/player/player.zig").Player;
const ViewMode = @import("view_mode.zig").ViewMode;

pub const GameState = struct {
    map: Map,
    player: Player,
    view_mode: ViewMode = .minimap,
};
