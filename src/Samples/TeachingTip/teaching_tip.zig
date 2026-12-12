const zw = @import("zig_winui_reactor");
const RefSlot = zw.ui.ir.RefSlot;

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;
const sample_def = @import("../../sample_def.zig");

pub const State = struct {
    send: *const fn (model.Msg) void,
    tip_open: u8 = 0,
};

pub const Msg = union(enum) {
    root: model.Msg,
    tip_open: u8,
};

fn wrap(m: model.Msg) Msg {
    return .{ .root = m };
}

fn openTip(idx: u8) Msg {
    return .{ .tip_open = idx };
}

pub fn create(p: Props, _: *anyopaque) !State {
    return .{ .send = p.send };
}

pub fn update(st: *State, m: Msg, _: *anyopaque) void {
    switch (m) {
        .root => |rm| st.send(rm),
        .tip_open => |idx| st.tip_open = idx,
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

const src_targeted = @embedFile("TeachingTipTargeted.txt");
const src_nontargeted = @embedFile("TeachingTipNontargeted.txt");
const src_hero = @embedFile("TeachingTipHero.txt");

// Mirrors the working C# Reactor TeachingTipDemo: IsOpen is declarative state,
// and OnClosed writes that state back so the next false->true edge reopens.
fn tipOnClosed(ctx: anytype) zw.ui.view.Action {
    return ctx.bind(null, .primary, openTip(0));
}

fn tipSlot(ctx: anytype, key: []const u8) *RefSlot {
    const slot = ctx.useRef(?*RefSlot, key, null);
    if (slot.value == null) slot.value = ctx.elementRef();
    return slot.value.?;
}

fn targetedTip(ctx: anytype, open: bool, target: []const u8, placement: zw.ui.generated_controls.TeachingTipPlacementMode, icon: ?zw.ui.view.NavIconSpec) View {
    return ctx.teachingTip(ctx.text(""), .empty, .{
        .title = "This is the title",
        .subtitle = "And this is the subtitle",
        .preferred_placement = placement,
        .target = target,
        .icon_source = icon,
        .is_open = open,
        .on_closed = tipOnClosed(ctx),
    });
}

const NonTargetedTip = struct {
    open: bool,

    fn build(ctx: *zw.ui.component.ViewCtx(Msg), c: *NonTargetedTip) View {
        return ctx.teachingTip(ctx.text(""), .empty, .{
            .title = "This is the title",
            .subtitle = "And this is the subtitle",
            .action_button_content = "Action button",
            .close_button_content = "Close button",
            .is_light_dismiss_enabled = true,
            .tail_visibility = .auto,
            .preferred_placement = .auto,
            .open_on_loaded = if (c.open) ctx.openTeachingTipOnLoaded() else null,
            .on_closed = tipOnClosed(ctx),
        });
    }
};

fn nonTargetedTip(ctx: anytype, open: bool) View {
    var c = NonTargetedTip{ .open = open };
    return ctx.scopedAuto(NonTargetedTip, NonTargetedTip.build, &c);
}

fn heroTip(ctx: anytype, s: *const model.State, open: bool, target: []const u8) View {
    return ctx.teachingTip(
        ctx.text("Description can go here"),
        ctx.image(ctx.fmt("{s}SampleMedia/sunset.jpg", .{s.assets_base})).styled(.{
            .automation_name = "Sunset",
        }),
        .{
            .title = "This is the title",
            .subtitle = "And this is the subtitle",
            .preferred_placement = .top,
            .target = target,
            .is_open = open,
            .on_closed = tipOnClosed(ctx),
        },
    );
}

fn tipExample(ctx: anytype, button_key: []const u8, target_name: []const u8, idx: u8, tip: View) View {
    const button_slot = tipSlot(ctx, button_key);
    const show_button = ctx.button("Show TeachingTip", openTip(idx)).named(target_name);
    return ctx.gridTemplate("*", "*", &.{
        ctx.ref(show_button, button_slot).at(0, 0),
        tip.at(0, 0),
    });
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();
    const s = p.g;

    const tip1 = targetedTip(ctx, st.tip_open == 1, "tt-target-1", .auto, .{ .kind = .symbol, .value = "Refresh" });
    const tip2 = nonTargetedTip(ctx, st.tip_open == 2);
    const tip3 = heroTip(ctx, s, st.tip_open == 3, "tt-target-3");

    const cards = a.alloc(View, 3) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_targeted, "header"),
        .example = tipExample(ctx, "tt-show-1", "tt-target-1", 1, tip1),
        .source = sample_def.section(src_targeted, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[1] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_nontargeted, "header"),
        .example = tipExample(ctx, "tt-show-2", "tt-target-2", 2, tip2),
        .source = sample_def.section(src_nontargeted, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[2] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_hero, "header"),
        .example = tipExample(ctx, "tt-show-3", "tt-target-3", 3, tip3),
        .source = sample_def.section(src_hero, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    return model.pageAs(Msg, ctx, s, "TeachingTip", "", cards, wrap);
}
