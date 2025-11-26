const std = @import("std");
const Allocator = std.mem.Allocator;
const log = std.log.scoped(.main);

const io = @import("io.zig");
const heap_stack = @import("heap_stack.zig");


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
    const allocator = std.heap.page_allocator;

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
        log.debug("Argument {d}: {s}\n", .{i, arg});
        i += 1;
    }

    // Load the source file. Freeing is handled automatically.
    const source = try load_source(allocator, args[1]);
    defer allocator.free(source);

    // Evaluate the source code.
    try eval(allocator, source);

    // We are done.
    io.println("Ok", .{});
}


// Evaluates the source code.
fn eval(allocator: Allocator, source: []const u8) !void {
    // The {s} is a format for printing a string value.
    log.debug("Source:\n{s}", .{source});

    var hs = try heap_stack.HeapStack.init(allocator, 256);
    defer hs.deinit();

    try hs.push(123);
    const value = try hs.pop();

    log.debug("Popped value: {d}", .{value});
}


fn load_source(allocator: Allocator, source_path: []const u8) ![]u8 {
    log.debug("Opening source file '{s}'", .{source_path});

    const file = try std.fs.cwd().openFile(source_path, .{});
    defer file.close();

    const file_stat = try file.stat();

    log.debug("Loading source file '{s}', size: {d} Bytes", .{source_path, file_stat.size});

    return try file.readToEndAlloc(allocator, file_stat.size);
}
