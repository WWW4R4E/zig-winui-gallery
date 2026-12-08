const zw = @import("zig_winui_reactor");

const model = @import("../model.zig");
const View = model.View;
pub const Props = @import("../page_components.zig").Props;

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
    return model.pageAs(Msg, ctx, p.g, "", "", &.{}, wrap);
}
