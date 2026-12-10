const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
const Style = model.Style;
const Gen = model.gen_enums;
pub const Props = @import("../../page_components.zig").Props;

pub const State = struct {
    send: *const fn (model.Msg) void,
    icon_monochrome: bool = false,
};

pub const Msg = union(enum) {
    icon_monochrome_set: bool,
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
        .icon_monochrome_set => |v| st.icon_monochrome = v,
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

const note_style: Style = .{
    .apply_style = "BodyTextBlockStyle",
    .foreground = .{ .theme = model.Theme.primary_text },
    .font_size = 14,
    .text_wrapping = .wrap,
    .margin = .{ 0, 0, 0, 12 },
    .h_align = .left,
};

const src_bitmap = @embedFile("IconElementBitmap.txt");
const src_font = @embedFile("IconElementFont.txt");
const src_image_png = @embedFile("IconElementImagePng.txt");
const src_image_svg = @embedFile("IconElementImageSvg.txt");
const path_data = "F1 M 16,12 20,2L 20,16 1,16";
const src_path = @embedFile("IconElementPath.txt");
const src_symbol = @embedFile("IconElementSymbol.txt");

fn note(ctx: anytype, text: []const u8) View {
    return ctx.text(text).styled(note_style);
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();
    const s = p.g;

    const slices_uri = ctx.fmt("{s}SampleMedia/Slices.png", .{s.assets_base});
    const bitmap = ctx.bitmapIcon(.{ .uri_source = slices_uri, .show_as_monochrome = st.icon_monochrome })
        .styled(.{ .width = 50, .height = 50, .h_align = .left });
    const mono_check = ctx.checkBox(
        "Monochrome",
        .{ .icon_monochrome_set = true },
        .{ .icon_monochrome_set = false },
    ).styled(.{ .is_checked = if (st.icon_monochrome) .checked else .unchecked });

    const font_btn = ctx.buttonWith(
        ctx.fontIcon(.{ .glyph = "\u{E790}", .font_family = "Segoe MDL2 Assets", .font_size = 20 }),
        null,
    ).styled(.{ .automation_name = "ExampleButton1" });

    const png_btn = ctx.buttonWith(
        ctx.imageIcon(.{ .source = slices_uri }),
        null,
    ).styled(.{ .automation_name = "ImageExample1", .width = 100 });

    const svg_btn = ctx.buttonWith(
        ctx.imageIcon(.{ .source = "https://raw.githubusercontent.com/DiemenDesign/LibreICONS/master/svg-color/libre-camera-panorama.svg" }).styled(.{ .width = 50 }),
        null,
    ).styled(.{ .automation_name = "ImageExample2" });

    const path_btn = ctx.buttonWith(
        ctx.viewbox(ctx.pathIcon(.{ .data = path_data }), .{}).styled(.{ .width = 20, .height = 20 }),
        null,
    ).styled(.{ .automation_name = "Example1Button" });

    const accept_btn = ctx.buttonWith(
        ctx.vstack(4, &.{
            ctx.symbolIcon(.{ .symbol = Gen.Symbol.accept }),
            ctx.text("Accept").styled(.{ .h_align = .center }),
        }),
        null,
    ).styled(.{ .automation_name = "AcceptButton" });

    const cards = a.alloc(View, 6) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_bitmap, "header"),
        .example = ctx.vstack(0, &.{
            note(ctx, "The ShowAsMonochrome property (true by default) will result in a solid block of the foreground color if the property is set to true and the icon is more than one color. This behavior can be ignored by setting the ShowAsMonochrome property to false."),
            bitmap,
        }),
        .options = mono_check,
        .source = sample_def.section(src_bitmap, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[1] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_font, "header"),
        .example = ctx.vstack(0, &.{
            note(ctx, "Use FontIcon as the icon for a control if you want to specify a Glyph value from a FontFamily. Windows 10 uses the Segoe MDL2 Assets FontFamily and that is what this example is showing."),
            font_btn,
        }),
        .source = sample_def.section(src_font, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[2] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_image_png, "header"),
        .example = ctx.vstack(0, &.{
            note(ctx, "To use an ImageIcon as the icon for a control, you can set image that has a file format supported by the Image class. The two examples here show a PNG and SVG image as the icon."),
            png_btn,
        }),
        .source = sample_def.section(src_image_png, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[3] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_image_svg, "header"),
        .example = svg_btn,
        .source = sample_def.section(src_image_svg, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[4] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_path, "header"),
        .example = ctx.vstack(0, &.{
            note(ctx, "To use a PathIcon as the icon for a control, you specify the path data of the image you are trying to display. The path data draws a series of connected lines and curves."),
            path_btn,
        }),
        .source = sample_def.section(src_path, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[5] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_symbol, "header"),
        .example = ctx.vstack(0, &.{
            note(ctx, "To use a SymbolIcon as the icon for a control, you specify the enum value for the glyph you would like to display. SymbolIcon's enum is based off of icons from the Segoe MDL2 font used by Windows 10."),
            accept_btn,
        }),
        .source = sample_def.section(src_symbol, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    return model.pageAs(Msg, ctx, s, "IconElement", "Represents icon controls that use different image types as its content.", cards, wrap);
}
