const CellKind = @import("../world/cell_kind.zig").CellKind;
const HitSide = @import("hit_side.zig").HitSide;

pub const RayHit = struct {
    hit: bool,
    distance: f32,
    map_x: i32,
    map_y: i32,
    hit_x: f32,
    hit_y: f32,
    side: HitSide,
    cell_kind: CellKind,
};
