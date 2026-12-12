const std = @import("std");

const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");
const RefSlot = zw.ui.ir.RefSlot;

const ce = @import("../../control_example.zig");
const copy_button = @import("../../copy_button.zig");
const model = @import("../../model.zig");
const View = model.View;
const Style = model.Style;
const Theme = model.Theme;
const Gen = model.gen_enums;
pub const Props = @import("../../page_components.zig").Props;
const rich_inline = @import("../../rich_inline.zig");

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

const r_intro = [_]rich_inline.RunSpec{
    .{ .text = "Geometry describes the shape, size and position of UI elements on screen. These fundamental design elements help experiences feel coherent across the entire design system. WinUI uses three levels of rounding depending on what UI component is being rounded and how that component is arranged relative to neighboring elements. " },
    .{ .text = "You can reference built-in corner radii styles using: " },
    .{ .text = "CornerRadius=\"{StaticResource ControlCornerRadius}\"", .italic = true },
    .{ .text = "." },
};
const p_intro = [_]rich_inline.ParagraphSpec{.{ .runs = &r_intro }};

const IntroCtx = struct {
    slot: *RefSlot,
    paragraphs: []const rich_inline.ParagraphSpec,
};

fn runIntroFill(raw: ?*anyopaque) ?*anyopaque {
    const ic: *IntroCtx = @ptrCast(@alignCast(raw.?));
    const obj = ic.slot.obj orelse return null;
    rich_inline.fillParagraphs(obj, ic.paragraphs);
    return null;
}

fn introBlock(ctx: anytype) View {
    const slot = ctx.useRef(?*RefSlot, "geo-intro-slot", null);
    if (slot.value == null) slot.value = ctx.elementRef();
    const ic = ctx.useRef(IntroCtx, "geo-intro-fx", .{ .slot = slot.value.?, .paragraphs = &p_intro });
    ic.value.slot = slot.value.?;
    ic.value.paragraphs = &p_intro;
    const fp: u64 = @intCast(@intFromPtr(&p_intro));
    ctx.useEffect("geo-intro-fx", fp, @ptrCast(&ic.value), runIntroFill, null);
    return ctx.ref(ctx.richTextBlock(.{ .text_wrapping = .wrap }), slot.value.?);
}

const caption_header_style: Style = .{
    .apply_style = "CaptionTextBlockStyle",
    .foreground = .{ .theme = Theme.secondary_text },
};
const caption_style: Style = .{
    .apply_style = "CaptionTextBlockStyle",
    .foreground = .{ .theme = Theme.secondary_text },
};
const value_style: Style = .{ .v_align = .center };

fn rowCardStyle(light: bool) Style {
    return .{
        .background = if (light) .{ .theme = Theme.ref("CardBackgroundFillColorDefaultBrush") } else null,
        .corner_radius_ref = Theme.ref("ControlCornerRadius"),
        .min_height = 68,
        .padding = .{ 0, 8, 0, 8 },
        .h_align = .stretch,
    };
}

fn iconButton(ctx: anytype, glyph: []const u8, name: []const u8, tip: []const u8, key: []const u8, idx: u8) View {
    const slot = ctx.useRef(?*RefSlot, key, null);
    if (slot.value == null) slot.value = ctx.elementRef();
    return ctx.ref(ctx.buttonWith(
        ctx.fontIcon(.{ .glyph = glyph, .font_size = 16 }),
        openTip(idx),
    ).styled(.{
        .width = 32,
        .height = 32,
        .padding = .{ 4, 4, 4, 4 },
        .automation_name = name,
        .tool_tip = tip,
    }), slot.value.?);
}

fn copyButton(ctx: anytype, text: []const u8) View {
    return copy_button.copyButtonAs(Msg, ctx, .{
        .copy_text = text,
        .key = ctx.fmt("geometry-copy-{s}", .{text}),
        .extra = .{ .margin = .{ 4, 2, 8, 0 } },
    }, wrap);
}

const ScopedTip = struct {
    num: u8,
    title: []const u8,
    subtitle: ?[]const u8,
    open: bool,

    fn build(ctx: *zw.ui.component.ViewCtx(Msg), c: *ScopedTip) View {
        return ctx.teachingTip(ctx.text(""), .empty, .{
            .title = c.title,
            .subtitle = c.subtitle,
            .open_on_loaded = if (c.open) ctx.openTeachingTipOnLoaded() else null,
        });
    }
};

fn scopedTip(ctx: anytype, num: u8, title: []const u8, subtitle: ?[]const u8, open: bool) View {
    var c = ScopedTip{ .num = num, .title = title, .subtitle = subtitle, .open = open };
    return ctx.scopedAuto(ScopedTip, ScopedTip.build, &c);
}

