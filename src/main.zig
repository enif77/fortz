const std = @import("std");
const Allocator = std.mem.Allocator;
const log = std.log.scoped(.main);

const io = @import("io.zig");

// https://ziglang.org/documentation/master/std/#std.log
pub const std_options: std.Options = .{
    // Set the log level.
    .log_level = .debug,

    // Define logFn to override the std implementation
    //.logFn = myLogFn,
};


pub fn main() !void {
    io.println("Fortz v1.0.0", .{});

    const args = try std.process.argsAlloc(std.heap.page_allocator);
    defer std.process.argsFree(std.heap.page_allocator, args);
    if (args.len < 2)
    {
        io.println("Usage: fortz file.fz", .{});

        return;
    }

    // var i: i32 = 0;
    // for (args) |arg| {
    //     std.debug.print("Argument {d}: {s}\n", .{i, arg});
    //     i += 1;
    // }

    const source = try load_source(std.heap.page_allocator, args[1]);
    defer std.heap.page_allocator.free(source);

    // The {s} is a format for printing a string value.
    log.debug("Source:\n{s}", .{source});

    io.println("Ok", .{});
}


fn load_source(allocator: Allocator, source_path: []const u8) ![]u8 {
    log.debug("Opening source file '{s}'", .{source_path});

    const file = try std.fs.cwd().openFile(source_path, .{});
    defer file.close();

    const file_stat = try file.stat();

    log.debug("Loading source file '{s}', size: {d} Bytes", .{source_path, file_stat.size});

    return try file.readToEndAlloc(allocator, file_stat.size);
}
