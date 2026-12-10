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
    abs_click,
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
        .abs_click => {},
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

const src = @embedFile("AppBarSeparatorSrc.txt");

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    _ = st;
    const a = ctx.arena.allocator();
    const s = p.g;

    const specs = a.alloc(model.MenuItemSpec, 6) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    specs[0] = .{
        .text = "Attach Camera",
        .glyph = "\u{E12D}",
        .click = ctx.bindAuto(.abs_click),
    };
    specs[1] = .{ .text = "", .kind = .separator };
    specs[2] = .{
        .text = "Like",
        .glyph = "\u{E19F}",
        .click = ctx.bindAuto(.abs_click),
    };
    specs[3] = .{
        .text = "Dislike",
        .glyph = "\u{E19E}",
        .click = ctx.bindAuto(.abs_click),
    };
    specs[4] = .{ .text = "", .kind = .separator };
    specs[5] = .{
        .text = "Orientation",
        .glyph = "\u{E14F}",
        .click = ctx.bindAuto(.abs_click),
    };

    const bar = ctx.commandBar(.{
        .items = specs,
        .is_dynamic_overflow_enabled = true,
        .overflow_button_visibility = .visible,
    }).styled(.{ .width = 420 });

    const example = ctx.scrollViewerFull(bar, .{
        .scroll_horizontal_bar = .hidden,
        .scroll_vertical_bar = .hidden,
    });

    const cards = a.alloc(View, 1) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src, "header"),
        .example = example,
        .source = sample_def.section(src, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    return model.pageAs(Msg, ctx, s, "AppBarSeparator", "An AppBarSeparator creates a vertical line to visually separate groups of commands in a app bar. It has a compact state with reduced padding to match the compact state of the AppBarButton and AppBarToggleButton controls.", cards, wrap);
}
