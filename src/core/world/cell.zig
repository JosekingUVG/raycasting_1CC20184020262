const CellKind = @import("cell_kind.zig").CellKind;
const AppearanceId = @import("appearance_id.zig").AppearanceId;

pub const Cell = struct {
    kind: CellKind,
    appearance: AppearanceId,
};
