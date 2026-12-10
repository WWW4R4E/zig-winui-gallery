const std = @import("std");

const zw = @import("zig_winui_reactor");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;
const sample_def = @import("../../sample_def.zig");

const SwipeItem = zw.ui.ir.SwipeItemSpec;
const SwipeItems = zw.ui.ir.SwipeItemsSpec;
const Gradient = zw.ui.ir.GradientSpec;
const Stop = zw.ui.ir.GradientStopSpec;

pub const State = struct {
    send: *const fn (model.Msg) void,
    accepted: bool = false,
    flagged: bool = false,
    archived: bool = false,
    rows: []const []const u8 = &.{ "Swipe Item 1", "Swipe Item 2", "Swipe Item 3", "Swipe Item 4" },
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
const icon_reply_all = "\u{E8C2}";
const icon_read = "\u{E8C3}";

const white_stops = [_]Stop{
    .{ .color = 0xFFFFFFFF, .offset = 0 },
    .{ .color = 0xFFFFFFFF, .offset = 1 },
};
const white_solid = Gradient{ .stops = &white_stops };

const reply_all_stops = [_]Stop{
    .{ .color = 0xFF3E6FA7, .offset = 0 },
    .{ .color = 0xFF3E6FA7, .offset = 1 },
};
const reply_all_solid = Gradient{ .stops = &reply_all_stops };

const open_stops = [_]Stop{
    .{ .color = 0xFFFF9501, .offset = 0 },
    .{ .color = 0xFFFF9501, .offset = 1 },
};
const open_solid = Gradient{ .stops = &open_stops };

const delete_stops = [_]Stop{
    .{ .color = 0xFFF4B183, .offset = 0 },
    .{ .color = 0xFFF4B183, .offset = 1 },
};
const delete_solid = Gradient{ .stops = &delete_stops };

const purple_stops = [_]Stop{
    .{ .color = 0xFF8990F9, .offset = 0 },
    .{ .color = 0xFF5B66FB, .offset = 0.5 },
    .{ .color = 0xFF5C1DF4, .offset = 1 },
};
const purple_gradient = Gradient{
    .start_point = .{ 0, 0.5 },
    .end_point = .{ 1, 0.5 },
    .stops = &purple_stops,
};

const RowCellsCtx = struct {
    events: []const []const zw.ui.view.View.GeneratedEvent = &.{},
    clicks: [16]model.Click = undefined,
    event_buf: [16][1]zw.ui.view.View.GeneratedEvent = undefined,
    event_slices: [16][]const zw.ui.view.View.GeneratedEvent = undefined,
};

fn rowCell(raw: *anyopaque, index: i32, row: []const u8, arena: std.mem.Allocator) anyerror!View {
    const c: *const RowCellsCtx = @ptrCast(@alignCast(raw));

    const content = zw.ui.factories.text(try arena.dupe(u8, row)).styled(.{
        .font_size = 24,
        .margin = .{ 12, 12, 12, 12 },
        .h_align = .stretch,
        .v_align = .center,
    });
    const content_ptr = try arena.create(View);
    content_ptr.* = content;
    const child = try arena.create(zw.ui.view.GeneratedChild);
    child.* = .{ .slot = 0, .view = content_ptr };

    const left_items = try arena.alloc(SwipeItem, 2);
    left_items[0] = .{
        .text = "Reply All",
        .icon = .{ .kind = .font, .value = icon_reply_all },
        .background = reply_all_solid,
        .foreground = white_solid,
    };
    left_items[1] = .{
        .text = "Open",
        .icon = .{ .kind = .font, .value = icon_read },
        .background = open_solid,
        .foreground = white_solid,
    };
    const right_items = try arena.alloc(SwipeItem, 1);
    right_items[0] = .{
        .text = "Delete",
        .icon = .{ .kind = .font, .value = icon_delete },
        .background = delete_solid,
        .invoked = if (index >= 0 and index < c.events.len)
            zw.ui.view.toHandlerRef(c.events[@intCast(index)][0].action.?)
        else
            null,
    };

    const props = try arena.alloc(zw.ui.ir.GeneratedProp, 2);
    props[0] = .{ .slot = 0, .value = .{ .swipe_items = .{ .mode = 0, .items = left_items } } };
    props[1] = .{ .slot = 1, .value = .{ .swipe_items = .{ .mode = 1, .items = right_items } } };

    const swipe: View = .{ .generated = .{
        .descriptor = zw.ui.generated_controls.Desc.swipe_control,
        .props = props,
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

fn swipeTile(ctx: anytype, content: View, width: f64, cfg: zw.ui.component.ViewCtx(Msg).SwipeControlItemsConfig) View {
    return ctx.border(ctx.swipeControlWithItems(content, cfg).styled(.{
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
    const accept_items = a.alloc(SwipeItem, 2) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    accept_items[0] = .{
        .text = "Accept",
        .icon = .{ .kind = .font, .value = icon_accept },
        .invoked = zw.ui.view.toHandlerRef(ctx.click(.accept).action.?),
    };
    accept_items[1] = .{
        .text = "Flag",
        .icon = .{ .kind = .font, .value = icon_flag },
        .invoked = zw.ui.view.toHandlerRef(ctx.click(.flag).action.?),
    };
    const reveal_example = swipeTile(ctx, centeredText(reveal_text, ctx), 500, .{
        .left = .{ .mode = 0, .items = accept_items },
    });

    const execute_text = if (st.archived) "Archived - Swipe Left" else "Swipe Left";
    const archive_items = a.alloc(SwipeItem, 1) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    archive_items[0] = .{
        .text = "Archive",
        .behavior = 1,
        .icon = .{ .kind = .font, .value = icon_archive },
        .invoked = zw.ui.view.toHandlerRef(ctx.click(.archive).action.?),
    };
    const execute_example = swipeTile(ctx, centeredText(execute_text, ctx), 500, .{
        .right = .{ .mode = 1, .items = archive_items },
    });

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

    const lock_items = a.alloc(SwipeItem, 1) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    lock_items[0] = .{
        .text = "Lock",
        .behavior = 1,
        .icon = .{ .kind = .font, .value = icon_lock },
        .background = purple_gradient,
    };
    const lock_example = swipeTile(ctx, centeredText("Swipe Left", ctx), 500, .{
        .right = .{ .mode = 1, .items = lock_items },
    });

    const coffee_items = a.alloc(SwipeItem, 1) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    coffee_items[0] = .{
        .text = "Coffee",
        .icon = .{ .kind = .bitmap, .value = "ms-appx:///Assets/SampleMedia/CoffeeCup.png" },
    };
    const icons_example = swipeTile(ctx, centeredText("Swipe Right", ctx), 500, .{
        .left = .{ .mode = 0, .items = coffee_items },
    });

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
