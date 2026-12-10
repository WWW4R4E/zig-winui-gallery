const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const g = model.gen_enums;
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;

pub const State = struct {
    send: *const fn (model.Msg) void,
    value: f64 = 1,
    opacity_on: bool = true,
    dm_index: i32 = 0,
    style_index: i32 = 0,
};

pub const Msg = union(enum) {
    value_changed: f64,
    opacity_toggle,
    dm_changed: i32,
    style_changed: i32,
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
        .value_changed => |v| st.value = v,
        .opacity_toggle => st.opacity_on = !st.opacity_on,
        .dm_changed => |v| st.dm_index = v,
        .style_changed => |v| st.style_index = v,
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

fn dmMsg(i: i32) Msg {
    return .{ .dm_changed = i };
}

fn styleMsg(i: i32) Msg {
    return .{ .style_changed = i };
}

fn nbPayload(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .value_changed = zw.ui.read.numberBoxValueOf(sender) };
}

const nav_items = [_]zw.ui.ir.NavItem{
    .{ .label = "Home", .tag = "home", .icon = @backingInt(g.Symbol.home) },
    .{ .label = "Account", .tag = "account", .icon = @backingInt(g.Symbol.contact) },
    .{
        .label = "Inbox",
        .tag = "inbox",
        .icon = @backingInt(g.Symbol.mail),
        .automation_name = "Inbox, 5 notifications",
        .badge = .{ .value = 5, .style_key = "AttentionValueInfoBadgeStyle" },
    },
};
const dm_items = [_][]const u8{ "LeftExpanded", "LeftCompact", "Top" };
const style_items = [_][]const u8{ "Attention", "Informational", "Success", "Critical" };
const style_keys = [_][3][]const u8{
    .{ "AttentionIconInfoBadgeStyle", "AttentionValueInfoBadgeStyle", "AttentionDotInfoBadgeStyle" },
    .{ "InformationalIconInfoBadgeStyle", "InformationalValueInfoBadgeStyle", "InformationalDotInfoBadgeStyle" },
    .{ "SuccessIconInfoBadgeStyle", "SuccessValueInfoBadgeStyle", "SuccessDotInfoBadgeStyle" },
    .{ "CriticalIconInfoBadgeStyle", "CriticalValueInfoBadgeStyle", "CriticalDotInfoBadgeStyle" },
};

const src1 = @embedFile("InfoBadgeSrc1.txt");
const src2 = @embedFile("InfoBadgeSrc2.txt");
const src3 = @embedFile("InfoBadgeSrc3.txt");
const src4 = @embedFile("InfoBadgeSrc4.txt");

