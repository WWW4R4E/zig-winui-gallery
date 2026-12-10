const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;

pub const State = struct {
    send: *const fn (model.Msg) void,
    enabled: bool = true,
    clicks: u32 = 0,
};

pub const Msg = union(enum) {
    enabled_toggle,
    click,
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
        .enabled_toggle => st.enabled = !st.enabled,
        .click => st.clicks += 1,
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

const source = @embedFile("RepeatButtonSource.txt");

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const s = p.g;

    var repeat = ctx.repeatButton(ctx.text("Click and hold"), .{ .delay = 250, .interval = 50 });
    repeat = ctx.withEvents(repeat, &.{
        .{ .event = .click, .action = ctx.bindAuto(.click) },
    });

    const example = ctx.hstack(8, &.{
        repeat.styled(.{ .is_enabled = st.enabled }),
        ctx.text(if (st.clicks != 0)
            ctx.fmt("Number of clicks: {d}", .{st.clicks})
        else
            "").styled(.{ .v_align = .center }),
    });

    const disable = ctx.checkBox(
        "Disable RepeatButton",
        .enabled_toggle,
        .enabled_toggle,
    ).styled(.{ .is_checked = if (st.enabled) .unchecked else .checked });

    const cards = ctx.arena.allocator().alloc(View, 1) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source, "header"),
        .example = example,
        .options = disable,
        .source = sample_def.section(source, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    return model.pageAs(Msg, ctx, s, "RepeatButton", "A button that raises its Click event repeatedly from the time it's pressed until it's released.", cards, wrap);
}
