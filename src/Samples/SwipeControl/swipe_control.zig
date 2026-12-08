const std = @import("std");

const zw = @import("zig_winui_reactor");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;
const sample_def = @import("../../sample_def.zig");

pub const State = struct {
    send: *const fn (model.Msg) void,
    accepted: bool = false,
    flagged: bool = false,
    archived: bool = false,
    rows: []const []const u8 = &.{ "Reply all", "Open", "Flag", "Delete" },
    cells: *RowCellsCtx,
};

pub const Msg = union(enum) {
    accept,
    flag,
    archive,
    delete_row: usize,
    root: model.Msg,
};

fn wrap(m: model.Msg) Msg {
    return .{ .root = m };
}

pub fn create(p: Props, _: *anyopaque) !State {
    const cells = try std.heap.page_allocator.create(RowCellsCtx);
    cells.* = .{};
    return .{ .send = p.send, .cells = cells };
}

pub fn update(st: *State, m: Msg, _: *anyopaque) void {
    switch (m) {
        .accept => st.accepted = !st.accepted,
        .flag => st.flagged = !st.flagged,
        .archive => st.archived = !st.archived,
        .delete_row => |i| {
            if (i < st.rows.len) {
                var list = std.ArrayListUnmanaged([]const u8).empty;
                for (st.rows, 0..) |r, j| if (j != i) list.append(std.heap.page_allocator, r) catch {};
                st.rows = list.items;
            }
        },
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

const source_reveal = @embedFile("SwipeControlReveal.txt");

const source_execute = @embedFile("SwipeControlExecute.txt");

const source_listview = @embedFile("SwipeControlListview.txt");

const source_gradient = @embedFile("SwipeControlGradient.txt");

const source_icons = @embedFile("SwipeControlIcons.txt");

const icon_accept = "\u{E8FB}";
const icon_flag = "\u{E7C1}";
const icon_archive = "\u{E7B8}";
const icon_delete = "\u{E74D}";
const icon_lock = "\u{E72E}";

const RowCellsCtx = struct {
    events: []const []const zw.ui.view.View.GeneratedEvent = &.{},
    clicks: [16]model.Click = undefined,
    event_buf: [16][1]zw.ui.view.View.GeneratedEvent = undefined,
    event_slices: [16][]const zw.ui.view.View.GeneratedEvent = undefined,
};
const g_delete_props = [_]zw.ui.ir.GeneratedProp{
    .{
        .slot = zw.ui.generated_controls.Prop.app_bar_button.label,
        .value = .{ .text = "Delete" },
    },
    .{
        .slot = zw.ui.component.ViewCtx(Msg).icon_prop_slot,
        .value = .{ .icon_element = .{ .kind = .font, .value = icon_delete } },
    },
};

fn rowCell(raw: *anyopaque, index: i32, row: []const u8, arena: std.mem.Allocator) anyerror!View {
    const c: *const RowCellsCtx = @ptrCast(@alignCast(raw));
    const kids = try arena.alloc(View, 2);

    kids[0] = zw.ui.factories.text(try arena.dupe(u8, row)).styled(.{
        .font_size = 24,
        .margin = .{ 12, 12, 12, 12 },
        .h_align = .stretch,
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
    kids[1] = button.styled(.{
        .grid_column = 1,
        .h_align = .right,
        .v_align = .center,
    });

    const grid = zw.ui.factories.gridTemplate("*", "* auto", kids);
    const grid_ptr = try arena.create(View);
    grid_ptr.* = grid;
    const child = try arena.create(zw.ui.view.GeneratedChild);
    child.* = .{ .slot = 0, .view = grid_ptr };
    const swipe: View = .{ .generated = .{
        .descriptor = zw.ui.generated_controls.Desc.swipe_control,
        .children = @as(*const [1]zw.ui.view.GeneratedChild, child),
    } };
    return swipe.styled(.{
        .height = 68,
        .min_width = 200,
        .border_thickness = .{ 0, 1, 0, 0 },
        .border_brush = .{ .theme = model.Theme.ref("ButtonBackground") },
    });
}

fn centeredText(value: []const u8, ctx: anytype) View {
    return ctx.text(value).styled(.{
        .margin = .{ 12, 12, 12, 12 },
        .h_align = .center,
        .v_align = .center,
    });
}

fn iconText(ctx: anytype, glyph: []const u8, label: []const u8) View {
    return ctx.hstack(6, &.{
        ctx.fontIcon(.{ .glyph = glyph, .font_size = 16 }),
        ctx.text(label).styled(model.body_style),
    });
}

fn swipeTile(ctx: anytype, content: View, width: f64) View {
    return ctx.border(ctx.swipeControl(content, .{}).styled(.{
        .width = width,
        .height = 68,
        .margin = .{ 12, 12, 12, 12 },
        .border_brush = .{ .theme = model.Theme.ref("ButtonBackground") },
        .border_thickness = .{ 1, 1, 1, 1 },
    }), .{});
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();
    const s = p.g;

    const reveal_text = if (st.accepted and !st.flagged)
        "Swipe Right - Accepted"
    else if (st.accepted and st.flagged)
        "Swipe Right - Accepted & Flagged"
    else if (!st.accepted and st.flagged)
        "Swipe Right - Flagged"
    else
        "Swipe Right";
    const accept_label = if (st.accepted) "Cancel" else "Accept";
    const flag_label = if (st.flagged) "Unmark" else "Flag";
    const reveal_example = ctx.border(ctx.vstack(8, &.{
        swipeTile(ctx, centeredText(reveal_text, ctx), 500),
        ctx.hstack(8, &.{
            ctx.buttonWith(iconText(ctx, icon_accept, accept_label), .accept),
            ctx.buttonWith(iconText(ctx, icon_flag, flag_label), .flag),
        }).styled(.{ .h_align = .center }),
    }), .{});

    const execute_text = if (st.archived) "Archived - Swipe Left" else "Swipe Left";
    const execute_example = ctx.border(ctx.vstack(8, &.{
        swipeTile(ctx, centeredText(execute_text, ctx), 500),
        ctx.buttonWith(iconText(ctx, icon_archive, "Archive"), .archive).styled(.{ .h_align = .center }),
    }), .{});

    const live_rows = @min(st.rows.len, st.cells.clicks.len);
    for (0..live_rows) |i| {
        st.cells.clicks[i] = ctx.click(.{ .delete_row = i });
        st.cells.event_buf[i][0] = .{ .event = .click, .action = st.cells.clicks[i].action };
        st.cells.event_slices[i] = &st.cells.event_buf[i];
    }
    st.cells.events = st.cells.event_slices[0..live_rows];
    const list_example = ctx.listViewWithCells(st.rows, .{
        .ctx = st.cells,
        .build = rowCell,
    }, 1, null).styled(.{
        .width = 400,
        .height = 300,
        .margin = .{ 12, 12, 12, 12 },
    });

    const lock_example = ctx.border(ctx.vstack(8, &.{
        swipeTile(ctx, centeredText("Swipe Left", ctx), 500),
        ctx.buttonWith(iconText(ctx, icon_lock, "Lock"), null).styled(.{
            .background = .{ .solid = 0xFF5B66FB },
            .h_align = .center,
        }),
    }), .{});

    const coffee_content = ctx.hstack(6, &.{
        ctx.bitmapIcon(.{ .uri_source = "ms-appx:///Assets/SampleMedia/CoffeeCup.png", .show_as_monochrome = null }).styled(.{ .width = 20, .height = 20 }),
        ctx.text("Coffee").styled(model.body_style),
    });
    const icons_example = ctx.border(ctx.vstack(8, &.{
        swipeTile(ctx, centeredText("Swipe Right", ctx), 500),
        ctx.buttonWith(coffee_content, null).styled(.{ .h_align = .center }),
    }), .{});

    const cards = a.alloc(View, 5) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_reveal, "header"),
        .example = reveal_example,
        .source = sample_def.section(source_reveal, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[1] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_execute, "header"),
        .example = execute_example,
        .source = sample_def.section(source_execute, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[2] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_listview, "header"),
        .example = list_example,
        .source = sample_def.section(source_listview, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[3] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_gradient, "header"),
        .example = lock_example,
        .source = sample_def.section(source_gradient, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[4] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_icons, "header"),
        .example = icons_example,
        .source = sample_def.section(source_icons, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    return model.pageAs(Msg, ctx, s, "SwipeControl", "", cards, wrap);
}
