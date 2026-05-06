# cologz

A _colorful_, simple stderr logger for Zig.

## Features

- Customizable colors for modules and functions
- Configurable buffer size
- Function-scoped logging
- Built-in color palette or custom hex colors

## Installation

1. Add cologz as a dependency in your `build.zig.zon`:

```
zig fetch --save "git+https://github.com/ItzNikDi/cologz#0.15.2"
```

2. In `build.zig`, add the `cologz` module as a dependency:

```zig
const cologz = b.dependency("cologz", .{
    .target = target,
    .optimize = optimize,
});

exe.root_module.addImport("cologz", cologz.module("cologz"));
```

## Usage

### Basic Module Logger

```zig
const cologz = @import("cologz");

const log = cologz.Module(.http, cologz.Color.blue);

pub fn main() !void {
    log.info("Server starting on port {d}", .{8080}); // supports formatted output
    log.err("Failed to bind to port :\", .{});
}
```

### Function-Scoped Logger

```zig
const log = cologz.Module(.database, 0x9B59B6); // accepts hex-coded colors

pub fn executeQuery() void {
    const func_log = log.function(.executeQuery, cologz.Color.green);
    func_log.info("Executing query...", .{});
    func_log.debug("Query: SELECT * FROM users", .{});
}
```

### As Default Logger (std.log replacement)

In your root file (e.g., `main.zig`):

```zig
pub const std_options: std.Options = .{
    .logFn = cologz.defaultLogFn,
};

pub fn main() !void {
    std.log.info("This uses cologz automatically!", .{});
}
```

### Custom Buffer Size

```zig
const log = cologz.ModuleWithBuffer(.myapp, cologz.Color.cyan, 1024);
```

### Built-in Colors

```zig
cologz.Color.red      // 0xFF0000
cologz.Color.green    // 0x00FF00
cologz.Color.blue     // 0x0000FF
cologz.Color.orange   // 0xFFA500
cologz.Color.purple   // 0x9B59B6
cologz.Color.cyan     // 0x00FFFF
cologz.Color.pink     // 0xFF69B4
cologz.Color.yellow   // 0xFFFF00
cologz.Color.gray     // 0x808080
```

## Example Output

```
info: (http): Server starting on port 8080
error: (http): Failed to bind to port :\
debug: (database) -> {executeQuery}: Query: SELECT * FROM users
```

---

### If you liked this project, make sure to ⭐ it!
