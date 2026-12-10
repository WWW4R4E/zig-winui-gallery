const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
const nav_data = @import("../../nav_data.zig");
pub const Props = @import("../../page_components.zig").Props;

pub const State = struct {
    send: *const fn (model.Msg) void,
    enabled: bool = true,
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
        .click => {},
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

const source_navigate = @embedFile("HyperlinkButtonNavigate.txt");
const source_click = @embedFile("HyperlinkButtonClick.txt");

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const s = p.g;

    var navigate = ctx.hyperlinkButton(ctx.text("Microsoft home page"), .{ .uri = "https://www.microsoft.com" });
    navigate = ctx.withEvents(navigate, &.{
        .{ .event = .click, .action = ctx.bindAuto(.click) },
    });
    const nav_example = navigate.styled(.{ .is_enabled = st.enabled });

    const disable = ctx.checkBox(
        "Disable hyperlink button",
        .enabled_toggle,
        .enabled_toggle,
    ).styled(.{ .is_checked = if (st.enabled) .unchecked else .checked });

    const toggle_index: u8 = nav_data.indexOfTag("toggle_button") orelse 0;
    var click_link = ctx.hyperlinkButton(ctx.text("Go to ToggleButton"), .{});
    click_link = ctx.withEvents(click_link, &.{
        .{ .event = .click, .action = ctx.bindAuto(wrap(.{ .navigate = toggle_index })) },
    });

    const cards = ctx.arena.allocator().alloc(View, 2) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_navigate, "header"),
        .example = nav_example,
        .options = disable,
        .source = sample_def.section(source_navigate, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[1] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_click, "header"),
        .example = click_link.styled(.{ .h_align = .left }),
        .source = sample_def.section(source_click, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    return model.pageAs(Msg, ctx, s, "HyperlinkButton", "A button that appears as hyperlink text, and can navigate to a URI or handle a Click event.", cards, wrap);
}
