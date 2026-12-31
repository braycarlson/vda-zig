const std = @import("std");

const assert = std.debug.assert;

const Artifact = struct {
    name: []const u8,
    root: []const u8,
};

const Context = struct {
    builder: *std.Build,
    filters: []const []const u8,
    optimize: std.lang.Optimize,
    steps: Steps,
    target: std.Build.ResolvedTarget,
};

const Steps = struct {
    check: *std.Build.Step,
    continuous_integration: *std.Build.Step,
    examples: *std.Build.Step,
    test_all: *std.Build.Step,
    test_format: *std.Build.Step,
    test_unit: *std.Build.Step,
};

const artifact_examples = [_]Artifact{
    .{ .name = "create_remove_desktop", .root = "examples/create_remove_desktop.zig" },
    .{ .name = "desktop_notifications", .root = "examples/desktop_notifications.zig" },
    .{ .name = "enumerate_desktops", .root = "examples/enumerate_desktops.zig" },
    .{ .name = "error_handling", .root = "examples/error_handling.zig" },
    .{ .name = "move_window", .root = "examples/move_window.zig" },
    .{ .name = "pin_app", .root = "examples/pin_app.zig" },
    .{ .name = "pin_window", .root = "examples/pin_window.zig" },
    .{ .name = "rename_desktop", .root = "examples/rename_desktop.zig" },
    .{ .name = "switch_desktop", .root = "examples/switch_desktop.zig" },
    .{ .name = "test_all", .root = "examples/test_all.zig" },
};

const artifact_library: Artifact = .{ .name = "zig-vd", .root = module_root };
const artifact_unit_tests: Artifact = .{ .name = "unit_tests", .root = "src/unit_tests.zig" };
const format_paths = [_][]const u8{ "build.zig", "examples", "src" };
const module_root = "src/vd.zig";

const supported_targets = [_]std.Target.Query{
    .{ .cpu_arch = .x86_64, .os_tag = .windows, .abi = .gnu },
};

comptime {
    assert(artifact_examples.len == 10);
    assert(format_paths.len == 3);
    assert(supported_targets.len == 1);
}

pub fn build(builder: *std.Build) void {
    assert(builder.graph.host.result.ptrBitWidth() == 64);

    const filters = builder.option(
        []const []const u8,
        "test-filter",
        "Skip tests that do not match any filter",
    ) orelse &.{};

    const context = Context{
        .builder = builder,
        .filters = filters,
        .optimize = builder.standardOptimizeOption(.{ .preferred_optimize_mode = null }),
        .steps = steps_declare(builder),
        .target = builder.standardTargetOptions(.{ .whitelist = null, .default_target = .{} }),
    };

    _ = builder.addModule("vd", .{
        .root_source_file = builder.path(module_root),
        .target = context.target,
        .optimize = context.optimize,
    });

    add_check(&context);
    add_examples(&context);
    add_format(&context);
    add_library(&context);
    add_unit_tests(&context);

    context.steps.continuous_integration.dependOn(context.steps.check);
    context.steps.continuous_integration.dependOn(context.steps.test_all);
}

fn steps_declare(builder: *std.Build) Steps {
    assert(builder.graph.host.result.ptrBitWidth() == 64);

    const result = Steps{
        .check = builder.step("check", "Compile every artifact for Windows"),
        .continuous_integration = builder.step("ci", "Run every check and test"),
        .examples = builder.step("examples", "Build every example"),
        .test_all = builder.step("test", "Run every test suite and the format check"),
        .test_format = builder.step("test:fmt", "Check that every source file is formatted"),
        .test_unit = builder.step("test:unit", "Run the unit tests and the tidy check"),
    };

    assert(result.check != result.test_all);
    assert(result.test_unit != result.test_all);

    return result;
}

fn module(
    context: *const Context,
    target: std.Build.ResolvedTarget,
    root: []const u8,
) *std.Build.Module {
    assert(target.result.ptrBitWidth() == 64);
    assert(std.mem.endsWith(u8, root, ".zig"));

    return context.builder.createModule(.{
        .root_source_file = context.builder.path(root),
        .target = target,
        .optimize = context.optimize,
    });
}

fn example(
    context: *const Context,
    target: std.Build.ResolvedTarget,
    artifact: *const Artifact,
) *std.Build.Step.Compile {
    assert(target.result.ptrBitWidth() == 64);
    assert(std.mem.startsWith(u8, artifact.root, "examples/"));

    return context.builder.addExecutable(.{
        .name = artifact.name,
        .root_module = context.builder.createModule(.{
            .root_source_file = context.builder.path(artifact.root),
            .target = target,
            .optimize = context.optimize,
            .imports = &.{.{ .name = "vd", .module = module(context, target, module_root) }},
        }),
    });
}

fn library(context: *const Context, target: std.Build.ResolvedTarget) *std.Build.Step.Compile {
    assert(target.result.ptrBitWidth() == 64);
    assert(artifact_library.root.len > 0);

    return context.builder.addLibrary(.{
        .name = artifact_library.name,
        .root_module = module(context, target, artifact_library.root),
    });
}

fn unit_tests(context: *const Context, target: std.Build.ResolvedTarget) *std.Build.Step.Compile {
    assert(target.result.ptrBitWidth() == 64);
    assert(context.filters.len < 64);

    return context.builder.addTest(.{
        .name = artifact_unit_tests.name,
        .root_module = module(context, target, artifact_unit_tests.root),
        .filters = context.filters,
    });
}

fn add_check(context: *const Context) void {
    assert(supported_targets.len > 0);
    assert(context.steps.check != context.steps.test_all);

    for (supported_targets) |query| {
        const resolved = context.builder.resolveTargetQuery(query);

        for (&artifact_examples) |*artifact| {
            context.steps.check.dependOn(&example(context, resolved, artifact).step);
        }

        context.steps.check.dependOn(&library(context, resolved).step);
        context.steps.check.dependOn(&unit_tests(context, resolved).step);
    }
}

fn add_examples(context: *const Context) void {
    assert(context.steps.examples != context.steps.check);
    assert(artifact_examples.len > 0);

    const builder = context.builder;

    for (&artifact_examples) |*artifact| {
        const program = example(context, context.target, artifact);
        const install = builder.addInstallArtifact(program, .{});
        const run = builder.addRunArtifact(program);
        const description = builder.fmt("Run the {s} example", .{artifact.name});
        const step = builder.step(builder.fmt("run-{s}", .{artifact.name}), description);

        run.step.dependOn(&install.step);
        step.dependOn(&run.step);

        context.steps.examples.dependOn(&install.step);
    }
}

fn add_format(context: *const Context) void {
    assert(format_paths.len > 0);
    assert(context.steps.test_format != context.steps.test_all);

    const format = context.builder.addFmt(.{
        .paths = context.builder.pathList(&format_paths),
        .check = true,
    });

    context.steps.test_format.dependOn(&format.step);
    context.steps.test_all.dependOn(&format.step);
}

fn add_library(context: *const Context) void {
    assert(context.steps.check != context.steps.test_all);
    assert(artifact_library.name.len > 0);

    context.builder.installArtifact(library(context, context.target));
}

fn add_unit_tests(context: *const Context) void {
    assert(context.steps.test_unit != context.steps.test_all);
    assert(artifact_unit_tests.root.len > 0);

    const suite = unit_tests(context, context.target);
    const run = context.builder.addRunArtifact(suite);

    run.setCwd(context.builder.path("."));
    run.has_side_effects = true;

    context.steps.test_unit.dependOn(&run.step);
    context.steps.test_all.dependOn(&run.step);
}
