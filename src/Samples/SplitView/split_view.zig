const std = @import("std");

const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");
const Brush = zw.ui.view.Brush;
const Theme = zw.ui.view.Theme;

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const Gen = model.gen_enums;
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;

pub const State = struct {
    send: *const fn (model.Msg) void,
    pane_open: bool = true,
    sv_right: bool = false,
    sv_display_mode: i32 = 0,
    sv_pane_bg: i32 = 0,
    sv_open_len: f64 = 256,
    sv_compact_len: f64 = 48,
    sv_content: []const u8 = "",
};

pub const Msg = union(enum) {
    toggle_pane,
    sv_placement_toggle,
    sv_display_mode_changed: i32,
    sv_pane_bg_changed: i32,
    sv_open_len_changed: f64,
    sv_compact_len_changed: f64,
    sv_nav_click: []const u8,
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
        .toggle_pane => st.pane_open = !st.pane_open,
        .sv_placement_toggle => st.sv_right = !st.sv_right,
        .sv_display_mode_changed => |v| st.sv_display_mode = v,
        .sv_pane_bg_changed => |v| st.sv_pane_bg = v,
        .sv_open_len_changed => |v| st.sv_open_len = v,
        .sv_compact_len_changed => |v| st.sv_compact_len = v,
        .sv_nav_click => |label| st.sv_content = label,
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

const source = @embedFile("SplitViewSource.txt");

const display_modes = [_][]const u8{ "Inline", "CompactInline", "Overlay", "CompactOverlay" };
const pane_bgs = [_][]const u8{
    "SystemControlBackgroundChromeMediumLowBrush", "Red", "Blue", "Green",
};

fn dmChanged(i: i32) Msg {
    return .{ .sv_display_mode_changed = i };
}
fn bgChanged(i: i32) Msg {
    return .{ .sv_pane_bg_changed = i };
}
fn openLenChanged(v: f64) Msg {
    return .{ .sv_open_len_changed = v };
}
fn compactLenChanged(v: f64) Msg {
    return .{ .sv_compact_len_changed = v };
}
fn navPayload(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    const labels = [_][]const u8{ "People Page", "Globe Page", "Message Page", "Mail Page" };
    const i = model.read.listViewSelectedIndexOf(sender) orelse -1;
    if (i < 0 or i >= labels.len) return .{ .sv_nav_click = "" };
    return .{ .sv_nav_click = labels[@intCast(i)] };
}

const NavCtx = struct {};
var nav_ctx = NavCtx{};

fn navCell(_: *anyopaque, _: i32, text: []const u8, arena: std.mem.Allocator) anyerror!View {
    var rest = text;
    var right = false;
    if (std.mem.startsWith(u8, rest, "R|")) {
        right = true;
        rest = rest[2..];
    } else if (std.mem.startsWith(u8, rest, "L|")) {
        rest = rest[2..];
    }
    const bar = std.mem.indexOfScalar(u8, rest, '|') orelse return zw.ui.factories.text(rest);
    const symbol = std.fmt.parseInt(i32, rest[0..bar], 10) catch 0;
    const label = try arena.dupe(u8, rest[bar + 1 ..]);

    const icon_props = try arena.create([1]zw.ui.ir.GeneratedProp);
    icon_props.* = .{.{ .slot = Gen.Prop.symbol_icon.symbol, .value = .{ .flag = symbol } }};
    const icon = zw.ui.factories.generated(1, Gen.Desc.symbol_icon, icon_props).styled(.{
        .grid_column = if (right) 1 else 0,
    });
    const name = zw.ui.factories.text(label).styled(.{
        .grid_column = if (right) 0 else 1,
        .margin = if (right) .{ 0, 0, 24, 0 } else .{ 24, 0, 0, 0 },
        .v_align = .center,
    });

    const kids = try arena.alloc(View, 2);
    kids[0] = if (right) name else icon;
    kids[1] = if (right) icon else name;

    const template = if (right)
        zw.ui.factories.gridTemplate("auto", "* auto", kids)
    else
        zw.ui.factories.gridTemplate("auto", "auto *", kids);
    return template.styled(.{
        .margin = if (right) .{ 0, 0, 2, 0 } else .{ 2, 0, 0, 0 },
        .automation_name = label,
        .h_align = .stretch,
    });
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();

    const s = p.g;
    const nav_left_items = [_][]const u8{
        "L|57637|People", "L|57643|Globe", "L|57695|Message", "L|57625|Mail",
    };
    const nav_right_items = [_][]const u8{
        "R|57637|People", "R|57643|Globe", "R|57695|Message", "R|57625|Mail",
    };
    const nav_items: []const []const u8 = if (st.sv_right) &nav_right_items else &nav_left_items;
    const nav_list = ctx.listViewWithCells(nav_items, .{
        .ctx = &nav_ctx,
        .build = navCell,
    }, 1, ctx.payload("sv-nav", navPayload)).styled(.{ .v_align = .stretch });

    const pane = ctx.vstack(12, &.{
        ctx.text("PANE CONTENT").styled(.{
            .apply_style = "BaseTextBlockStyle",
            .margin = .{ 60, 12, 0, 0 },
        }),
        nav_list,
    });

    const content_area = ctx.vstack(0, &.{
        ctx.text("SPLITVIEW CONTENT").styled(.{
            .apply_style = "BaseTextBlockStyle",
            .margin = .{ 12, 12, 0, 0 },
        }),
        ctx.text(st.sv_content).styled(.{
            .apply_style = "BodyTextBlockStyle",
            .margin = .{ 12, 12, 0, 0 },
        }),
    });

    const pane_bg: Brush = switch (st.sv_pane_bg) {
        0 => .{ .theme = Theme.ref("SystemControlBackgroundChromeMediumLowBrush") },
        1 => .{ .solid = 0xFFFF0000 },
        2 => .{ .solid = 0xFF0000FF },
        else => .{ .solid = 0xFF008000 },
    };

    const dm_vals = [_]i32{ 1, 3, 0, 2 };
    const dm: Gen.SplitViewDisplayMode = @fromBackingInt(@intCast(dm_vals[@intCast(@max(st.sv_display_mode, 0))]));
    const placement: Gen.SplitViewPanePlacement = if (st.sv_right) .right else .left;
    const split = ctx.splitView(pane, content_area, .{
        .is_pane_open = st.pane_open,
        .pane_placement = placement,
        .open_pane_length = st.sv_open_len,
        .compact_pane_length = st.sv_compact_len,
        .display_mode = dm,
        .pane_background = pane_bg,
    }).styled(.{ .width = 400, .height = 300, .v_align = .top });

    const toggle = ctx.withEvents(ctx.toggleButton(ctx.text("IsPaneOpen"), .{ .is_checked = st.pane_open, .is_three_state = false }), &.{
        .{ .event = .click, .action = ctx.bindAuto(.toggle_pane) },
    });
    const placement_switch = ctx.toggleSwitchWith(.sv_placement_toggle, .{
        .header = "Placement",
        .on_content = "Right",
        .off_content = "Left",
    }).styled(.{ .is_on = st.sv_right, .min_width = 120 });
    const dm_combo = ctx.comboBoxWithPayload(&display_modes, ctx.selectionChanged("sv-dm", dmChanged), .{ .header = "DisplayMode" })
        .styled(.{ .selected_index = st.sv_display_mode, .width = 196 });
    const bg_combo = ctx.comboBoxWithPayload(&pane_bgs, ctx.selectionChanged("sv-bg", bgChanged), .{ .header = "PaneBackground" })
        .styled(.{ .selected_index = st.sv_pane_bg, .width = 196 });
    const open_slider = ctx.vstack(0, &.{
        ctx.text("OpenPaneLength").styled(model.body_style),
        ctx.sliderPayload(ctx.valueChanged("sv-open", openLenChanged)).styled(.{
            .minimum = 128,
            .maximum = 500,
            .step_frequency = 8,
            .value = st.sv_open_len,
            .width = 196,
        }),
    });
    const compact_slider = ctx.vstack(0, &.{
        ctx.text("CompactPaneLength").styled(model.body_style),
        ctx.sliderPayload(ctx.valueChanged("sv-compact", compactLenChanged)).styled(.{
            .minimum = 24,
            .maximum = 128,
            .step_frequency = 8,
            .value = st.sv_compact_len,
            .width = 196,
        }),
    });
    const options = ctx.vstack(12, &.{ toggle, placement_switch, dm_combo, bg_combo, open_slider, compact_slider });

    const cards = a.alloc(View, 1) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source, "header"),
        .example = split,
        .options = options,
        .source = sample_def.section(source, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    return model.pageAs(Msg, ctx, s, "SplitView", "Use a SplitView to display content, such as navigation options, in a pane on the side. There are multiple options for displaying the pane, namely CompactOverlay, Compact, Overlay, Inline. If you are looking for a hamburger navigation pattern, check out the NavigationView sample.", cards, wrap);
}
