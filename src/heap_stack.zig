const std = @import("std");
const Allocator = std.mem.Allocator;
const log = std.log.scoped(.heap_stack);

/// Heap and stack related errors.
pub const HeapStackError = error {
    StackOverflow,
    StackUnderflow,
    IndexOutOfBounds
};


// SEE: https://github.com/ziglang/zig/issues/9909#issuecomment-942686366


/// A heap with stack for N 32bit integers.
pub const HeapStack = struct {
    /// Defines private fields, which should not be accessed by the user directly.
    const Private = struct {
        /// The data storage.
        data: []i32,
        
        /// Data pointer. Used by allot() and here() functions.
        dp: usize,

        /// Stack pointer. Points to a position, where the next item will be pushed.
        sp: i32,

        /// The allocator used for memory management.
        allocator: Allocator,

        /// Sets the default field values.
        pub fn init(allocator: Allocator, n: usize) !Private {
            const result = Private{
                .allocator = allocator,
                .data = try allocator.alloc(i32, n),
                .dp = 0,
                .sp = @intCast(n - 1)
            };

            // Zero-initialize the data buffer.
            @memset(result.data, 0);

            return result;
        }

        /// Frees the resources used by the private part of the heap stack.
        pub fn deinit(self: *Private) void {
            self.allocator.free(self.data);
            self.data = undefined;
            self.dp = undefined;
            self.sp = undefined;
        }
    };
    
    /// Private fields, which should not be accessed by the user directly.
    private: Private = undefined,

    /// Initializes a new heap stack.
    pub fn init(allocator: Allocator, n: usize) !HeapStack {
        const result = HeapStack {
            .private = try Private.init(allocator, n)
        };

        log.debug("HeapStack for {d} data items initialized", .{n});

        return result;
    }

    /// Frees the resources used by the heap stack.
    pub fn deinit(self: *HeapStack) void {
        self.private.deinit();

        log.debug("HeapStack deinitialized", .{});
    }

    /// If count is greater than zero, reserves the count address units of data space.
    /// If count is less than zero, releases the count address units of data space.
    /// If count is zero, leaves the data-space pointer unchanged.
    pub fn allot(self: *HeapStack, count: i32) !void {
        if (count == 0) {
            return;
        }

        const dp: i32 = @intCast(self.private.dp);
        if (count > 0 and dp + count > self.private.data.len) {
            return HeapStackError.IndexOutOfBounds;
        }

        if (count < 0 and dp + count < 0) {
            return HeapStackError.IndexOutOfBounds;
        }

        const new_dp: i32 = @intCast(self.private.dp);

        self.private.dp = @intCast(new_dp + count);
    }

    /// Returns the current data pointer value.
    pub fn here(self: *HeapStack) usize {
        return self.private.dp;
    }

    /// Pushes a new item onto the stack.
    /// Returns the HeapStackError.StackOverflow if the stack is full.
    pub fn push(self:  *HeapStack, value: i32) !void {
        if (self.is_full()) {
            return HeapStackError.StackOverflow;
        }

        self.private.data[@intCast(self.private.sp)] = value;
        self.private.sp -= 1;
    }

    /// Removes the topmost item in the stack and returns it.
    /// Returns the HeapStackError.StackUnderflow error if the stack is empty.
    pub fn pop(self: *HeapStack) !i32 {
        if (self.is_empty()) {
            return HeapStackError.StackUnderflow;
        }
        
        self.private.sp += 1;

        return self.private.data[@intCast(self.private.sp)];
    }

    /// Gets the item at the top of the stack without removing it.
    /// Returns the HeapStackError.StackUnderflow error if the stack is empty.
    pub fn peek(self: *HeapStack) !i32 {
        if (self.is_empty()) {
            return HeapStackError.StackUnderflow;
        }
        
        return self.private.data[self.get_top()];
    }

    /// Gets the item at the specified index from the top of the stack without removing it.
    /// Returns the HeapStackError.StackUnderflow error if the stack is empty or the index is out of bounds.
    pub fn pick(self: *HeapStack, index: usize) !i32 {
        if (index >= self.get_count()) {
            return HeapStackError.StackUnderflow;
        }

        return self.private.data[self.get_top() + index];
    }

    /// Gets a value at the specified index in the stack without removing it.
    /// Returns the HeapStackError.IndexOutOfBounds error if the index is out of bounds.
    pub fn get(self: *HeapStack, index: usize) !i32 {
        if (index >= self.private.data.len) {
            return HeapStackError.IndexOutOfBounds;
        }

        return self.private.data[index];
    }

    /// Sets a value at the specified index in the stack.
    /// Returns the HeapStackError.IndexOutOfBounds if the index is out of bounds.
    pub fn set(self: *HeapStack, index: usize, value: i32) !void {
        if (index >= self.private.data.len) {
            return HeapStackError.IndexOutOfBounds;
        }

        self.private.data[index] = value;
    }

    /// Returns the maximal number of items the stack can hold.
    pub fn get_capacity(self: *HeapStack) usize {
        return self.private.data.len;
    }

    /// Returns the current amount of items in the stack.
    pub fn get_count(self: *HeapStack) usize {
        return self.private.data.len - self.get_top();
    }

    /// Returns the index of the top item on the stack.
    pub fn get_top(self: *HeapStack) usize {
        if (self.is_empty()) {
            return self.private.data.len;
        }

        if (self.is_full()) {
            return 0;
        }

        return @intCast(self.private.sp + 1);
    }

    /// Checks if the stack is empty.
    pub fn is_empty(self: *HeapStack) bool {
        return self.private.sp >= self.private.data.len - 1;
    }

    /// Checks if the stack is full.
    pub fn is_full(self: *HeapStack) bool {
        return self.private.sp < 0;
    }
    
    /// Clears the stack, resetting its size to zero.
    pub fn clear(self: *HeapStack) void {
        self.private.dp = 0;
        self.private.sp = @intCast(self.private.data.len - 1);
    }   

    /// Retrieves a slice of bytes from the heap stack starting at a specified index
    /// and spanning a specified number of items. The items are interpreted as `i32`
    /// values, and the resulting slice represents their byte representation.
    ///
    /// # Parameters
    /// - `self`: A pointer to the `HeapStack` instance.
    /// - `from_index`: The starting index in the `HeapStack` data array.
    /// - `items_count`: The number of `i32` items to include in the byte slice.
    ///
    /// # Returns
    /// - A slice of bytes (`[]u8`) representing the specified range of `i32` items.
    /// - Returns an error of type `HeapStackError.IndexOutOfBounds` if the specified
    ///   range exceeds the bounds of the `HeapStack` data array.
    ///
    /// # Errors
    /// - `HeapStackError.IndexOutOfBounds`: Returned if `from_index + items_count`
    ///   exceeds the length of the `HeapStack` data array.
    ///
    /// # Safety
    /// This function assumes that the `HeapStack` data array contains valid `i32`
    /// values. Misaligned or invalid memory access may occur if this assumption is
    /// violated.
    pub fn get_byte_buffer_slice(self: *HeapStack, from_index: usize, items_count: usize) ![]u8 {
        if (from_index + items_count > self.private.data.len) {
            return HeapStackError.IndexOutOfBounds;
        }

        const to_first_item_pointer: *i32 = &self.private.data[from_index];
        const bytes_pointer: [*]u8 = @ptrCast(to_first_item_pointer);
        const bytes_count = items_count * @sizeOf(i32);

        return bytes_pointer[0..bytes_count];
    }
};

