const std = @import("std");

const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;

pub const State = struct {
    send: *const fn (model.Msg) void,
    picks: [3][]const u8 = .{ "", "", "" },
};

pub const Msg = union(enum) {
    mb_pick: struct { card: u8, label: []const u8 },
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
        .mb_pick => |p| {
            if (p.card < st.picks.len) st.picks[p.card] = p.label;
        },
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

const source_simple = @embedFile("MenuBarSimple.txt");

const source_accelerators = @embedFile("MenuBarAccelerators.txt");

const source_submenus = @embedFile("MenuBarSubmenus.txt");

fn clickOutput(st: *const State, card: usize, ctx: anytype) View {
    const picked = st.picks[card];
    const text = if (picked.len != 0)
        ctx.fmt("You clicked: {s}", .{picked})
    else
        "";
    return ctx.text(text).styled(model.body_style);
}

fn clicked(ctx: anytype, card: u8, key: []const u8, label: []const u8) model.MenuItemSpec {
    _ = key;
    return .{ .text = label, .click = ctx.bindAuto(.{ .mb_pick = .{ .card = card, .label = label } }) };
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();
    const s = p.g;

    const c1_file = [_]model.MenuItemSpec{
        clicked(ctx, 0, "mb1-new", "New"),
        clicked(ctx, 0, "mb1-open", "Open"),
        clicked(ctx, 0, "mb1-save", "Save"),
        clicked(ctx, 0, "mb1-exit", "Exit"),
    };
    const c1_edit = [_]model.MenuItemSpec{
        clicked(ctx, 0, "mb1-undo", "Undo"),
        clicked(ctx, 0, "mb1-cut", "Cut"),
        clicked(ctx, 0, "mb1-copy", "Copy"),
        clicked(ctx, 0, "mb1-paste", "Paste"),
    };
    const c1_help = [_]model.MenuItemSpec{clicked(ctx, 0, "mb1-about", "About")};
    const c1_menus = [_]model.MenuItemSpec{
        .{ .text = "File", .children = &c1_file },
        .{ .text = "Edit", .children = &c1_edit },
        .{ .text = "Help", .children = &c1_help },
    };
    const example1 = ctx.vstack(0, &.{
        clickOutput(st, 0, ctx),
        ctx.menuBarWith(.{ .items = &c1_menus }),
    });

    const c2_file = [_]model.MenuItemSpec{
        .{ .text = "New", .accelerators = &.{zw.ui.ir.accelerator(78, 1)}, .click = ctx.bindAuto(.{ .mb_pick = .{ .card = 1, .label = "New" } }) },
        .{ .text = "Open", .accelerators = &.{zw.ui.ir.accelerator(79, 1)}, .click = ctx.bindAuto(.{ .mb_pick = .{ .card = 1, .label = "Open" } }) },
        .{ .text = "Save", .accelerators = &.{zw.ui.ir.accelerator(83, 1)}, .click = ctx.bindAuto(.{ .mb_pick = .{ .card = 1, .label = "Save" } }) },
        .{ .text = "Exit", .accelerators = &.{zw.ui.ir.accelerator(69, 1)}, .click = ctx.bindAuto(.{ .mb_pick = .{ .card = 1, .label = "Exit" } }) },
    };
    const c2_edit = [_]model.MenuItemSpec{
        .{ .text = "Undo", .accelerators = &.{zw.ui.ir.accelerator(90, 1)}, .click = ctx.bindAuto(.{ .mb_pick = .{ .card = 1, .label = "Undo" } }) },
        .{ .text = "Cut", .accelerators = &.{zw.ui.ir.accelerator(88, 1)}, .click = ctx.bindAuto(.{ .mb_pick = .{ .card = 1, .label = "Cut" } }) },
        .{ .text = "Copy", .accelerators = &.{zw.ui.ir.accelerator(67, 1)}, .click = ctx.bindAuto(.{ .mb_pick = .{ .card = 1, .label = "Copy" } }) },
        .{ .text = "Paste", .accelerators = &.{zw.ui.ir.accelerator(86, 1)}, .click = ctx.bindAuto(.{ .mb_pick = .{ .card = 1, .label = "Paste" } }) },
    };
    const c2_help = [_]model.MenuItemSpec{
        .{ .text = "About", .accelerators = &.{zw.ui.ir.accelerator(73, 1)}, .click = ctx.bindAuto(.{ .mb_pick = .{ .card = 1, .label = "About" } }) },
    };
    const c2_menus = [_]model.MenuItemSpec{
        .{ .text = "File", .children = &c2_file },
        .{ .text = "Edit", .children = &c2_edit },
        .{ .text = "Help", .children = &c2_help },
    };
    const example2 = ctx.vstack(0, &.{
        clickOutput(st, 1, ctx),
        ctx.menuBarWith(.{ .items = &c2_menus }),
    });

    const c3_new_children = [_]model.MenuItemSpec{
        clicked(ctx, 2, "mb3-plain-text", "Plain Text Document"),
        clicked(ctx, 2, "mb3-rich-text", "Rich Text Document"),
        clicked(ctx, 2, "mb3-other-formats", "Other Formats"),
    };
    const c3_file = [_]model.MenuItemSpec{
        .{ .text = "New", .kind = .submenu, .children = &c3_new_children },
        clicked(ctx, 2, "mb3-open", "Open"),
        clicked(ctx, 2, "mb3-save", "Save"),
        .{ .text = "", .kind = .separator },
        clicked(ctx, 2, "mb3-exit", "Exit"),
    };
    const c3_edit = [_]model.MenuItemSpec{
        clicked(ctx, 2, "mb3-undo", "Undo"),
        clicked(ctx, 2, "mb3-cut", "Cut"),
        clicked(ctx, 2, "mb3-copy", "Copy"),
        clicked(ctx, 2, "mb3-paste", "Paste"),
    };
    const c3_view = [_]model.MenuItemSpec{
        clicked(ctx, 2, "mb3-output", "Output"),
        .{ .text = "", .kind = .separator },
        .{ .text = "Landscape", .kind = .radio, .group_name = "OrientationGroup", .click = ctx.bindAuto(.{ .mb_pick = .{ .card = 2, .label = "Landscape" } }) },
        .{ .text = "Portrait", .kind = .radio, .group_name = "OrientationGroup", .is_checked = true, .click = ctx.bindAuto(.{ .mb_pick = .{ .card = 2, .label = "Portrait" } }) },
        .{ .text = "", .kind = .separator },
        .{ .text = "Small icons", .kind = .radio, .group_name = "SizeGroup", .click = ctx.bindAuto(.{ .mb_pick = .{ .card = 2, .label = "Small icons" } }) },
        .{ .text = "Medium icons", .kind = .radio, .group_name = "SizeGroup", .is_checked = true, .click = ctx.bindAuto(.{ .mb_pick = .{ .card = 2, .label = "Medium icons" } }) },
        .{ .text = "Large icons", .kind = .radio, .group_name = "SizeGroup", .click = ctx.bindAuto(.{ .mb_pick = .{ .card = 2, .label = "Large icons" } }) },
    };
    const c3_help = [_]model.MenuItemSpec{clicked(ctx, 2, "mb3-about", "About")};
    const c3_menus = [_]model.MenuItemSpec{
        .{ .text = "File", .children = &c3_file },
        .{ .text = "Edit", .children = &c3_edit },
        .{ .text = "View", .children = &c3_view },
        .{ .text = "Help", .children = &c3_help },
    };
    const example3 = ctx.vstack(0, &.{
        clickOutput(st, 2, ctx),
        ctx.menuBarWith(.{ .items = &c3_menus }),
    });

    const cards = a.alloc(View, 3) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_simple, "header"),
        .example = example1,
        .source = sample_def.section(source_simple, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[1] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_accelerators, "header"),
        .example = example2,
        .source = sample_def.section(source_accelerators, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[2] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_submenus, "header"),
        .example = example3,
        .source = sample_def.section(source_submenus, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    return model.pageAs(Msg, ctx, s, "MenuBar", "The Menubar simplifies the creation of basic applications by providing a set of menus at the top of the app or window.", cards, wrap);
}
