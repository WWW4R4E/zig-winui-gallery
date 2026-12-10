const std = @import("std");

const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;

const source_group = @embedFile("RadioButtonGroup.txt");
const source_strings = @embedFile("RadioButtonStrings.txt");

pub const State = struct {
    send: *const fn (model.Msg) void,
    output: []const u8 = "Select an option.",
    bg_color: u32 = 0xFFFFFFFF,
    border_color: u32 = 0xFFFFD700,
};

pub const Msg = union(enum) {
    group_changed: i32,
    bg_changed: i32,
    border_changed: i32,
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
        .group_changed => |i| st.output = if (i >= 0 and i < 3)
            std.fmt.allocPrint(std.heap.page_allocator, "You selected Option {d}", .{i + 1}) catch "Select an option."
        else
            "Select an option.",
        .bg_changed => |i| st.bg_color = switch (i) {
            0 => 0xFF008000,
            1 => 0xFFFFFF00,
            else => 0xFFFFFFFF,
        },
        .border_changed => |i| st.border_color = switch (i) {
            0 => 0xFF006400,
            1 => 0xFFFFD700,
            else => 0xFFFFFFFF,
        },
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

fn groupChanged(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .group_changed = model.read.radioButtonsSelectedIndexOf(sender) orelse -1 };
}
fn bgChanged(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .bg_changed = model.read.radioButtonsSelectedIndexOf(sender) orelse 0 };
}
fn borderChanged(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .border_changed = model.read.radioButtonsSelectedIndexOf(sender) orelse 0 };
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const s = p.g;
    const cards = ctx.arena.allocator().alloc(View, 2) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);

    const group1 = ctx.radioButtons(.{
        .items = &.{ "Option 1", "Option 2", "Option 3" },
        .selected_index = null,
        .max_columns = null,
        .header = "Options:",
        .on_change = ctx.payload("rb-group", groupChanged),
    });
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_group, "header"),
        .example = ctx.vstack(0, &.{group1}),
        .output = ctx.text(st.output).styled(model.body_style),
        .source = sample_def.section(source_group, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    const bg = ctx.radioButtons(.{
        .items = &.{ "Green", "Yellow", "White" },
        .selected_index = 0,
        .max_columns = 3,
        .header = "Background",
        .on_change = ctx.payload("rb-bg", bgChanged),
    });
    const border = ctx.radioButtons(.{
        .items = &.{ "Green", "Yellow", "White" },
        .selected_index = 1,
        .max_columns = 3,
        .header = "Border",
        .on_change = ctx.payload("rb-border", borderChanged),
    });
    const preview = ctx.border(ctx.text("").styled(.{ .width = 0, .height = 0 }), .{}).styled(.{
        .height = 50,
        .margin = .{ 0, 10, 0, 10 },
        .background = .{ .solid = st.bg_color },
        .border_brush = .{ .solid = st.border_color },
        .border_thickness = .{ 10, 10, 10, 10 },
    });
    cards[1] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_strings, "header"),
        .example = ctx.vstack(0, &.{ bg, border, preview }),
        .source = sample_def.section(source_strings, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    return model.pageAs(Msg, ctx, s, "RadioButton", "A control that allows a user to select a single option from a group of options.", cards, wrap);
}