// Tests

test "init() initializes a new heap stack with correct default values" {
    var stack = try HeapStack.init(std.testing.allocator, 10);
    defer stack.deinit();

    try std.testing.expectEqual(0, stack.private.dp);

    const expected_sp_value: i32 = @intCast(stack.private.data.len - 1);
    try std.testing.expectEqual(expected_sp_value, stack.private.sp);
}


test "init() zero-initializes the data buffer" {
    var stack = try HeapStack.init(std.testing.allocator, 10);
    defer stack.deinit();

    // Check that the memory is zero-initialized.
    for (stack.private.data) |item| {
        try std.testing.expectEqual(0, item);
    }
}


test "allot() reserves and releases data space correctly" {
    var stack = try HeapStack.init(std.testing.allocator, 20);
    defer stack.deinit();

    // Reserve 10 units of data space
    try stack.allot(10);
    try std.testing.expectEqual(10, stack.private.dp);

    // Release 5 units of data space
    try stack.allot(-5);
    try std.testing.expectEqual(5, stack.private.dp);

    // Reserve 0 units of data space (no change)
    try stack.allot(0);
    try std.testing.expectEqual(5, stack.private.dp);
}


test "allot() returns IndexOutOfBounds error when reserving more space than available" {
    var stack = try HeapStack.init(std.testing.allocator, 10);
    defer stack.deinit();

    const result = stack.allot(@intCast(stack.private.data.len + 1));

    try std.testing.expectEqual(HeapStackError.IndexOutOfBounds, result);
}


