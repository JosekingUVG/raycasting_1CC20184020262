const rl = @import("raylib");

pub const ImageBounds = struct {
    left: i32,
    top: i32,
    width: i32,
    height: i32,

    pub fn fromFrames(frames: []const rl.Image) !ImageBounds {
        if (frames.len == 0) return error.EmptySpriteAnimation;

        const frame_width = frames[0].width;
        const frame_height = frames[0].height;
        if (frame_width <= 0 or frame_height <= 0) return error.InvalidSpriteImageSize;

        var left = frame_width;
        var top = frame_height;
        var right: i32 = 0;
        var bottom: i32 = 0;
        var has_visible_pixel = false;

        for (frames) |frame| {
            if (frame.width != frame_width or frame.height != frame_height) {
                return error.InconsistentSpriteFrameSize;
            }

            var y: i32 = 0;
            while (y < frame.height) : (y += 1) {
                var x: i32 = 0;
                while (x < frame.width) : (x += 1) {
                    if (frame.getColor(x, y).a == 0) continue;
                    has_visible_pixel = true;
                    left = @min(left, x);
                    top = @min(top, y);
                    right = @max(right, x + 1);
                    bottom = @max(bottom, y + 1);
                }
            }
        }

        if (!has_visible_pixel) return error.TransparentSpriteAnimation;
        return .{
            .left = left,
            .top = top,
            .width = right - left,
            .height = bottom - top,
        };
    }
};
