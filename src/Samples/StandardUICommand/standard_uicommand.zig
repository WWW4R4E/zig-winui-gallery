const std = @import("std");

const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;

pub const State = struct {
    send: *const fn (model.Msg) void,
    rows: []const []const u8 = &.{
        "List item 0", "List item 1", "List item 2", "List item 3",
        "List item 4", "List item 5", "List item 6", "List item 7",
        "List item 8", "List item 9", "List item 10", "List item 11",
        "List item 12", "List item 13", "List item 14",
    },
    cells: *RowCellsCtx,
    selected: i32 = -1,
};

pub const Msg = union(enum) {
    mb_click,
    su_delete: usize,
    su_selected: i32,
    su_delete_selected,
    root: model.Msg,
};

fn wrap(m: model.Msg) Msg {
    return .{ .root = m };
}

fn makeSelected(index: i32) Msg {
    return .{ .su_selected = index };
}

pub fn create(p: Props, _: *anyopaque) !State {
    const cells = try std.heap.page_allocator.create(RowCellsCtx);
    cells.* = .{};
    return .{ .send = p.send, .cells = cells };
}

fn deleteRow(st: *State, i: usize) void {
    if (i >= st.rows.len) return;
    var list = std.ArrayListUnmanaged([]const u8).empty;
    for (st.rows, 0..) |r, j| if (j != i) list.append(std.heap.page_allocator, r) catch {};
    st.rows = list.items;
    if (st.selected >= @as(i32, @intCast(st.rows.len))) st.selected = -1;
}

