const zw = @import("zig_winui_reactor");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;
const sample_def = @import("../../sample_def.zig");

const source_simple = @embedFile("ToggleSwitchSimple.txt");
const source_custom = @embedFile("ToggleSwitchCustom.txt");

pub const State = struct {
    send: *const fn (model.Msg) void,
    toggled_1: bool = false,
    toggled_2: bool = true,
};

pub const Msg = union(enum) {
    toggled_1: bool,
    toggled_2: bool,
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
        .toggled_1 => |v| st.toggled_1 = v,
        .toggled_2 => |v| st.toggled_2 = v,
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

fn toggled1Payload(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .toggled_1 = model.read.isOnOf(sender) orelse false };
}

fn toggled2Payload(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .toggled_2 = model.read.isOnOf(sender) orelse false };
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const s = p.g;
    const cards = ctx.arena.allocator().alloc(View, 2) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);

    const simple = ctx.toggleSwitchPayload(ctx.payloadClick("ts1", toggled1Payload)).styled(.{
        .is_on = st.toggled_1,
    });
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_simple, "header"),
        .example = simple,
        .source = sample_def.section(source_simple, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    const custom = ctx.toggleSwitchWithPayload(ctx.payloadClick("ts2", toggled2Payload), .{
        .header = "Toggle work",
        .on_content = "Working",
        .off_content = "Do work",
    }).styled(.{ .is_on = st.toggled_2 });
    const ring = ctx.progressRing(.{}).styled(.{ .width = 32, .is_active = st.toggled_2 });
    const custom_row = ctx.hstack(8, &.{ custom, ring });
    cards[1] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_custom, "header"),
        .example = custom_row,
        .source = sample_def.section(source_custom, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    return model.pageAs(Msg, ctx, s, "ToggleSwitch", "", cards, wrap);
}
