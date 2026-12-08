const zw = @import("zig_winui_reactor");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;
const sample_def = @import("../../sample_def.zig");

pub const State = struct {
    send: *const fn (model.Msg) void,
    checked: bool = false,
    enabled: bool = true,
};

pub const Msg = union(enum) {
    checked_set: bool,
    enabled_toggle,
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
        .checked_set => |v| st.checked = v,
        .enabled_toggle => st.enabled = !st.enabled,
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

const source = @embedFile("ToggleButtonSource.txt");

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const s = p.g;
    var toggle = ctx.toggleButton(ctx.text("ToggleButton"), .{ .is_checked = st.checked, .is_three_state = false });
    toggle = ctx.withEvents(toggle, &.{
        .{ .event = .checked, .action = ctx.bindAuto(.{ .checked_set = true }) },
        .{ .event = .unchecked, .action = ctx.bindAuto(.{ .checked_set = false }) },
    });
    const example = ctx.hstack(8, &.{
        toggle.styled(.{ .v_align = .top, .is_enabled = st.enabled }),
    }).styled(.{ .v_align = .top });

    const output = ctx.text(if (st.checked) "On" else "Off").styled(model.body_style);

    const disable = ctx.checkBox(
        "Disable ToggleButton",
        .enabled_toggle,
        .enabled_toggle,
    ).styled(.{ .is_checked = if (st.enabled) .unchecked else .checked });

    const cards = ctx.arena.allocator().alloc(View, 1) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source, "header"),
        .example = example,
        .output = output,
        .options = disable,
        .source = sample_def.section(source, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    return model.pageAs(Msg, ctx, s, "ToggleButton", "", cards, wrap);
}
