const std = @import("std");

const test_targets = [_]std.Target.Query{
    .{}, // native
    // .{
    //     .cpu_arch = .x86_64,
    //     .os_tag = .windows,
    // },
    // .{
    //     .cpu_arch = .x86_64,
    //     .os_tag = .linux,
    // },
    // .{
    //     .cpu_arch = .aarch64,
    //     .os_tag = .macos,
    // },
};

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const exe = b.addExecutable(.{
        .name = "fortz",
        .root_module = b.createModule(.{ 
            .root_source_file = b.path("src/main.zig"),
            .target = target,
            .optimize = optimize,
        }),
    });

    b.installArtifact(exe);

    const run_exe = b.addRunArtifact(exe);

    const run_step = b.step("run", "Run the application");
    run_step.dependOn(&run_exe.step);

    // Forward command line arguments to the executable
    // zig build run -- arg1 arg2 ...
    if (b.args) |args| {
        run_exe.addArgs(args);
    }

    // Unit tests.
    const test_step = b.step("test", "Run unit tests");

    for (test_targets) |test_target| {
        const heap_stack_internal_tests = b.addTest(.{
            .name = "heap-stack-tests",
            .root_module = b.createModule(.{ 
                .root_source_file = b.path("src/heap_stack.zig"),
                .target = b.resolveTargetQuery(test_target),
            }),
        });

        test_step.dependOn(&b.addRunArtifact(heap_stack_internal_tests).step);
        

        // const evaluator_tests = b.addTest(.{
        //     .name = "evaluator-tests",
        //     .root_module = b.createModule(.{ 
        //         .root_source_file = b.path("src/evaluator.zig"),
        //         .target = b.resolveTargetQuery(test_target),
        //     }),
        // });
        
        // test_step.dependOn(&b.addRunArtifact(evaluator_tests).step);
    }
}