test "allot() returns IndexOutOfBounds error when releasing more space than allocated" {
    var stack = try HeapStack.init(std.testing.allocator, 10);
    defer stack.deinit();

    const result = stack.allot(-1);

    try std.testing.expectEqual(HeapStackError.IndexOutOfBounds, result);
}


test "here() returns the current data pointer value" {
    var stack = try HeapStack.init(std.testing.allocator, 10);
    defer stack.deinit();

    try std.testing.expectEqual(0, stack.here());

    try stack.allot(5);
    try std.testing.expectEqual(5, stack.here());
}


test "push() adds items to the stack" {
    var stack = try HeapStack.init(std.testing.allocator, 10);
    defer stack.deinit();

    try stack.push(10);
    try stack.push(20);
    try stack.push(30);

    const top_value = try stack.peek();
    
    try std.testing.expectEqual(30, top_value);
    try std.testing.expectEqual(3, stack.get_count());
}


test "push() returns StackOverflow error when the stack is full" {
    var stack = try HeapStack.init(std.testing.allocator, 10);
    defer stack.deinit();

    stack.private.sp = -1;

    const result = stack.push(100);

    try std.testing.expectEqual(HeapStackError.StackOverflow, result);
}


test "pop() removes and returns the topmost item from the stack" {
    var stack = try HeapStack.init(std.testing.allocator, 10);
    defer stack.deinit();

    try stack.push(10);
    try stack.push(20);
    try stack.push(30);

    const popped_value = try stack.pop();
    try std.testing.expectEqual(30, popped_value);

    const new_top = try stack.peek();
    try std.testing.expectEqual(20, new_top);
}


test "pop() returns StackUnderflow error when the stack is empty" {
    var stack = try HeapStack.init(std.testing.allocator, 10);
    defer stack.deinit();

    const result = stack.pop();

    try std.testing.expectEqual(HeapStackError.StackUnderflow, result);
}


test "peek() returns the topmost item without removing it" {
    var stack = try HeapStack.init(std.testing.allocator, 10);
    defer stack.deinit();

    try stack.push(10);
    try stack.push(20);

    const count_before_peek = stack.get_count();
    try std.testing.expectEqual(2, count_before_peek);

    const top_value = try stack.peek();
    try std.testing.expectEqual(20, top_value);

    const count_after_peek = stack.get_count();
    try std.testing.expectEqual(2, count_after_peek);
}


test "peek() returns StackUnderflow error when the stack is empty" {
    var stack = try HeapStack.init(std.testing.allocator, 10);
    defer stack.deinit();

    const result = stack.peek();

    try std.testing.expectEqual(HeapStackError.StackUnderflow, result);
}


test "pick() returns the correct item from the stack" {
    var stack = try HeapStack.init(std.testing.allocator, 10);
    defer stack.deinit();

    try stack.push(10);
    try stack.push(20);
    try stack.push(30);

    const picked_value = try stack.pick(1);

    try std.testing.expectEqual(20, picked_value);
}


