const rl = @import("raylib");

pub const Point = struct { x: i32, y: i32 };

pub const Framebuffer = struct {
    width: i32,
    height: i32,
    image: rl.Image,
    texture: ?rl.Texture = null,

    pub fn init(width: i32, height: i32) Framebuffer {
        return .{
            .width = width,
            .height = height,
            .image = rl.genImageColor(width, height, rl.Color.black),
        };
    }

    pub fn deinit(self: *Framebuffer) void {
        if (self.texture) |texture| rl.unloadTexture(texture);
        rl.unloadImage(self.image);
        self.* = undefined;
    }

    pub fn clear(self: *Framebuffer, color: rl.Color) void {
        self.image.clearBackground(color);
    }

    pub fn drawPixel(self: *Framebuffer, point: Point, color: rl.Color) void {
        if (point.x < 0 or point.y < 0 or point.x >= self.width or point.y >= self.height) return;
        self.image.drawPixel(point.x, point.y, color);
    }

    pub fn drawPixelAlpha(self: *Framebuffer, point: Point, color: rl.Color) void {
        if (color.a == 0) return;
        if (color.a == 255) {
            self.drawPixel(point, color);
            return;
        }
        if (point.x < 0 or point.y < 0 or point.x >= self.width or point.y >= self.height) return;

        const background = self.image.getColor(point.x, point.y);
        const alpha = @as(f32, @floatFromInt(color.a)) / 255.0;
        const inverse = 1.0 - alpha;
        self.image.drawPixel(point.x, point.y, .{
            .r = @intFromFloat(@as(f32, @floatFromInt(color.r)) * alpha + @as(f32, @floatFromInt(background.r)) * inverse),
            .g = @intFromFloat(@as(f32, @floatFromInt(color.g)) * alpha + @as(f32, @floatFromInt(background.g)) * inverse),
            .b = @intFromFloat(@as(f32, @floatFromInt(color.b)) * alpha + @as(f32, @floatFromInt(background.b)) * inverse),
            .a = 255,
        });
    }

    pub fn drawLine(self: *Framebuffer, start: Point, end: Point, color: rl.Color) void {
        const dx: f32 = @floatFromInt(end.x - start.x);
        const dy: f32 = @floatFromInt(end.y - start.y);
        const steps: i32 = @intFromFloat(@max(@abs(dx), @abs(dy)));
        if (steps == 0) return self.drawPixel(start, color);

        const x_step = dx / @as(f32, @floatFromInt(steps));
        const y_step = dy / @as(f32, @floatFromInt(steps));
        var x: f32 = @floatFromInt(start.x);
        var y: f32 = @floatFromInt(start.y);
        var i: i32 = 0;
        while (i <= steps) : (i += 1) {
            self.drawPixel(.{ .x = @intFromFloat(@round(x)), .y = @intFromFloat(@round(y)) }, color);
            x += x_step;
            y += y_step;
        }
    }

    pub fn drawRectangle(self: *Framebuffer, position: Point, width: i32, height: i32, color: rl.Color) void {
        var y: i32 = 0;
        while (y < height) : (y += 1) {
            var x: i32 = 0;
            while (x < width) : (x += 1) {
                self.drawPixel(.{ .x = position.x + x, .y = position.y + y }, color);
            }
        }
    }

    pub fn present(self: *Framebuffer) void {
        if (self.texture) |texture| rl.unloadTexture(texture);
        self.texture = rl.loadTextureFromImage(self.image) catch null;
        if (self.texture) |texture| rl.drawTexture(texture, 0, 0, rl.Color.white);
    }
};
