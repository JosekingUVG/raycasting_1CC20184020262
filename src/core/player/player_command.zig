pub const PlayerCommand = struct {
    forward: f32 = 0.0,
    strafe: f32 = 0.0,
    turn: f32 = 0.0,

    pub fn isMoving(self: PlayerCommand) bool {
        return self.forward != 0.0 or self.strafe != 0.0;
    }
};