fn styleKey(idx: i32, kind: usize) []const u8 {
    const row: usize = @intCast(if (idx >= 0 and idx < style_keys.len) idx else 0);
    return style_keys[row][kind];
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();
    const s = p.g;

    const dm: g.NavigationViewPaneDisplayMode = switch (st.dm_index) {
        1 => .left_compact,
        2 => .top,
        else => .left,
    };
    var nav_items_rt = nav_items;
    nav_items_rt[2].badge = .{
        .value = 5,
        .style_key = "AttentionValueInfoBadgeStyle",
        .opacity = if (st.opacity_on) 1.0 else 0.0,
    };
    const nv = ctx.navigationView("ibadge-nv", .{
        .items = &nav_items_rt,
        .pane_display_mode = dm,
        .is_pane_open = st.dm_index != 1,
        .selected = -1,
        .content = ctx.text(""),
    }).styled(.{ .height = 300 });
    const op_toggle = ctx.toggleSwitchWith(.opacity_toggle, .{ .header = "InfoBadge Opacity" })
        .styled(.{ .is_on = st.opacity_on });
    const dm_combo = ctx.comboBoxWithPayload(&dm_items, ctx.selectionChanged("ibadge-dm", dmMsg), .{ .header = "Display Mode" })
        .styled(.{ .selected_index = st.dm_index });
    const options1 = ctx.vstack(12, &.{ op_toggle, dm_combo }).styled(.{ .width = 160 });

    const styles = ctx.hstack(20, &.{
        ctx.infoBadge(.empty, .{}).styled(.{ .apply_style = styleKey(st.style_index, 0), .h_align = .right }),
        ctx.infoBadge(.empty, .{ .value = 10 }).styled(.{ .apply_style = styleKey(st.style_index, 1), .h_align = .right }),
        ctx.infoBadge(.empty, .{}).styled(.{ .apply_style = styleKey(st.style_index, 2), .v_align = .center }),
    }).styled(.{ .h_align = .center });
    const style_combo = ctx.comboBoxWithPayload(&style_items, ctx.selectionChanged("ibadge-style", styleMsg), .{ .header = "Styles" })
        .styled(.{ .selected_index = st.style_index });
    const options2 = ctx.vstack(0, &.{style_combo}).styled(.{ .width = 160 });

    const icon_badge = ctx.infoBadge(ctx.fontIconSource(.{ .glyph = "\u{F13C}" }), .{ .value = -1 }).styled(.{
        .background = .{ .solid = 0xFFC42B1C },
        .h_align = .right,
        .v_align = .top,
    });
    const inner_grid = ctx.grid(&.{.{ .star = 1 }}, &.{.{ .star = 1 }}, &.{
        ctx.symbolIcon(.{ .symbol = .sync }).styled(.{ .h_align = .center, .grid_row = 0, .grid_column = 0 }),
        icon_badge.at(0, 0),
    }).styled(.{ .h_align = .stretch, .v_align = .stretch });
    const refresh_btn = ctx.buttonWith(inner_grid, null).styled(.{
        .width = 200,
        .height = 60,
        .padding = .{ 0, 0, 0, 0 },
        .h_align = .center,
        .horizontal_content_alignment = .stretch,
        .vertical_content_alignment = .stretch,
        .tool_tip = "Refresh required",
        .automation_name = "Example3Button",
    });

    const dynamic = ctx.infoBadge(.empty, .{ .value = @intFromFloat(st.value) }).styled(.{ .h_align = .center });
    const value_nb = ctx.numberBox(.{
        .value = st.value,
        .header = "InfoBadge Value",
        .minimum = -1,
        .spin_button_placement = .@"inline",
        .on_value_changed = ctx.payloadClick("ibadge-nb", nbPayload),
    });
    const options4 = ctx.vstack(0, &.{value_nb}).styled(.{ .width = 160 });

    const cards = a.alloc(View, 4) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{ .header = sample_def.section(src1, "header"), .example = nv, .options = options1, .horizontal_content_alignment = .stretch, .source = sample_def.section(src1, "xaml"), .source_open = s.source_open }, wrap);
    cards[1] = ce.renderAs(Msg, ctx, .{ .header = sample_def.section(src2, "header"), .example = styles, .options = options2, .horizontal_content_alignment = .stretch, .source = sample_def.section(src2, "xaml"), .source_open = s.source_open }, wrap);
    cards[2] = ce.renderAs(Msg, ctx, .{ .header = sample_def.section(src3, "header"), .example = refresh_btn, .horizontal_content_alignment = .stretch, .source = sample_def.section(src3, "xaml"), .source_open = s.source_open }, wrap);
    cards[3] = ce.renderAs(Msg, ctx, .{ .header = sample_def.section(src4, "header"), .example = dynamic, .options = options4, .horizontal_content_alignment = .stretch, .source = sample_def.section(src4, "xaml"), .source_open = s.source_open }, wrap);
    return model.pageAs(Msg, ctx, s, "InfoBadge", "Badging is a non-intrusive and intuitive way to display notifications or bring focus to an area within an app - whether that be for notifications, indicating new content, or showing an alert.", cards, wrap);
}
