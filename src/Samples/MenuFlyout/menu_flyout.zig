const std = @import("std");

const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const Gen = model.gen_enums;
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;

pub const State = struct {
    send: *const fn (model.Msg) void,
    repeat: bool = true,
    shuffle: bool = true,
    orientation: u8 = 1,
    size: u8 = 1,
    mf_pick: []const u8 = "",
};

pub const Msg = union(enum) {
    mf_toggle: struct { which: u8, label: []const u8 },
    mf_radio: struct { group: u8, index: u8, label: []const u8 },
    mf_pick: []const u8,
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
        .mf_toggle => |t| {
            if (t.which == 0) st.repeat = !st.repeat else st.shuffle = !st.shuffle;
            st.mf_pick = t.label;
        },
        .mf_radio => |r| {
            if (r.group == 0) st.orientation = r.index else st.size = r.index;
            st.mf_pick = r.label;
        },
        .mf_pick => |v| st.mf_pick = v,
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

const source_sort = @embedFile("MenuFlyoutSort.txt");

const source_toggle = @embedFile("MenuFlyoutToggle.txt");

const source_cascading = @embedFile("MenuFlyoutCascading.txt");

const source_split = @embedFile("MenuFlyoutSplit.txt");

const source_icons = @embedFile("MenuFlyoutIcons.txt");

const source_icons_accel = @embedFile("MenuFlyoutIconsAccel.txt");

const source_radio = @embedFile("MenuFlyoutRadio.txt");

const share_glyph = "\u{E72D}";
const copy_glyph = "\u{E16F}";
const delete_glyph = "\u{E107}";
const save_glyph = "\u{E74E}";

fn clicked(ctx: anytype, key: []const u8, label: []const u8, glyph: ?[]const u8) model.MenuItemSpec {
    _ = key;
    return .{ .text = label, .glyph = glyph, .click = ctx.bindAuto(.{ .mf_pick = label }) };
}

fn isSortTag(v: []const u8) bool {
    return std.mem.eql(u8, v, "rating") or std.mem.eql(u8, v, "match") or std.mem.eql(u8, v, "distance");
}

fn sortAppBarButton(ctx: anytype, flyout_view: View) View {
    var v = ctx.appBarButtonWithIcon(
        .{ .empty = {} },
        .{ .is_compact = true },
        .{ .kind = .symbol, .value = "Sort" },
    );
    if (v == .generated and v.generated.children.len != 0) {
        const kids = ctx.arena.allocator().alloc(zw.ui.view.GeneratedChild, 2) catch return v;
        kids[0] = .{ .slot = 0, .view = v.generated.children[0].view };
        kids[1] = .{ .slot = 1, .view = ctx.child(flyout_view) };
        v.generated.children = kids;
    }
    return v;
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();
    const s = p.g;
    const placement = Gen.FlyoutPlacementMode.bottom;

    const sort_display = [_]model.MenuItemSpec{
        .{ .text = "By rating", .click = ctx.bindAuto(.{ .mf_pick = "rating" }) },
        .{ .text = "By match", .click = ctx.bindAuto(.{ .mf_pick = "match" }) },
        .{ .text = "By distance", .click = ctx.bindAuto(.{ .mf_pick = "distance" }) },
    };
    const sort_button = sortAppBarButton(
        ctx,
        ctx.menuFlyout(.{ .items = &sort_display, .placement = placement }),
    ).styled(.{ .automation_name = "Sort", .tool_tip = "Sort" });
    const sort_out = ctx.text(if (st.mf_pick.len != 0 and isSortTag(st.mf_pick))
        ctx.fmt("Sort by: {s}", .{st.mf_pick})
    else
        "").styled(model.body_style);
    const example1 = ctx.hstack(0, &.{ sort_button, sort_out });

    const toggle_items = [_]model.MenuItemSpec{
        clicked(ctx, "mf2-reset", "Reset", null),
        .{ .text = "", .kind = .separator },
        .{ .text = "Repeat", .kind = .toggle, .is_checked = st.repeat, .click = ctx.bindAuto(.{ .mf_toggle = .{ .which = 0, .label = "Repeat" } }) },
        .{ .text = "Shuffle", .kind = .toggle, .is_checked = st.shuffle, .click = ctx.bindAuto(.{ .mf_toggle = .{ .which = 1, .label = "Shuffle" } }) },
    };
    const example2 = ctx.buttonWithFlyout(ctx.text("Options"), ctx.menuFlyout(.{ .items = &toggle_items }), null);

    const compressed_children = [_]model.MenuItemSpec{
        clicked(ctx, "mf3-compress-email", "Compress and email", null),
        clicked(ctx, "mf3-compress-7z", "Compress to .7z", null),
        clicked(ctx, "mf3-compress-zip", "Compress to .zip", null),
    };
    const send_to_children = [_]model.MenuItemSpec{
        clicked(ctx, "mf3-bluetooth", "Bluetooth", null),
        clicked(ctx, "mf3-desktop", "Desktop (shortcut)", null),
        .{ .text = "Compressed file", .kind = .submenu, .children = &compressed_children },
    };
    const cascading_items = [_]model.MenuItemSpec{
        clicked(ctx, "mf3-open", "Open", null),
        .{ .text = "Send to", .kind = .submenu, .children = &send_to_children },
    };
    const example3 = ctx.buttonWithFlyout(ctx.text("File Options"), ctx.menuFlyout(.{ .items = &cascading_items }), null);

    const save_children = [_]model.MenuItemSpec{
        clicked(ctx, "mf4-docx", "Save as .docx", null),
        clicked(ctx, "mf4-pdf", "Save as .pdf", null),
        clicked(ctx, "mf4-txt", "Save as .txt", null),
    };
    const share_children = [_]model.MenuItemSpec{
        clicked(ctx, "mf4-email", "Share via email", null),
        clicked(ctx, "mf4-link", "Share via link", null),
    };
    const split_items = [_]model.MenuItemSpec{
        .{ .text = "Save", .glyph = save_glyph, .kind = .split, .children = &save_children, .click = ctx.bindAuto(.{ .mf_pick = "Save" }) },
        .{ .text = "Share", .glyph = share_glyph, .kind = .split, .children = &share_children, .click = ctx.bindAuto(.{ .mf_pick = "Share" }) },
    };
    const split_out = ctx.text(if (st.mf_pick.len != 0 and !isSortTag(st.mf_pick))
        ctx.fmt("Clicked: {s}", .{st.mf_pick})
    else
        "").styled(model.body_style);
    const example4 = ctx.hstack(0, &.{
        ctx.buttonWithFlyout(ctx.text("File Options"), ctx.menuFlyout(.{ .items = &split_items }), null),
        split_out,
    });

    const icon_items = [_]model.MenuItemSpec{
        clicked(ctx, "mf5-share", "Share", share_glyph),
        clicked(ctx, "mf5-copy", "Copy", copy_glyph),
        clicked(ctx, "mf5-delete", "Delete", delete_glyph),
        .{ .text = "", .kind = .separator },
        clicked(ctx, "mf5-rename", "Rename", null),
        clicked(ctx, "mf5-select", "Select", null),
    };
    const example5 = ctx.buttonWithFlyout(ctx.text("Edit Options"), ctx.menuFlyout(.{ .items = &icon_items }), null);

    const accel_items = [_]model.MenuItemSpec{
        .{ .text = "Share", .glyph = share_glyph, .accelerators = &.{zw.ui.ir.accelerator(83, 1)}, .click = ctx.bindAuto(.{ .mf_pick = "Share" }) },
        .{ .text = "Copy", .glyph = copy_glyph, .accelerators = &.{zw.ui.ir.accelerator(67, 1)}, .click = ctx.bindAuto(.{ .mf_pick = "Copy" }) },
        .{ .text = "Delete", .glyph = delete_glyph, .accelerators = &.{zw.ui.ir.accelerator(46, 0)}, .click = ctx.bindAuto(.{ .mf_pick = "Delete" }) },
        .{ .text = "", .kind = .separator },
        clicked(ctx, "mf6-rename", "Rename", null),
        clicked(ctx, "mf6-select", "Select", null),
    };
    const example6 = ctx.buttonWithFlyout(ctx.text("Edit Options"), ctx.menuFlyout(.{ .items = &accel_items }), null);

    const radio_items = [_]model.MenuItemSpec{
        .{ .text = "Landscape", .kind = .radio, .group_name = "OrientationGroup", .is_checked = st.orientation == 0, .click = ctx.bindAuto(.{ .mf_radio = .{ .group = 0, .index = 0, .label = "Landscape" } }) },
        .{ .text = "Portrait", .kind = .radio, .group_name = "OrientationGroup", .is_checked = st.orientation == 1, .click = ctx.bindAuto(.{ .mf_radio = .{ .group = 0, .index = 1, .label = "Portrait" } }) },
        .{ .text = "", .kind = .separator },
        .{ .text = "Small icons", .kind = .radio, .group_name = "SizeGroup", .is_checked = st.size == 0, .click = ctx.bindAuto(.{ .mf_radio = .{ .group = 1, .index = 0, .label = "Small icons" } }) },
        .{ .text = "Medium icons", .kind = .radio, .group_name = "SizeGroup", .is_checked = st.size == 1, .click = ctx.bindAuto(.{ .mf_radio = .{ .group = 1, .index = 1, .label = "Medium icons" } }) },
        .{ .text = "Large icons", .kind = .radio, .group_name = "SizeGroup", .is_checked = st.size == 2, .click = ctx.bindAuto(.{ .mf_radio = .{ .group = 1, .index = 2, .label = "Large icons" } }) },
    };
    const example7 = ctx.buttonWithFlyout(ctx.text("Options"), ctx.menuFlyout(.{ .items = &radio_items }), null);

    const cards = a.alloc(View, 7) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_sort, "header"),
        .example = example1,
        .source = sample_def.section(source_sort, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[1] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_toggle, "header"),
        .example = example2,
        .source = sample_def.section(source_toggle, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[2] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_cascading, "header"),
        .example = example3,
        .source = sample_def.section(source_cascading, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[3] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_split, "header"),
        .example = example4,
        .source = sample_def.section(source_split, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[4] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_icons, "header"),
        .example = example5,
        .source = sample_def.section(source_icons, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[5] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_icons_accel, "header"),
        .example = example6,
        .source = sample_def.section(source_icons_accel, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[6] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_radio, "header"),
        .example = example7,
        .source = sample_def.section(source_radio, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    return model.pageAs(Msg, ctx, s, "MenuFlyout", "A MenuFlyout displays lightweight UI that is light dismissed by clicking or tapping off of it. Use it to let the user choose from a contextual list of simple commands or options.", cards, wrap);
}
