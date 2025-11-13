const std = @import("std");

/// Prints a formatted message to the console without a newline.
pub fn print(comptime fmt: []const u8, args: anytype) void {
    std.debug.print(fmt, args);
}


/// Prints a formatted message to the console with a newline.
/// This function is a simple wrapper around `std.debug.print` that
/// appends a newline character after the message.
pub fn println(comptime fmt: []const u8, args: anytype) void {
    // Print the formatted message to the console
    print(fmt, args);

    // Print a newline after the message
    std.debug.print("\n", .{});
}