test "pick() returns StackUnderflow error when the stack is empty" {
    var stack = try HeapStack.init(std.testing.allocator, 10);
    defer stack.deinit();

    const result = stack.pick(0);

    try std.testing.expectEqual(HeapStackError.StackUnderflow, result);
}


test "pick() returns StackUnderflow error when the index is greater or equal than the number of items on the stack" {
    var stack = try HeapStack.init(std.testing.allocator, 10);
    defer stack.deinit();

    try stack.push(10);
    try stack.push(20);

    const result = stack.pick(2);

    try std.testing.expectEqual(HeapStackError.StackUnderflow, result);
}


test "get() returns value at specified index" {
    var stack = try HeapStack.init(std.testing.allocator, 10);
    defer stack.deinit();
    const value_index: usize = 5;
    const value: i32 = 10;

    stack.private.data[value_index] = value;
            
    const get_value = try stack.get(value_index);

    try std.testing.expectEqual(value, get_value);
}


test "get() returns IndexOutOfBounds error when index is out of bounds" {
    var stack = try HeapStack.init(std.testing.allocator, 10);
    defer stack.deinit();

    const result = stack.get(stack.private.data.len);

    try std.testing.expectEqual(HeapStackError.IndexOutOfBounds, result);
}


test "set() sets value at specified index" {
    var stack = try HeapStack.init(std.testing.allocator, 10);
    defer stack.deinit();
    const value_index: usize = 5;

    try stack.set(value_index, 42);

    try std.testing.expectEqual(42, stack.private.data[value_index]);
}


test "set() returns IndexOutOfBounds error when index is out of bounds" {
    var stack = try HeapStack.init(std.testing.allocator, 10);
    defer stack.deinit();

    const result = stack.set(stack.private.data.len, 42);

    try std.testing.expectEqual(HeapStackError.IndexOutOfBounds, result);
}


test "get_capacity() returns data.len" {
    var stack = try HeapStack.init(std.testing.allocator, 10);
    defer stack.deinit();

    try std.testing.expectEqual(stack.private.data.len, stack.get_capacity());
}


test "get_count() returns 0 it stack is empty" {
    var stack = try HeapStack.init(std.testing.allocator, 10);
    defer stack.deinit();

    try std.testing.expectEqual(0, stack.get_count());
}


test "get_count() returns the number of pushed items" {
    var stack = try HeapStack.init(std.testing.allocator, 10);
    defer stack.deinit();

    try stack.push(5);
    try stack.push(4);
    try stack.push(3);

    try std.testing.expectEqual(3, stack.get_count());
}


test "get_top() returns data.len when stack is empty" {
    var stack = try HeapStack.init(std.testing.allocator, 10);
    defer stack.deinit();

    const top = stack.get_top();

    try std.testing.expectEqual(stack.private.data.len, top);
}


test "get_top() returns 0 when stack is full" {
    var stack = try HeapStack.init(std.testing.allocator, 10);
    defer stack.deinit();

    stack.private.sp = -1;

    const top = stack.get_top();

    try std.testing.expectEqual(0, top);
}


test "get_top() returns sp + 1 when stack is not empty or full" {
    var stack = try HeapStack.init(std.testing.allocator, 10);
    defer stack.deinit();

    try stack.push(10);
    try stack.push(20);

    const expected_top: usize = @intCast(stack.private.sp + 1);
    const top = stack.get_top();

    try std.testing.expectEqual(expected_top, top);
}


test "is_empty() returns true when sp is greater or equal to data.len - 1" {
    var stack = try HeapStack.init(std.testing.allocator, 10);
    defer stack.deinit();

    stack.private.sp = @intCast(stack.private.data.len - 1);

    try std.testing.expectEqual(true, stack.is_empty());
}


test "is_empty() returns false when sp less than data.len - 1" {
    var stack = try HeapStack.init(std.testing.allocator, 10);
    defer stack.deinit();

    stack.private.sp = @intCast(stack.private.data.len - 2);

    try std.testing.expectEqual(false, stack.is_empty());
}


