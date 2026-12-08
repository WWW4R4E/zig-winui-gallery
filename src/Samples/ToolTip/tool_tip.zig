const zw = @import("zig_winui_reactor");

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

const src_button = @embedFile("ToolTipButton.txt");
const src_textblock = @embedFile("ToolTipTextblock.txt");
const src_image = @embedFile("ToolTipImage.txt");

pub fn view(_: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();
    const s = p.g;
    const cards = a.alloc(View, 3) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);

    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_button, "header"),
        .example = ctx.button("Show a simple ToolTip.", null).styled(.{ .tool_tip = "Simple ToolTip" }),
        .source = sample_def.section(src_button, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    cards[1] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_textblock, "header"),
        .example = ctx.toolTipAttach(ctx.text("TextBlock with an offset ToolTip."), .{
            .content = "Offset information.",
            .vertical_offset = -80,
        }),
        .source = sample_def.section(src_textblock, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    cards[2] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_image, "header"),
        .example = ctx.toolTipAttach(
            ctx.image(ctx.fmt("{s}SampleMedia/cliff.jpg", .{s.assets_base})).styled(.{
                .width = 400,
                .height = 266,
            }),
            .{
                .content = "Non-occluding information.",
                .placement = @backingInt(zw.ui.component.ToolTipPlacement.right),
                .placement_rect = .{ 0, 0, 400, 266 },
                .full_description = "Non-occluding tooltip",
            },
        ),
        .source = sample_def.section(src_image, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    return model.pageAs(Msg, ctx, s, "ToolTip", "", cards, wrap);
}
