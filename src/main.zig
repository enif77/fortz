const std = @import("std");
const Allocator = std.mem.Allocator;
const log = std.log.scoped(.main);

const io = @import("io.zig");
const evaluator = @import("evaluator.zig");


// https://ziglang.org/documentation/master/std/#std.log
pub const std_options: std.Options = .{
    // Set the log level.
    .log_level = .debug,

    // Define logFn to override the std implementation
    //.logFn = myLogFn,
};


pub fn main() !void {
    io.println("Fortz v1.0.0", .{});

    // Allocator used for all allocations.
    var gpa = std.heap.GeneralPurposeAllocator(.{}) {};
    defer if (gpa.deinit() != .ok) @panic("Memory leak detected!");
    const allocator = gpa.allocator();

    // Allocate command line arguments. Freeing is handled automatically.
    const args = try std.process.argsAlloc(allocator);
    defer std.process.argsFree(allocator, args);

    // Check if the correct number of arguments were provided.
    if (args.len < 2)
    {
        io.println("Usage: fortz file.fz", .{});

        return;
    }

    // List all arguments.
    var i: i32 = 0;
    for (args) |arg| {
        log.debug("Argument {d}: {s}", .{i, arg});
        i += 1;
    }

    // Load the source file. Freeing is handled automatically.
    const source = try load_source(allocator, args[1]);
    defer allocator.free(source);

    // Evaluate the source code.
    var e = try evaluator.Evaluator.init(allocator, 256);
    defer e.deinit();
    try e.eval(source);

    // We are done.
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
