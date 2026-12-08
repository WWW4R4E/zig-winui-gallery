const std = @import("std");

const zw = @import("zig_winui_reactor");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;
const sample_def = @import("../../sample_def.zig");
const wsp = @import("../../windowing_support.zig");

const source_create = @embedFile("WindowingCreateMultipleWindows.txt");
const source_sizing = @embedFile("WindowingWindowSizing.txt");

pub const State = struct {
    send: *const fn (model.Msg) void,
    win_width: f64 = 640,
    win_height: f64 = 480,
    win_min_width: f64 = 320,
    win_min_height: f64 = 240,
    win_max_width: f64 = 960,
    win_max_height: f64 = 720,
};

pub const Msg = union(enum) {
    win_width_changed: f64,
    win_height_changed: f64,
    win_min_width_changed: f64,
    win_min_height_changed: f64,
    win_max_width_changed: f64,
    win_max_height_changed: f64,
    win_create,
    win_create_sized,
    root: model.Msg,
};

fn wrap(m: model.Msg) Msg {
    return .{ .root = m };
}

pub fn create(p: Props, _: *anyopaque) !State {
    return .{ .send = p.send };
}

pub fn update(st: *State, m: Msg, _: *anyopaque) void {
    switch (m) {
        .win_width_changed => |v| st.win_width = v,
        .win_height_changed => |v| st.win_height = v,
        .win_min_width_changed => |v| st.win_min_width = v,
        .win_min_height_changed => |v| st.win_min_height = v,
        .win_max_width_changed => |v| st.win_max_width = v,
        .win_max_height_changed => |v| st.win_max_height = v,
        .win_create => wsp.open(.plain, .{ .body = "New child window!" }),
        .win_create_sized => {
            const w = st.win_width;
            const h = st.win_height;
            const minw = st.win_min_width;
            const minh = st.win_min_height;
            const maxw = st.win_max_width;
            const maxh = st.win_max_height;
            if (minw > w or w > maxw or minh > h or h > maxh) return;
            wsp.open(.sized, .{
                .title = "Window client size and constraints",
                .body = "Resize this window to explore its client-area constraints.",
                .width = @intFromFloat(w),
                .height = @intFromFloat(h),
                .min_w = @intFromFloat(minw),
                .min_h = @intFromFloat(minh),
                .max_w = @intFromFloat(maxw),
                .max_h = @intFromFloat(maxh),
            });
        },
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

fn numRow(ctx: anytype, key: []const u8, header: []const u8, value: f64, comptime make: *const fn (f64) Msg) View {
    return ctx.vstack(2, &.{
        ctx.text(ctx.fmt("{s}: {d:.0}", .{ header, value })).styled(model.secondary_style),
        ctx.sliderPayload(ctx.valueChanged(key, make)).styled(.{
            .minimum = 1,
            .maximum = 10000,
            .value = value,
            .width = 260,
            .h_align = .left,
        }),
    });
}

fn winWidthMsg(v: f64) Msg {
    return .{ .win_width_changed = v };
}
fn winHeightMsg(v: f64) Msg {
    return .{ .win_height_changed = v };
}
fn winMinWidthMsg(v: f64) Msg {
    return .{ .win_min_width_changed = v };
}
fn winMinHeightMsg(v: f64) Msg {
    return .{ .win_min_height_changed = v };
}
fn winMaxWidthMsg(v: f64) Msg {
    return .{ .win_max_width_changed = v };
}
fn winMaxHeightMsg(v: f64) Msg {
    return .{ .win_max_height_changed = v };
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();
    const s = p.g;
    var cards = std.ArrayListUnmanaged(View).empty;

    const create_example = ctx.vstack(12, &.{
        ctx.text("This example creates a top-level XAML window with a 500 by 500 physical-pixel client area.").styled(model.body_style),
        ctx.button("Create new Window", .win_create),
    });
    cards.append(a, ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_create, "header"),
        .description = "Opens a separate top-level window; each example opens its own window.",
        .example = create_example,
        .source = sample_def.section(source_create, "c#"),
        .source_open = s.source_open,
    }, wrap)) catch {};

    var sizing_children = std.ArrayListUnmanaged(View).empty;
    sizing_children.append(a, ctx.text("Configure the initial, minimum, and maximum client-area dimensions. The initial size must be within the min/max limits.").styled(model.body_style)) catch {};
    var sizing_error: ?[]const u8 = null;
    if (st.win_min_width > st.win_width or st.win_width > st.win_max_width or
        st.win_min_height > st.win_height or st.win_height > st.win_max_height)
    {
        sizing_error = "Width and Height must be within their minimum and maximum limits.";
    }
    if (sizing_error) |err| {
        sizing_children.append(a, ctx.infoBarWithSeverity("Check the window dimensions", err, .@"error")) catch {};
    }
    sizing_children.append(a, ctx.button("Open configured window", .win_create_sized)) catch {};
    const sizing_example = ctx.vstack(12, sizing_children.items);

    const options = ctx.vstack(8, &.{
        numRow(ctx, "win-w", "Width", st.win_width, winWidthMsg),
        numRow(ctx, "win-h", "Height", st.win_height, winHeightMsg),
        numRow(ctx, "win-minw", "MinWidth", st.win_min_width, winMinWidthMsg),
        numRow(ctx, "win-minh", "MinHeight", st.win_min_height, winMinHeightMsg),
        numRow(ctx, "win-maxw", "MaxWidth", st.win_max_width, winMaxWidthMsg),
        numRow(ctx, "win-maxh", "MaxHeight", st.win_max_height, winMaxHeightMsg),
    });
    const output = ctx.vstack(6, &.{
        ctx.text(ctx.fmt("Initial: {d:.0} x {d:.0} DIPs", .{ st.win_width, st.win_height })).styled(model.body_style),
        ctx.text(ctx.fmt("Min: {d:.0} x {d:.0}   Max: {d:.0} x {d:.0}", .{ st.win_min_width, st.win_min_height, st.win_max_width, st.win_max_height })).styled(model.secondary_style),
    });
    cards.append(a, ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_sizing, "header"),
        .description = "EXPERIMENTAL — configure initial/min/max client-area dimensions in DIPs.",
        .example = sizing_example,
        .output = output,
        .options = options,
        .is_experimental = true,
        .source = sample_def.section(source_sizing, "xaml"),
        .source_open = s.source_open,
    }, wrap)) catch {};

    return model.pageAs(Msg, ctx, s, "Window", "", cards.items, wrap);
}
