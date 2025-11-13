const std = @import("std");
const builtin = @import("builtin");

// SEE: https://ziggit.dev/t/testing-errors-and-std-log-err/2595

/// Logs an error message using the provided logger.
/// During testing it logs to the warning level, otherwise to the error level.
/// We need this to avoid "failed" test, when a function logs an error.
pub fn logError(logger: type, comptime fmt: []const u8, args: anytype) void {
    if (builtin.is_test) {
        logger.warn(fmt, args);
    }
    else {
        logger.err(fmt, args);
    }
}
