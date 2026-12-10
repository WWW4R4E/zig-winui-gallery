const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const Gen = model.gen_enums;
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

const source_simple = @embedFile("DropDownButtonSimple.txt");
const source_icon = @embedFile("DropDownButtonIcon.txt");

pub fn view(_: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();
    const s = p.g;

    const cards = a.alloc(View, 2) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    const placement = Gen.FlyoutPlacementMode.bottom_edge_aligned_left;

    const menu1 = ctx.menuFlyout(.{
        .items = &.{
            .{ .text = "Send" },
            .{ .text = "Reply" },
            .{ .text = "Reply All" },
        },
        .placement = placement,
    });
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_simple, "header"),
        .example = ctx.hstack(0, &.{ctx.dropDownButton(ctx.text("Email"), menu1, .{})}),
        .source = sample_def.section(source_simple, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    const menu2 = ctx.menuFlyout(.{
        .items = &.{
            .{ .text = "Send", .glyph = "\u{E725}" },
            .{ .text = "Reply", .glyph = "\u{E8CA}" },
            .{ .text = "Reply All", .glyph = "\u{E8C2}" },
        },
        .placement = placement,
    });
    const icon_button = ctx.dropDownButton(
        ctx.fontIcon(.{ .glyph = "\u{E715}", .font_size = 20 }),
        menu2,
        .{},
    );
    cards[1] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_icon, "header"),
        .example = ctx.hstack(0, &.{icon_button}),
        .source = sample_def.section(source_icon, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    return model.pageAs(Msg, ctx, s, "DropDownButton", "A button that displays a flyout of choices when clicked.", cards, wrap);
}
