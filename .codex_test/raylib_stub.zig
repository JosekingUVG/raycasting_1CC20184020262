pub const Image = struct {};

pub fn loadImage(file_name: [:0]const u8) error{LoadImage}!Image {
    _ = file_name;
    return .{};
}

pub fn unloadImage(image: Image) void {
    _ = image;
}
