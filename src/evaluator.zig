const std = @import("std");
const Allocator = std.mem.Allocator;
const log = std.log.scoped(.evaluator);

const heap_stack = @import("heap_stack.zig");
const io = @import("io.zig");


/// Source evaluation related errors.
pub const HeapStackError = error {
    StackOverflow,
    StackUnderflow,
    IndexOutOfBounds
};


pub const Evaluator = struct {
    /// Defines private fields, which should not be accessed by the user directly.
    const Private = struct {
        heap_stack: heap_stack.HeapStack,
        allocator: Allocator,

        /// Sets the default field values.
        pub fn init(allocator: Allocator, n: usize) !Private {
            const result = Private{
                .allocator = allocator,
                .heap_stack = try heap_stack.HeapStack.init(allocator, n)
            };

            return result;
        }

        /// Frees the resources used by the private part of the heap stack.
        pub fn deinit(self: *Private) void {
            self.heap_stack.deinit();
            self.allocator = undefined;
            self.heap_stack = undefined;
        }
    };
    
    /// Private fields, which should not be accessed by the user directly.
    private: Private = undefined,

    /// Initializes a new heap stack.
    pub fn init(allocator: Allocator, n: usize) !Evaluator {
        const result = Evaluator {
            .private = try Private.init(allocator, n)
        };

        log.debug("Evaluator with heap stack for {d} data items initialized", .{n});

        return result;
    }

    /// Frees the resources used by the heap stack.
    pub fn deinit(self: *Evaluator) void {
        self.private.deinit();
        log.debug("Evaluator deinitialized", .{});
    }


    /// Evaluates the source code.
    pub fn eval(self: *Evaluator, source: []const u8) !void {
        // The {s} is a format for printing a string value.
        log.debug("Source:\n{s}", .{source});

        // Use the heap stack for something...
        try self.private.heap_stack.push(123);
        const value = try self.private.heap_stack.pop();

        io.println("Popped value: {d}", .{value});
    }

};

// Tests

