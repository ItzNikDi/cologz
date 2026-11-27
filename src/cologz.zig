//! A colorful stderr logger for Zig.
//!
//! Example usage:
//! ```
//! const cologz = @import("cologz");
//! const logger = cologz.Module(.http, cologz.Color.blue);
//!
//! pub fn handleRequest() void {
//!     const func_logger = logger.function(.handleRequest, 0x00FF00);
//!     func_logger.info("Processing request", .{});
//! }
//! ```
const std = @import("std");
const testing = std.testing;
pub const Color = @import("colors.zig").Color;

/// Runtime log level filter. Change this to control verbosity.
/// Defaults to `std.log.default_level`.
pub var runtime_log_level: std.log.Level = std.log.default_level;

/// Creates a stderr logger for the specified module.
/// Uses a 512 byte buffer for printing.
///
/// - `scope`: an enum literal tag identifying the module (e.g., `.mymodule`)
/// - `module_color`: `u24` hex color (e.g., `0xFF5733`) or a `cologz.Color` (e.g., `cologz.Color.orange`)
pub fn Module(comptime scope: @EnumLiteral(), comptime module_color: anytype) type {
    return ModuleWithBuffer(scope, module_color, 512);
}

/// Creates a stderr logger for the specified module.
///
/// - `scope`: an enum literal tag identifying the module (e.g., `.mymodule`)
/// - `module_color`: `u24` hex color (e.g., `0xFF5733`) or a `cologz.Color` (e.g., `cologz.Color.orange`)
/// - `buffer_size`: buffer size
pub fn ModuleWithBuffer(comptime scope: @EnumLiteral(), comptime module_color: anytype, comptime buffer_size: usize) type {
    const module_hex_color = switch (@TypeOf(module_color)) {
        u24, comptime_int => module_color,
        Color => module_color.value(),
        else => @compileError("Expected u24 or Color!"),
    };

    return struct {
        pub const scope_tag = scope;

        pub fn err(comptime fmt: []const u8, args: anytype) void {
            logWithMeta(
                buffer_size,
                .err,
                scope,
                module_hex_color,
                null,
                null,
                fmt,
                args,
            );
        }

        pub fn warn(comptime fmt: []const u8, args: anytype) void {
            logWithMeta(
                buffer_size,
                .warn,
                scope,
                module_hex_color,
                null,
                null,
                fmt,
                args,
            );
        }

        pub fn info(comptime fmt: []const u8, args: anytype) void {
            logWithMeta(
                buffer_size,
                .info,
                scope,
                module_hex_color,
                null,
                null,
                fmt,
                args,
            );
        }

        pub fn debug(comptime fmt: []const u8, args: anytype) void {
            logWithMeta(
                buffer_size,
                .debug,
                scope,
                module_hex_color,
                null,
                null,
                fmt,
                args,
            );
        }

        /// Creates a function-scoped logger with its own color.
        ///
        /// - `function_scope`: enum literal for the function name (e.g., `.handleRequest`)
        /// - `function_color`: `u24` hex color or `cologz.Color`
        pub fn function(comptime function_scope: @EnumLiteral(), comptime function_color: anytype) type {
            const function_hex_color = switch (@TypeOf(function_color)) {
                u24, comptime_int => function_color,
                Color => function_color.value(),
                else => @compileError("Expected u24 or Color!"),
            };

            return struct {
                pub fn err(comptime fmt: []const u8, args: anytype) void {
                    logWithMeta(
                        buffer_size,
                        .err,
                        scope,
                        module_hex_color,
                        function_scope,
                        function_hex_color,
                        fmt,
                        args,
                    );
                }

                pub fn warn(comptime fmt: []const u8, args: anytype) void {
                    logWithMeta(
                        buffer_size,
                        .warn,
                        scope,
                        module_hex_color,
                        function_scope,
                        function_hex_color,
                        fmt,
                        args,
                    );
                }

                pub fn info(comptime fmt: []const u8, args: anytype) void {
                    logWithMeta(
                        buffer_size,
                        .info,
                        scope,
                        module_hex_color,
                        function_scope,
                        function_hex_color,
                        fmt,
                        args,
                    );
                }

                pub fn debug(comptime fmt: []const u8, args: anytype) void {
                    logWithMeta(
                        buffer_size,
                        .debug,
                        scope,
                        module_hex_color,
                        function_scope,
                        function_hex_color,
                        fmt,
                        args,
                    );
                }
            };
        }
    };
}

/// Default log function for use with `std_options`.
/// Automatically colorizes logs based on scope using a hash-based palette.
///
/// Usage:
/// ```
/// pub const std_options: std.Options = .{
///     .logFn = cologz.defaultLogFn,
/// };
/// ```
pub fn defaultLogFn(
    comptime level: std.log.Level,
    comptime scope: @EnumLiteral(),
    comptime format: []const u8,
    args: anytype,
) void {
    const scope_color = comptime scopeColor(scope);

    logWithMeta(
        512,
        level,
        scope,
        scope_color,
        null,
        null,
        format,
        args,
    );
}

