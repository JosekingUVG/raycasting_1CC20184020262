pub const CellKind = enum {
    empty,
    floor,
    wall,
    bridge_wall,
    bridge_floor,
    river,
    door,
    player_spawn,

    pub fn isSolid(self: CellKind) bool {
        return switch (self) {
            .wall, .bridge_wall, .river, .door => true,
            .empty, .floor, .bridge_floor, .player_spawn => false,
        };
    }

    pub fn blocksRay(self: CellKind) bool {
        return switch (self) {
            .wall, .bridge_wall, .door => true,
            .empty, .floor, .bridge_floor, .river, .player_spawn => false,
        };
    }
};
