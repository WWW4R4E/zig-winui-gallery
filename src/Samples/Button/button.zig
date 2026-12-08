const zw = @import("zig_winui_reactor");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;
const sample_def = @import("../../sample_def.zig");

pub const State = struct {
    send: *const fn (model.Msg) void,
    enabled: bool = true,
    output: []const u8 = "",
    image_output: []const u8 = "",
};

pub const Msg = union(enum) {
    click_1to1,
    image_click_1to1,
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
        .click_1to1 => st.output = "You clicked: Button1",
        .image_click_1to1 => st.image_output = "You clicked: Button2",
        .enabled_toggle => st.enabled = !st.enabled,
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

const source_simple = @embedFile("ButtonSimple.txt");
const source_image = @embedFile("ButtonImage.txt");
const source_styles = @embedFile("ButtonStyles.txt");
const source_wrapping = @embedFile("ButtonWrapping.txt");

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();

    const s = p.g;

    const btn1 = ctx.button("Standard XAML button", .click_1to1)
        .styled(.{ .is_enabled = st.enabled });
    const out1 = ctx.text(st.output).styled(model.body_style);
    const disable = ctx.checkBox(
        "Disable button",
        .enabled_toggle,
        .enabled_toggle,
    ).styled(.{ .is_checked = if (st.enabled) .unchecked else .checked });

    const img = ctx.image(ctx.fmt("{s}SampleMedia/Slices.png", .{s.assets_base})).styled(.{
        .image_stretch = .uniform,
    });
    const btn2 = ctx.buttonWith(img, .image_click_1to1)
        .styled(.{ .width = 50, .height = 50 });
    const out2 = ctx.text(st.image_output).styled(model.body_style);

    const styles_row = ctx.hstack(16, &.{
        ctx.button("Accent style button", null).styled(.{ .apply_style = "AccentButtonStyle" }),
        ctx.button("Subtle style button", null).styled(.{ .apply_style = "SubtleButtonStyle" }),
    });

    const wrap_content = ctx.vstack(0, &.{
        ctx.text("The following buttons' content may get clipped if we don't pay careful attention to their layout containers.")
            .styled(.{ .margin = .{ 0, 0, 0, 8 }, .text_wrapping = .wrap }),
        ctx.text("One option to mitigate clipped content is to place Buttons underneath each other, allowing for more space to grow horizontally:")
            .styled(.{ .margin = .{ 0, 0, 0, 8 }, .text_wrapping = .wrap }),
        ctx.button("This is some text that is too long and will get cut off", null)
            .styled(.{ .h_align = .stretch, .margin = .{ 0, 0, 0, 5 } }),
        ctx.button("This is another text that would result in being cut off", null)
            .styled(.{ .h_align = .stretch }),
        ctx.text("Another option is to explicitly wrap the Button's content")
            .styled(.{ .margin = .{ 0, 8, 0, 8 } }),
        ctx.hstack(8, &.{
            ctx.buttonWith(
                ctx.text("This is some text that is too long and will get cut off without wrapping")
                    .styled(.{ .text_wrapping = .wrap_whole_words }),
                null,
            ).styled(.{ .max_width = 240, .margin = .{ 0, 0, 8, 0 } }),
            ctx.buttonWith(
                ctx.text("This is another text that would result in being cut off without wrapping")
                    .styled(.{ .text_wrapping = .wrap_whole_words }),
                null,
            ).styled(.{ .max_width = 240 }),
        }).styled(.{ .h_align = .center }),
    });

    const cards = a.alloc(View, 4) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_simple, "header"),
        .example = btn1,
        .output = out1,
        .options = disable,
        .source = sample_def.section(source_simple, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[1] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_image, "header"),
        .example = ctx.hstack(0, &.{btn2}),
        .output = out2,
        .source = sample_def.section(source_image, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[2] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_styles, "header"),
        .example = styles_row,
        .source = sample_def.section(source_styles, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[3] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_wrapping, "header"),
        .example = wrap_content,
        .source = sample_def.section(source_wrapping, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    return model.pageAs(Msg, ctx, s, "Button", "", cards, wrap);
}