/// Generates a consistent color for a given scope using a hash-based palette.
fn scopeColor(comptime scope: @EnumLiteral()) u24 {
    const scope_str = @tagName(scope);
    const hash = comptime blk: {
        var h: u32 = 0;
        for (scope_str) |c| {
            h = h *% 31 +% c;
        }
        break :blk h;
    };

    const palette = [_]u24{
        0x3498db, 0x9b59b6, 0xe74c3c, 0x2ecc71,
        0xf39c12, 0x1abc9c, 0xe67e22, 0x95a5a6,
    };

    return palette[hash % palette.len];
}

fn logWithMeta(
    comptime buffer_size: usize,
    comptime level: std.log.Level,
    comptime scope: @EnumLiteral(),
    comptime module_color: u24,
    comptime function_scope: ?@EnumLiteral(),
    comptime function_color: ?u24,
    comptime fmt: []const u8,
    args: anytype,
) void {
    if (@backingInt(level) > @backingInt(runtime_log_level)) return;

    const level_str = levelString(level);
    const scope_str = @tagName(scope);
    const level_col = levelColor(level);
    const module_col = hexToAnsi(module_color);

    const reset_flag = "\x1b[0m";

    var buffer: [buffer_size]u8 = undefined;
    var stderr = std.debug.lockStderr(&buffer);
    defer std.debug.unlockStderr();

    stderr.file_writer.interface.print(
        "{s}{s}{s}: {s}({s}){s}",
        .{ level_col, level_str, reset_flag, module_col, scope_str, reset_flag },
    ) catch return;

    if (function_scope) |fs| {
        const function_str = @tagName(fs);
        const function_col =
            if (function_color) |col_code| hexToAnsi(col_code) else "\x1b[37m";

        stderr.file_writer.interface.print(
            " -> {s}{{{s}}}{s}",
            .{ function_col, function_str, reset_flag },
        ) catch return;
    }

    stderr.file_writer.interface.print(": " ++ fmt ++ "{s}\n", args ++ .{reset_flag}) catch return;
}

test "module creation with u24 color" {
    const logger = Module(.test_module, 0xFF5783);
    _ = logger;
}

test "module creation with Color enum" {
    const logger = Module(.test_module, Color.purple);
    _ = logger;
}

test "function logger creation" {
    const logger = Module(.test_module, Color.blue);
    const func_logger = logger.function(.testFunc, 0x00FF00);
    _ = func_logger;
}

test "Color enum values are correct" {
    try testing.expectEqual(@as(u24, 0xFF0000), Color.red.value());
    try testing.expectEqual(@as(u24, 0x00FF00), Color.green.value());
    try testing.expectEqual(@as(u24, 0x0000FF), Color.blue.value());
}

fn levelString(level: std.log.Level) []const u8 {
    return switch (level) {
        .err => "error",
        else => @tagName(level),
    };
}

fn levelColor(level: std.log.Level) []const u8 {
    return switch (level) {
        .err => "\x1b[31m",
        .warn => "\x1b[33m",
        .info => "\x1b[32m",
        .debug => "\x1b[36m",
    };
}

test "levelColor returns correct ANSI codes" {
    try testing.expectEqualStrings("\x1b[31m", levelColor(.err));
    try testing.expectEqualStrings("\x1b[33m", levelColor(.warn));
    try testing.expectEqualStrings("\x1b[32m", levelColor(.info));
    try testing.expectEqualStrings("\x1b[36m", levelColor(.debug));
}

fn hexToAnsi(comptime hex_code: u24) []const u8 {
    const r = (hex_code >> 16) & 0xFF;
    const g = (hex_code >> 8) & 0xff;
    const b = hex_code & 0xff;

    return std.fmt.comptimePrint("\x1b[38;2;{d};{d};{d}m", .{ r, g, b });
}

test "hexToAnsi converts colors correctly" {
    const red_ansi = comptime hexToAnsi(0xFF0000);
    try testing.expectEqualStrings("\x1b[38;2;255;0;0m", red_ansi);

    const green_ansi = comptime hexToAnsi(0x00FF00);
    try testing.expectEqualStrings("\x1b[38;2;0;255;0m", green_ansi);
}

test "logger produces output" {
    const logger = Module(.test_module, Color.blue);

    // writing to stderr, not ideal, but will do the trick :|
    logger.info("test message", .{});
    logger.err("error message", .{});
}

test "function logger produces output" {
    const logger = Module(.test_module, Color.blue);
    const func_logger = logger.function(.testFunc, Color.green);

    func_logger.info("function test", .{});
}

test "logger handles format arguments" {
    const logger = Module(.test_module, 0xFFFFFF);

    logger.info("Number: {d}", .{42});
    logger.info("String: {s}", .{"hello"});
    logger.warn("Multiple: {d} {s}", .{ 42, "test" });
}

test "logger handles empty messages" {
    const logger = Module(.test_module, Color.red);
    logger.info("", .{});
}

test "logger handles long messages" {
    const logger = Module(.test_module, Color.cyan);
    const long_msg: [200]u8 = @splat('a');
    logger.debug(&long_msg, .{});
}
