const zw = @import("zig_winui_reactor");
const RefSlot = zw.ui.ir.RefSlot;

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;
const sample_def = @import("../../sample_def.zig");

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

const src_targeted = @embedFile("TeachingTipTargeted.txt");

const src_nontargeted = @embedFile("TeachingTipNontargeted.txt");

const src_hero = @embedFile("TeachingTipHero.txt");

fn tipExample(ctx: anytype, button_key: []const u8, tip: View) View {
    const slot = ctx.useRef(?*RefSlot, button_key, null);
    if (slot.value == null) slot.value = ctx.elementRef();
    const show_button = ctx.button("Show TeachingTip", null);
    return ctx.gridTemplate("*", "*", &.{
        ctx.ref(show_button, slot.value.?).at(0, 0),
        tip.at(0, 0),
    });
}

pub fn view(_: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();

    const s = p.g;

    const tip1 = ctx.teachingTip(ctx.text(""), .empty, .{
        .title = "This is the title",
        .subtitle = "And this is the subtitle",
        .preferred_placement = .bottom,
    });

    const tip2 = ctx.teachingTip(ctx.text(""), .empty, .{
        .title = "This is the title",
        .subtitle = "And this is the subtitle",
        .action_button_content = "Action button",
        .close_button_content = "Close button",
        .is_light_dismiss_enabled = true,
        .preferred_placement = .auto,
        .tail_visibility = .auto,
    });

    const tip3 = ctx.teachingTip(
        ctx.text("Description can go here"),
        ctx.image(ctx.fmt("{s}SampleMedia/sunset.jpg", .{s.assets_base})).styled(.{
            .automation_name = "Sunset",
            .height = 160,
        }),
        .{
            .title = "This is the title",
            .subtitle = "And this is the subtitle",
            .preferred_placement = .bottom,
        },
    );

    const cards = a.alloc(View, 3) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_targeted, "header"),
        .example = tipExample(ctx, "tt-show-1", tip1),
        .source = sample_def.section(src_targeted, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[1] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_nontargeted, "header"),
        .example = tipExample(ctx, "tt-show-2", tip2),
        .source = sample_def.section(src_nontargeted, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[2] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_hero, "header"),
        .example = tipExample(ctx, "tt-show-3", tip3),
        .source = sample_def.section(src_hero, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    return model.pageAs(Msg, ctx, s, "TeachingTip", "", cards, wrap);
}
