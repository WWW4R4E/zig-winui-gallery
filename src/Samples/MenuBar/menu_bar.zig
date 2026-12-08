const std = @import("std");

const zw = @import("zig_winui_reactor");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;

pub const State = struct {
    send: *const fn (model.Msg) void,
};

pub const Msg = union(enum) {
    mb_pick: []const u8,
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
        .mb_pick => |label| st.send(.{ .mf_pick = label }),
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

const source_simple = @embedFile("MenuBarSimple.txt");

const source_accelerators = @embedFile("MenuBarAccelerators.txt");

const source_submenus = @embedFile("MenuBarSubmenus.txt");

fn clickOutput(s: *const model.State, ctx: anytype) View {
    const text = if (s.mf_pick.len != 0)
        ctx.fmt("You clicked: {s}", .{s.mf_pick})
    else
        "";
    return ctx.text(text).styled(model.body_style);
}

fn clicked(ctx: anytype, key: []const u8, label: []const u8) model.MenuItemSpec {
    _ = key;
    return .{ .text = label, .click = ctx.bindAuto(.{ .mb_pick = label }) };
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    _ = st;
    const a = ctx.arena.allocator();
    const s = p.g;

    const c1_file = [_]model.MenuItemSpec{
        clicked(ctx, "mb1-new", "New"),
        clicked(ctx, "mb1-open", "Open"),
        clicked(ctx, "mb1-save", "Save"),
        clicked(ctx, "mb1-exit", "Exit"),
    };
    const c1_edit = [_]model.MenuItemSpec{
        clicked(ctx, "mb1-undo", "Undo"),
        clicked(ctx, "mb1-cut", "Cut"),
        clicked(ctx, "mb1-copy", "Copy"),
        clicked(ctx, "mb1-paste", "Paste"),
    };
    const c1_help = [_]model.MenuItemSpec{clicked(ctx, "mb1-about", "About")};
    const c1_menus = [_]model.MenuItemSpec{
        .{ .text = "File", .children = &c1_file },
        .{ .text = "Edit", .children = &c1_edit },
        .{ .text = "Help", .children = &c1_help },
    };
    const example1 = ctx.vstack(0, &.{
        clickOutput(s, ctx),
        ctx.menuBarWith(.{ .items = &c1_menus }),
    });

    const c2_file = [_]model.MenuItemSpec{
        .{ .text = "New", .accelerators = &.{zw.ui.ir.accelerator(78, 1)}, .click = ctx.bindAuto(.{ .mb_pick = "New" }) },
        .{ .text = "Open", .accelerators = &.{zw.ui.ir.accelerator(79, 1)}, .click = ctx.bindAuto(.{ .mb_pick = "Open" }) },
        .{ .text = "Save", .accelerators = &.{zw.ui.ir.accelerator(83, 1)}, .click = ctx.bindAuto(.{ .mb_pick = "Save" }) },
        .{ .text = "Exit", .accelerators = &.{zw.ui.ir.accelerator(69, 1)}, .click = ctx.bindAuto(.{ .mb_pick = "Exit" }) },
    };
    const c2_edit = [_]model.MenuItemSpec{
        .{ .text = "Undo", .accelerators = &.{zw.ui.ir.accelerator(90, 1)}, .click = ctx.bindAuto(.{ .mb_pick = "Undo" }) },
        .{ .text = "Cut", .accelerators = &.{zw.ui.ir.accelerator(88, 1)}, .click = ctx.bindAuto(.{ .mb_pick = "Cut" }) },
        .{ .text = "Copy", .accelerators = &.{zw.ui.ir.accelerator(67, 1)}, .click = ctx.bindAuto(.{ .mb_pick = "Copy" }) },
        .{ .text = "Paste", .accelerators = &.{zw.ui.ir.accelerator(86, 1)}, .click = ctx.bindAuto(.{ .mb_pick = "Paste" }) },
    };
    const c2_help = [_]model.MenuItemSpec{
        .{ .text = "About", .accelerators = &.{zw.ui.ir.accelerator(73, 1)}, .click = ctx.bindAuto(.{ .mb_pick = "About" }) },
    };
    const c2_menus = [_]model.MenuItemSpec{
        .{ .text = "File", .children = &c2_file },
        .{ .text = "Edit", .children = &c2_edit },
        .{ .text = "Help", .children = &c2_help },
    };
    const example2 = ctx.vstack(0, &.{
        clickOutput(s, ctx),
        ctx.menuBarWith(.{ .items = &c2_menus }),
    });

    const c3_new_children = [_]model.MenuItemSpec{
        clicked(ctx, "mb3-plain-text", "Plain Text Document"),
        clicked(ctx, "mb3-rich-text", "Rich Text Document"),
        clicked(ctx, "mb3-other-formats", "Other Formats"),
    };
    const c3_file = [_]model.MenuItemSpec{
        .{ .text = "New", .kind = .submenu, .children = &c3_new_children },
        clicked(ctx, "mb3-open", "Open"),
        clicked(ctx, "mb3-save", "Save"),
        .{ .text = "—" },
        clicked(ctx, "mb3-exit", "Exit"),
    };
    const c3_edit = [_]model.MenuItemSpec{
        clicked(ctx, "mb3-undo", "Undo"),
        clicked(ctx, "mb3-cut", "Cut"),
        clicked(ctx, "mb3-copy", "Copy"),
        clicked(ctx, "mb3-paste", "Paste"),
    };
    const c3_view = [_]model.MenuItemSpec{
        clicked(ctx, "mb3-output", "Output"),
        .{ .text = "—" },
        .{ .text = "Landscape", .kind = .radio, .group_name = "OrientationGroup", .click = ctx.bindAuto(.{ .mb_pick = "Landscape" }) },
        .{ .text = "Portrait", .kind = .radio, .group_name = "OrientationGroup", .is_checked = true, .click = ctx.bindAuto(.{ .mb_pick = "Portrait" }) },
        .{ .text = "—" },
        .{ .text = "Small icons", .kind = .radio, .group_name = "SizeGroup", .click = ctx.bindAuto(.{ .mb_pick = "Small icons" }) },
        .{ .text = "Medium icons", .kind = .radio, .group_name = "SizeGroup", .is_checked = true, .click = ctx.bindAuto(.{ .mb_pick = "Medium icons" }) },
        .{ .text = "Large icons", .kind = .radio, .group_name = "SizeGroup", .click = ctx.bindAuto(.{ .mb_pick = "Large icons" }) },
    };
    const c3_help = [_]model.MenuItemSpec{clicked(ctx, "mb3-about", "About")};
    const c3_menus = [_]model.MenuItemSpec{
        .{ .text = "File", .children = &c3_file },
        .{ .text = "Edit", .children = &c3_edit },
        .{ .text = "View", .children = &c3_view },
        .{ .text = "Help", .children = &c3_help },
    };
    const example3 = ctx.vstack(0, &.{
        clickOutput(s, ctx),
        ctx.menuBarWith(.{ .items = &c3_menus }),
    });

    const cards = a.alloc(View, 3) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = "A simple MenuBar",
        .example = example1,
        .source = source_simple,
        .source_open = s.source_open,
    }, wrap);
    cards[1] = ce.renderAs(Msg, ctx, .{
        .header = "MenuBar with keyboard accelerators",
        .example = example2,
        .source = source_accelerators,
        .source_open = s.source_open,
    }, wrap);
    cards[2] = ce.renderAs(Msg, ctx, .{
        .header = "MenuBar with submenus, separators, and radio items",
        .example = example3,
        .source = source_submenus,
        .source_open = s.source_open,
    }, wrap);

    return model.pageAs(Msg, ctx, s, "MenuBar", "The Menubar simplifies the creation of basic applications by providing a set of menus at the top of the app or window.", cards, wrap);
}
