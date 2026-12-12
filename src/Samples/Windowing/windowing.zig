const std = @import("std");

const zw = @import("zig_winui_reactor");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
const GridLength = model.GridLength;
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
        .win_create => wsp.open(.plain, .{ .body = "New child window!", .extended = true }),
        .win_create_sized => {
            const w = st.win_width;
            const h = st.win_height;
            const minw = st.win_min_width;
            const minh = st.win_min_height;
            const maxw = st.win_max_width;
            const maxh = st.win_max_height;
            if (minw > w or w > maxw or minh > h or h > maxh) return;
            const body = std.fmt.allocPrint(std.heap.page_allocator,
                "Initial client area: {d} by {d} DIPs. Width is constrained to {d} to {d} DIPs and height to {d} to {d} DIPs. Try resizing this window.",
                .{ w, h, minw, maxw, minh, maxh }) catch "Initial client area";
            wsp.open(.sized, .{
                .title = "Window client size and constraints (experimental)",
                .body = body,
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

fn numBox(ctx: anytype, key: []const u8, header: []const u8, value: f64, comptime make: *const fn (f64) Msg) View {
    return ctx.numberBox(.{
        .header = header,
        .value = value,
        .minimum = 1,
        .maximum = 10000,
        .small_change = 10,
        .spin_button_placement = .compact,
        .validation_mode = .invalid_input_overwritten,
        .on_value_changed = ctx.valueChanged(key, make),
    }).styled(.{ .h_align = .stretch });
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

    cards.append(a, ctx.text("Create top-level XAML windows and configure their client-area size. Each example opens a separate window.").styled(.{
        .foreground = .{ .theme = model.Theme.primary_text },
        .font_size = 14,
        .text_wrapping = .wrap,
        .h_align = .left,
        .margin = .{ 0, 0, 8, 0 },
    })) catch {};

    const create_example = ctx.vstack(12, &.{
        ctx.text("This stable example uses AppWindow.ResizeClient to request a 500 by 500 physical-pixel client area.").styled(model.body_style),
        ctx.button("Create new Window", .win_create),
    });
    cards.append(a, ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_create, "header"),
        .example = create_example,
        .source = sample_def.section(source_create, "c#"),
        .source_open = s.source_open,
    }, wrap)) catch {};

    const invalid = st.win_min_width > st.win_width or st.win_width > st.win_max_width or
        st.win_min_height > st.win_height or st.win_height > st.win_max_height;
    const sizing_example = ctx.vstack(12, &.{
        ctx.text("Configure the initial, minimum, and maximum client-area dimensions in device-independent pixels (DIPs). The initial size must be within the minimum and maximum limits.").styled(model.body_style),
        ctx.infoBarWith("Check the window dimensions", if (invalid) "Width and Height must be within their minimum and maximum limits." else "", .{
            .severity = .@"error",
            .is_open = invalid,
            .is_closable = true,
        }),
        ctx.button("Open configured window", .win_create_sized),
    });

    const rows = [_]GridLength{
        .{ .auto = {} }, .{ .auto = {} }, .{ .auto = {} },
    };
    const cols = [_]GridLength{ .{ .star = 1 }, .{ .star = 1 } };
    var options = ctx.grid(&rows, &cols, &.{
        numBox(ctx, "win-w", "Width", st.win_width, winWidthMsg).at(0, 0),
        numBox(ctx, "win-h", "Height", st.win_height, winHeightMsg).at(0, 1),
        numBox(ctx, "win-minw", "MinWidth", st.win_min_width, winMinWidthMsg).at(1, 0),
        numBox(ctx, "win-minh", "MinHeight", st.win_min_height, winMinHeightMsg).at(1, 1),
        numBox(ctx, "win-maxw", "MaxWidth", st.win_max_width, winMaxWidthMsg).at(2, 0),
        numBox(ctx, "win-maxh", "MaxHeight", st.win_max_height, winMaxHeightMsg).at(2, 1),
    });
    options.grid.row_spacing = 12;
    options.grid.column_spacing = 12;

    cards.append(a, ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_sizing, "header"),
        .example = sizing_example,
        .options = options,
        .substitutions = &.{
            .{ .key = "Width", .value = ctx.fmt("{d}", .{@as(i64, @intFromFloat(st.win_width))}) },
            .{ .key = "Height", .value = ctx.fmt("{d}", .{@as(i64, @intFromFloat(st.win_height))}) },
            .{ .key = "MinWidth", .value = ctx.fmt("{d}", .{@as(i64, @intFromFloat(st.win_min_width))}) },
            .{ .key = "MinHeight", .value = ctx.fmt("{d}", .{@as(i64, @intFromFloat(st.win_min_height))}) },
            .{ .key = "MaxWidth", .value = ctx.fmt("{d}", .{@as(i64, @intFromFloat(st.win_max_width))}) },
            .{ .key = "MaxHeight", .value = ctx.fmt("{d}", .{@as(i64, @intFromFloat(st.win_max_height))}) },
        },
        .is_experimental = true,
        .source = sample_def.section(source_sizing, "xaml"),
        .source_open = s.source_open,
    }, wrap)) catch {};

    return model.pageAs(Msg, ctx, s, "Window", "Create top-level XAML windows and configure their client-area size.", cards.items, wrap);
}
