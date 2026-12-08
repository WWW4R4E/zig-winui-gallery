const std = @import("std");

const zw = @import("zig_winui_reactor");

const model = @import("../model.zig");
const View = model.View;
const nav_data = @import("../nav_data.zig");
pub const Props = @import("../page_components.zig").Props;
const home = @import("home.zig");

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

pub fn view(_: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();
    const s = p.g;
    var items = std.ArrayListUnmanaged(nav_data.Item).empty;
    for (nav_data.data().normal) |g| {
        items.appendSlice(a, g.items) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    }
    std.mem.sort(nav_data.Item, items.items, {}, struct {
        fn less(_: void, x: nav_data.Item, y: nav_data.Item) bool {
            return std.mem.order(u8, x.label, y.label) == .lt;
        }
    }.less);

    const tags = a.alloc([]const u8, items.items.len) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    for (items.items, 0..) |it, i| tags[i] = it.tag;
    const grid = home.sampleGridViewAs(Msg, ctx, s, tags, "all-grid");

    return model.pageAs(Msg, ctx, s, "All", "", &.{
        grid,
    }, wrap);
}