fn designBoard(ctx: anytype, st: *const State) View {
    const header_image = ctx.image("").styled(.{
        .image_source_ref = Theme.ref("DesignGeometryImage"),
        .height = 271,
        .image_stretch = .uniform,
        .h_align = .stretch,
        .v_align = .top,
        .canvas_z_index = 0,
    });

    const btn1 = iconButton(ctx, "\u{E946}", "Show Geometry", "8px", "geo-tip1", 1).canvasAt(16, 16, 1);
    const btn2 = iconButton(ctx, "\u{E946}", "Show Geometry", "Body", "geo-tip2", 2).canvasAt(16, 148, 1);
    const btn3 = iconButton(ctx, "\u{E946}", "Show geometry", "4px", "geo-tip3", 3).canvasAt(240, 168, 1);

    const tip1 = scopedTip(ctx, 1, "8px", "OverlayCornerRadius", st.tip_open == 1);
    const tip2 = scopedTip(ctx, 2, "0px", null, st.tip_open == 2);
    const tip3 = scopedTip(ctx, 3, "4px", "ControlCornerRadius", st.tip_open == 3);

    const board = ctx.canvas(&.{ header_image, btn1, btn2, btn3, tip1, tip2, tip3 }, .{}).styled(.{
        .width = 505,
        .height = 271,
        .h_align = .left,
    });
    return ctx.scrollViewer(board);
}

fn tableHeader(ctx: anytype) View {
    return ctx.gridTemplate("*", "148px 400px 112px", &.{
        ctx.text("Corner radius").styled(.{
            .apply_style = caption_header_style.apply_style,
            .foreground = caption_header_style.foreground,
            .margin = .{ 16, 0, 0, 0 },
        }).at(0, 0),
        ctx.text("Usage").styled(caption_header_style).at(0, 1),
        ctx.text("Style").styled(caption_header_style).at(0, 2),
    }).styled(.{ .margin = .{ 0, 48, 0, 24 }, .h_align = .stretch });
}

fn radiusRow(ctx: anytype, radius: f32, px: []const u8, usage: []const u8, style_name: []const u8, copy: bool, light: bool) View {
    const swatch = ctx.border(ctx.vstack(0, &.{}), .{}).styled(.{
        .width = 20,
        .height = 20,
        .background = .{ .theme = Theme.accent },
        .corner_radius = if (radius == 0) null else .{ radius, radius, radius, radius },
        .margin = .{ 16, 0, 0, 0 },
    });
    const first = ctx.hstack(12, &.{ swatch, ctx.text(px).styled(value_style) });

    var cells = std.array_list.Managed(View).init(ctx.arena.allocator());
    cells.append(first.at(0, 0)) catch {};
    cells.append(ctx.text(usage).styled(.{ .apply_style = "CaptionTextBlockStyle", .v_align = .center }).at(0, 1)) catch {};
    cells.append(ctx.text(style_name).styled(.{
        .apply_style = "CaptionTextBlockStyle",
        .font_family = "Consolas",
        .v_align = .center,
        .is_text_selection_enabled = true,
    }).at(0, 2)) catch {};
    if (copy) cells.append(copyButton(ctx, style_name).at(0, 3)) catch {};

    return ctx.gridTemplate("*", "148px 400px 160px auto", cells.items).styled(rowCardStyle(light));
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();
    const s = p.g;
    const board = designBoard(ctx, st);
    const rows = ctx.vstack(0, &.{
        tableHeader(ctx),
        radiusRow(ctx, 8, "8px", "Top-level containers such as app windows, flyouts, cards and dialogs.", "OverlayCornerRadius", true, true),
        radiusRow(ctx, 4, "4px", "In-page elements such as controls and list backplates.", "ControlCornerRadius", true, false),
        radiusRow(ctx, 0, "0px", "Straight edges that intersect with other straight edges.", "N/a", false, true),
    });
    const example = ctx.vstack(0, &.{ board, ctx.scrollViewer(rows) }).styled(.{ .h_align = .stretch });
    const card = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(@embedFile("GeometryGeometry.txt"), "header"),
        .example = example,
        .source = sample_def.section(@embedFile("GeometryGeometry.txt"), "xaml"),
        .source_open = s.source_open,
    }, wrap);
    const inner = ctx.gridTemplate("auto *", "*", &.{ introBlock(ctx), card.at(1, 0) });
    const cards = a.alloc(View, 1) catch return model.pageAs(Msg, ctx, s, "Geometry", "", &.{}, wrap);
    cards[0] = inner;
    return model.pageAs(Msg, ctx, s, "Geometry", "", cards, wrap);
}
