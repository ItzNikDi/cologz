/// Some pre-defined colors to use with the logger.
pub const Color = enum(u24) {
    red = 0xFF0000,
    green = 0x00FF00,
    blue = 0x0000FF,
    orange = 0xFFA500,
    purple = 0x9B59B6,
    cyan = 0x00FFFF,
    pink = 0xFF69B4,
    yellow = 0xFFFF00,
    gray = 0x808080,

    pub fn value(self: Color) u24 {
        return @intFromEnum(self);
    }
};
