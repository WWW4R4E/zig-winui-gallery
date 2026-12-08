const std = @import("std");

const zw = @import("zig_winui_reactor");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;
const sample_def = @import("../../sample_def.zig");

const src_configuration = @embedFile("TitleBarConfiguration.txt");
const src_drag_regions = @embedFile("TitleBarDragRegions.txt");
const src_end_to_end = @embedFile("TitleBarEndToEnd.txt");

pub const State = struct {
    send: *const fn (model.Msg) void,
    back: bool = false,
    pane: bool = false,
};

pub const Msg = union(enum) {
    back_toggle,
    pane_toggle,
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
        .back_toggle => st.back = !st.back,
        .pane_toggle => st.pane = !st.pane,
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

fn inlineTitleBar(ctx: anytype, title: []const u8, subtitle: []const u8, back: bool, pane: bool) View {
    return ctx.generated(zw.ui.generated_controls.Desc.title_bar, &.{
        .{ .slot = 0, .value = .{ .text = title } },
        .{ .slot = 1, .value = .{ .text = subtitle } },
        .{ .slot = 2, .value = .{ .flag = @intFromBool(back) } },
        .{ .slot = 3, .value = .{ .flag = 1 } },
        .{ .slot = 4, .value = .{ .flag = @intFromBool(pane) } },
    });
}

fn toggleRow(ctx: anytype, key: []const u8, header: []const u8, m: Msg, on: bool) View {
    _ = key;
    return ctx.vstack(2, &.{
        ctx.text(header).styled(model.secondary_style),
        ctx.toggleSwitch(m).styled(.{ .is_on = on }),
    });
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();
    var cards = std.ArrayListUnmanaged(View).empty;
    const s = p.g;

    const sample = inlineTitleBar(ctx, "WinUI Gallery", "Preview", st.back, st.pane).styled(.{
        .height = 48,
        .padding = .{ 12, 0, 12, 0 },
        .background = .{ .theme = model.Theme.card_background },
    });
    const options = ctx.vstack(12, &.{
        toggleRow(ctx, "tb-back", "IsBackButtonVisible", .back_toggle, st.back),
        toggleRow(ctx, "tb-pane", "IsPaneToggleButtonVisible", .pane_toggle, st.pane),
    });
    cards.append(a, ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_configuration, "header"),
        .description = "The TitleBar control provides a modern title bar UX with interactive content. Toggle options and watch the sample change.",
        .example = sample,
        .options = options,
        .source = sample_def.section(src_configuration, "xaml"),
        .source_open = s.source_open,
    }, wrap)) catch {};

    cards.append(a, ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_drag_regions, "header"),
        .description = "Drag regions can only be observed on a real window. Open the sample window to toggle TitleBar.IsDragRegion and recompute drag regions.",
        .example = ctx.vstack(12, &.{
            ctx.text("Click below to open a window demonstrating drag regions.").styled(model.body_style),
            ctx.button("Show window", wrap(.titlebar_show_drag)),
        }),
        .source = sample_def.section(src_drag_regions, "xaml"),
        .source_open = s.source_open,
    }, wrap)) catch {};

    cards.append(a, ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_end_to_end, "header"),
        .description = "A TitleBar in a new window, with its properties bound to the navigation frame.",
        .example = ctx.vstack(12, &.{
            ctx.text("Open a standalone window with a fully configured custom title bar.").styled(model.body_style),
            ctx.button("Show window", wrap(.titlebar_show_e2e)),
        }),
        .source = sample_def.section(src_end_to_end, "xaml"),
        .source_open = s.source_open,
    }, wrap)) catch {};

    return model.pageAs(Msg, ctx, s, "TitleBar", "", cards.items, wrap);
}
