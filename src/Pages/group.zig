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

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    _ = st;
    const s = p.g;
    const a = ctx.arena.allocator();
    const route = s.nav.current();
    const page_tags = nav_data.data().page_tags;
    const tag = if (route < page_tags.len) page_tags[route] else "";
    const group = nav_data.groupByTag(a, tag) orelse
        return model.pageAs(Msg, ctx, s, "Group", "Unknown group.", &.{}, wrap);

    const tags = a.alloc([]const u8, group.items.len) catch
        return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    for (group.items, 0..) |it, i| tags[i] = it.tag;
    const grid = home.sampleGridViewAs(Msg, ctx, s, tags, "group-grid");

    return model.pageAs(Msg, ctx, s, group.label, "", &.{
        grid,
    }, wrap);
}
