const std = @import("std");

const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;

const items = [_]struct { header: []const u8, content: []const u8 }{
    .{ .header = "All", .content = "all emails go here." },
    .{ .header = "Unread", .content = "unread emails go here." },
    .{ .header = "Flagged", .content = "flagged emails go here." },
    .{ .header = "Urgent", .content = "urgent emails go here." },
};

var body_ctx: u8 = 0;

fn bodyCell(_: *anyopaque, _: i32, header: []const u8, arena: std.mem.Allocator) anyerror!View {
    for (items) |it| {
        if (std.mem.eql(u8, header, it.header)) {
            return zw.ui.factories.text(try arena.dupe(u8, it.content));
        }
    }
    return zw.ui.factories.text(try arena.dupe(u8, header));
}

pub const State = struct {
    send: *const fn (model.Msg) void,
};

pub const Msg = union(enum) {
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
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

const source_xaml = @embedFile("PivotXaml.txt");

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    _ = st;
    const a = ctx.arena.allocator();

    const s = p.g;

    const tabs = [_]zw.ui.view.NavItemSpec{
        .{ .header = "All", .key = "all", .content = .{ .ctx = &body_ctx, .build = bodyCell } },
        .{ .header = "Unread", .key = "unread", .content = .{ .ctx = &body_ctx, .build = bodyCell } },
        .{ .header = "Flagged", .key = "flagged", .content = .{ .ctx = &body_ctx, .build = bodyCell } },
        .{ .header = "Urgent", .key = "urgent", .content = .{ .ctx = &body_ctx, .build = bodyCell } },
    };
    const pivot = ctx.pivotWithTabs(.{
        .title = "EMAIL",
        .min_height = 400,
    }, &tabs);

    const card = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_xaml, "header"),
        .example = pivot,
        .source = sample_def.section(source_xaml, "xaml"),
        .source_open = s.source_open,
    }, wrap).styled(.{ .margin = .{ 0, 0, 24, 0 } });

    const cards = a.alloc(View, 1) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = card;

    return model.pageAs(Msg, ctx, s, "Pivot", "Presents information from different sources in a tabbed view.", cards, wrap);
}