test "is_full() returns true when sp is less than 0" {
    var stack = try HeapStack.init(std.testing.allocator, 10);
    defer stack.deinit();

    stack.private.sp = -1;

    try std.testing.expectEqual(true, stack.is_full());
}


test "is_full() returns false when sp greater or equal 0" {
    var stack = try HeapStack.init(std.testing.allocator, 10);
    defer stack.deinit();

    stack.private.sp = 0;

    try std.testing.expectEqual(false, stack.is_full());
}


test "clear() sets stack pointer to data.len - 1" {
    var stack = try HeapStack.init(std.testing.allocator, 10);
    defer stack.deinit();
    try stack.push(1);
    try stack.push(2);

    const sp_after_push: usize = @intCast(stack.private.sp);
    try std.testing.expectEqual(stack.private.data.len - 3, sp_after_push);
    
    stack.clear();
    
    const sp_after_clear: usize = @intCast(stack.private.sp);
    try std.testing.expectEqual(stack.private.data.len - 1, sp_after_clear);
}


test "clear() does not remove pushed data" {
    var stack = try HeapStack.init(std.testing.allocator, 10);
    defer stack.deinit();
    const value_index: usize = @intCast(stack.private.sp);
    try stack.push(123);

    const pushed_value = try stack.get(value_index);
    try std.testing.expectEqual(123, pushed_value);       

    stack.clear();
    
    const pushed_value_after_clear = try stack.get(value_index);
    try std.testing.expectEqual(123, pushed_value_after_clear);       
}


test "get_byte_buffer_slice() returns correct byte slice for valid range" {
    var stack = try HeapStack.init(std.testing.allocator, 10);
    defer stack.deinit();

    // Set some values in the stack
    try stack.set(0, 0x11223344);
    try stack.set(1, 0x55667788);

    const bytes_slice = try stack.get_byte_buffer_slice(0, 2);

    const expected = &[_]u8{
        0x44, 0x33, 0x22, 0x11, // Little-endian representation of 0x11223344
        0x88, 0x77, 0x66, 0x55, // Little-endian representation of 0x55667788
    };

    for (bytes_slice, 0..) |_, i| {
        try std.testing.expectEqual(expected[i], bytes_slice[i]);
    } 
}


test "get_byte_buffer_slice() changes correct bytes when used" {
    var stack = try HeapStack.init(std.testing.allocator, 10);
    defer stack.deinit();

    var bytes_slice = try stack.get_byte_buffer_slice(1, 1);

    bytes_slice[0] = 0xAA;
    bytes_slice[1] = 0xBB;

    const updated_value_1 = try stack.get(1);

    // This check works for little-endian targets only.
    // And it works, because init() zero-initializes the memory.
    try std.testing.expectEqual(0xBBAA, updated_value_1);
}


test "get_byte_buffer_slice() returns IndexOutOfBounds error when range exceeds data length" {
    var stack = try HeapStack.init(std.testing.allocator, 10);
    defer stack.deinit();

    const result = stack.get_byte_buffer_slice(5, 10);

    try std.testing.expectEqual(HeapStackError.IndexOutOfBounds, result);
}


test "get_byte_buffer_slice() returns IndexOutOfBounds error when from_index is out of bounds" {
    var stack = try HeapStack.init(std.testing.allocator, 10);
    defer stack.deinit();

    const result = stack.get_byte_buffer_slice(300, 1);

    try std.testing.expectEqual(HeapStackError.IndexOutOfBounds, result);
}


test "get_byte_buffer_slice() returns IndexOutOfBounds error when items_count is zero but from_index is invalid" {
    var stack = try HeapStack.init(std.testing.allocator, 10);
    defer stack.deinit();

    const result = stack.get_byte_buffer_slice(300, 0);

    try std.testing.expectEqual(HeapStackError.IndexOutOfBounds, result);
}


test "get_byte_buffer_slice() returns empty slice when items_count is zero and from_index is valid" {
    var stack = try HeapStack.init(std.testing.allocator, 10);
    defer stack.deinit();

    const result = try stack.get_byte_buffer_slice(0, 0);

    try std.testing.expectEqual(0, result.len);
}