pub fn update(st: *State, m: Msg, _: *anyopaque) void {
    switch (m) {
        .mb_click => {},
        .su_delete => |i| deleteRow(st, i),
        .su_selected => |i| st.selected = i,
        .su_delete_selected => {
            if (st.selected >= 0) deleteRow(st, @intCast(st.selected));
            st.selected = -1;
        },
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

const source = @embedFile("StandardUICommandSource.txt");

const prose = "StandardUICommand allows the sharing of the UX associated with a command. " ++
    "In this instance we are using a StandardUICommand to quickly place " ++
    "the delete command in multiple controls. The StandardUICommand contains the icon, label, " ++
    "keyboard shortcut, and a description.";

const RowCellsCtx = struct {
    clicks: []const model.Click = &.{},
    events: []const []const zw.ui.view.View.GeneratedEvent = &.{},
    click_buf: [32]model.Click = undefined,
    event_buf: [32][1]zw.ui.view.View.GeneratedEvent = undefined,
    event_slices: [32][]const zw.ui.view.View.GeneratedEvent = undefined,
};

const delete_glyph = "\u{E74D}";
const g_delete_props = [_]zw.ui.ir.GeneratedProp{
    .{
        .slot = zw.ui.generated_controls.Prop.app_bar_button.label,
        .value = .{ .text = "Delete" },
    },
    .{
        .slot = zw.ui.component.ViewCtx(Msg).icon_prop_slot,
        .value = .{ .icon_element = .{ .kind = .symbol, .value = "Delete" } },
    },
};

fn rowCell(raw: *anyopaque, index: i32, row: []const u8, arena: std.mem.Allocator) anyerror!View {
    const c: *const RowCellsCtx = @ptrCast(@alignCast(raw));
    const kids = try arena.alloc(View, 2);
    kids[0] = zw.ui.factories.text(try arena.dupe(u8, row)).styled(.{
        .font_size = 18,
        .margin = .{ 10, 10, 10, 10 },
        .h_align = .left,
        .v_align = .center,
        .grid_column = 0,
    });

    var button: View = .{ .generated = .{
        .descriptor = zw.ui.generated_controls.Desc.app_bar_button,
        .props = &g_delete_props,
    } };
    if (index >= 0 and index < c.events.len) {
        button.generated.events = c.events[@intCast(index)];
    }
    kids[1] = button.styled(.{ .grid_column = 1, .h_align = .right, .v_align = .center });

    const grid = zw.ui.factories.gridTemplate("*", "* auto", kids);
    const grid_ptr = try arena.create(View);
    grid_ptr.* = grid;
    const child = try arena.create(zw.ui.view.GeneratedChild);
    child.* = .{ .slot = 0, .view = grid_ptr };
    const swipe: View = .{ .generated = .{
        .descriptor = zw.ui.generated_controls.Desc.swipe_control,
        .children = @as(*const [1]zw.ui.view.GeneratedChild, child),
    } };

    const flyout_items = try arena.alloc(zw.ui.ir.MenuItemSpec, 1);
    flyout_items[0] = .{
        .text = "Delete",
        .glyph = delete_glyph,
        .accelerators = &.{zw.ui.ir.accelerator(46, 0)},
        .click = if (index >= 0 and index < c.events.len)
            zw.ui.view.toHandlerRef(c.events[@intCast(index)][0].action.?)
        else
            null,
    };

    return swipe.styled(.{
        .height = 60,
        .border_thickness = .{ 0, 0, 0, 0 },
    }).withContextFlyout(flyout_items);
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();

    const s = p.g;

    const file_items = a.alloc(model.MenuItemSpec, 4) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    file_items[0] = .{ .text = "New", .click = ctx.bindAuto(.mb_click) };
    file_items[1] = .{ .text = "Open...", .click = ctx.bindAuto(.mb_click) };
    file_items[2] = .{ .text = "Save", .click = ctx.bindAuto(.mb_click) };
    file_items[3] = .{ .text = "Exit", .click = ctx.bindAuto(.mb_click) };
    const edit_items = a.alloc(model.MenuItemSpec, 1) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    edit_items[0] = .{ .text = "Delete", .glyph = delete_glyph, .accelerators = &.{zw.ui.ir.accelerator(46, 0)}, .click = ctx.bindAuto(.su_delete_selected) };
    const help_items = a.alloc(model.MenuItemSpec, 1) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    help_items[0] = .{ .text = "About", .click = ctx.bindAuto(.mb_click) };

    const menus = [_]model.MenuItemSpec{
        .{ .text = "File", .children = file_items },
        .{ .text = "Edit", .children = edit_items },
        .{ .text = "Help", .children = help_items },
    };
    const menu = ctx.menuBarWith(.{ .items = &menus }).styled(.{ .h_align = .left });

    const live_rows = @min(st.rows.len, st.cells.click_buf.len);
    for (0..live_rows) |i| {
        st.cells.click_buf[i] = ctx.click(.{ .su_delete = i });
        st.cells.event_buf[i][0] = .{ .event = .click, .action = st.cells.click_buf[i].action };
        st.cells.event_slices[i] = &st.cells.event_buf[i];
    }
    st.cells.clicks = st.cells.click_buf[0..live_rows];
    st.cells.events = st.cells.event_slices[0..live_rows];
    const list = ctx.listViewWithCells(st.rows, .{
        .ctx = st.cells,
        .build = rowCell,
    }, 1, ctx.selectionChanged("su-selection", makeSelected).action).styled(.{
        .height = 500,
        .h_align = .stretch,
    });

    const example = ctx.vstack(0, &.{
        ctx.text(prose).styled(.{
            .margin = .{ 0, 0, 0, 12 },
            .text_wrapping = .wrap,
            .h_align = .left,
        }),
        menu,
        list,
    });

    const cards = a.alloc(View, 1) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source, "header"),
        .example = example,
        .source = sample_def.section(source, "xaml"),
        .source_open = s.source_open,
        .horizontal_content_alignment = .stretch,
    }, wrap);

    return model.pageAs(Msg, ctx, s, "StandardUICommand", "StandardUICommands are a set of built-in XamlUICommands represeting commonly used commands. Including the look and feel of a given command, which can be reused across your app, and which is understood natively by the standard XAML controls. E.g. Save, Open, Copy, Paste, etc.", cards, wrap);
}
