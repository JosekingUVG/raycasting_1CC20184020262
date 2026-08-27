pub const ViewMode = enum {
    minimap,
    first_person,

    pub fn toggle(self: ViewMode) ViewMode {
        return switch (self) {
            .minimap => .first_person,
            .first_person => .minimap,
        };
    }
};
