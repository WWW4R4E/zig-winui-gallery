const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;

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

const source = @embedFile("RelativePanelSource.txt");

pub fn view(_: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();
    const s = p.g;

    const content = ctx.relativePanel(&.{
        ctx.rectangle(.{}).styled(.{
            .fill = .{ .solid = 0xFFFF0000 },
            .width = 50,
            .height = 50,
        }).named("Rectangle1"),
        ctx.rectangle(.{}).styled(.{
            .fill = .{ .solid = 0xFF0000FF },
            .width = 50,
            .height = 50,
            .margin = .{ 8, 0, 0, 0 },
        }).named("Rectangle2").rightOf("Rectangle1"),
        ctx.rectangle(.{}).styled(.{
            .fill = .{ .solid = 0xFF008000 },
            .width = 50,
            .height = 50,
        }).named("Rectangle3").alignRightWithPanel(true),
        ctx.rectangle(.{}).styled(.{
            .fill = .{ .solid = 0xFFFFFF00 },
            .width = 50,
            .height = 50,
            .margin = .{ 0, 8, 0, 0 },
        }).named("Rectangle4").below("Rectangle3").alignHorizontalCenterWith("Rectangle3"),
    }, .{}).styled(.{ .width = 300, .v_align = .top });

    const cards = a.alloc(View, 1) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source, "header"),
        .example = content,
        .source = sample_def.section(source, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    return model.pageAs(Msg, ctx, s, "RelativePanel", "Use a RelativePanel to layout elements by defining the relationships between elements and in relation to the panel.", cards, wrap);
}
