const std = @import("std");

const zw = @import("zig_winui_reactor");
const RefSlot = zw.ui.ir.RefSlot;

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
const Theme = model.Theme;
pub const Props = @import("../../page_components.zig").Props;
const rich_inline = @import("../../rich_inline.zig");
const sample_def = @import("../../sample_def.zig");
const rtb = @import("../../SampleSupport/gallery_1to1_rich.zig");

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

const intro_runs = [_]rich_inline.RunSpec{
    .{ .text = "Typography helps provide structure and hierarchy to UI. The default font for Windows is " },
    .{ .text = "Segoe UI Variable", .link = .{ .uri = "https://learn.microsoft.com/windows/apps/design/downloads/#fonts" } },
    .{ .text = " . Best practice is to use Regular weight for most text, use Semibold for titles. The minimum values should be 12px Regular, 14px Semibold." },
};
const p_intro = [_]rich_inline.ParagraphSpec{.{ .runs = &intro_runs }};

const caption_header: model.Style = .{
    .apply_style = "CaptionTextBlockStyle",
    .foreground = .{ .theme = Theme.secondary_text },
};

const Ramp = struct {
    example: []const u8,
    style_key: []const u8,
    variable_font: []const u8,
    size_line_height: []const u8,
    resource_name: []const u8,
    light: bool,
};
const ramp = [_]Ramp{
    .{ .example = "Caption", .style_key = "CaptionTextBlockStyle", .variable_font = "Small, Regular", .size_line_height = "12/16 epx", .resource_name = "CaptionTextBlockStyle", .light = true },
    .{ .example = "Body", .style_key = "BodyTextBlockStyle", .variable_font = "Text, Regular", .size_line_height = "14/20 epx", .resource_name = "BodyTextBlockStyle", .light = false },
    .{ .example = "Body Strong", .style_key = "BodyStrongTextBlockStyle", .variable_font = "Text, SemiBold", .size_line_height = "14/20 epx", .resource_name = "BodyStrongTextBlockStyle", .light = true },
    .{ .example = "Body Large", .style_key = "BodyLargeTextBlockStyle", .variable_font = "Text, Regular", .size_line_height = "18/24 epx", .resource_name = "BodyLargeTextBlockStyle", .light = false },
    .{ .example = "Body Large Strong", .style_key = "BodyLargeStrongTextBlockStyle", .variable_font = "Text, SemiBold", .size_line_height = "18/24 epx", .resource_name = "BodyLargeStrongTextBlockStyle", .light = true },
    .{ .example = "Subtitle", .style_key = "SubtitleTextBlockStyle", .variable_font = "Display, SemiBold", .size_line_height = "20/28 epx", .resource_name = "SubtitleTextBlockStyle", .light = false },
    .{ .example = "Title", .style_key = "TitleTextBlockStyle", .variable_font = "Display, SemiBold", .size_line_height = "28/36 epx", .resource_name = "TitleTextBlockStyle", .light = true },
    .{ .example = "Title Large", .style_key = "TitleLargeTextBlockStyle", .variable_font = "Display, SemiBold", .size_line_height = "40/52 epx", .resource_name = "TitleLargeTextBlockStyle", .light = false },
    .{ .example = "Display", .style_key = "DisplayTextBlockStyle", .variable_font = "Display, SemiBold", .size_line_height = "68/92 epx", .resource_name = "DisplayTextBlockStyle", .light = true },
};

fn rampRow(ctx: *zw.ui.component.ViewCtx(Msg), r: Ramp) View {
    const copy = ctx.buttonWith(ctx.fontIcon(.{ .glyph = "\u{E8C8}", .font_size = 16 }), null).styled(.{
        .automation_name = "Copy to clipboard",
        .tool_tip = "Copy to clipboard",
        .margin = .{ 4, 2, 8, 0 },
    });
    return ctx.gridTemplate("*", "272px 136px 112px 194px auto", &.{
        ctx.text(r.example).styled(.{
            .apply_style = r.style_key,
            .margin = .{ 16, 0, 0, 0 },
            .v_align = .center,
        }).at(0, 0),
        ctx.text(r.variable_font).styled(.{ .apply_style = "CaptionTextBlockStyle", .v_align = .center }).at(0, 1),
        ctx.text(r.size_line_height).styled(.{ .apply_style = "CaptionTextBlockStyle", .v_align = .center }).at(0, 2),
        ctx.text(r.resource_name).styled(.{
            .apply_style = "CaptionTextBlockStyle",
            .font_family = "Consolas",
            .is_text_selection_enabled = true,
            .v_align = .center,
        }).at(0, 3),
        copy.at(0, 4),
    }).styled(.{
        .min_height = 68,
        .background = if (r.light) .{ .theme = Theme.card_background } else null,
        .corner_radius_ref = Theme.ref("ControlCornerRadius"),
        .padding = .{ 0, 12, 0, 12 },
        .h_align = .stretch,
    });
}

const ScopedTypoTip = struct {
    idx: u8,
    title: []const u8,
    open: bool,

    fn build(ctx: *zw.ui.component.ViewCtx(Msg), c: *ScopedTypoTip) View {
        return ctx.teachingTip(ctx.text(""), .empty, .{
            .title = c.title,
            .open_on_loaded = if (c.open) ctx.openTeachingTipOnLoaded() else null,
        });
    }
};

fn designBoard(ctx: *zw.ui.component.ViewCtx(Msg), st: *const State) View {
    const image = ctx.image("").styled(.{
        .image_source_ref = Theme.ref("DesignTypographyImage"),
        .height = 450,
        .canvas_z_index = 0,
    });

    const Tier = struct { x: f64, y: f64, title: []const u8, tip: ?[]const u8 };
    const tiers = [_]Tier{
        .{ .x = 650, .y = 60, .title = "Caption", .tip = "Caption" },
        .{ .x = 190, .y = 280, .title = "Body", .tip = "Body" },
        .{ .x = 83, .y = 245, .title = "Body Strong", .tip = "Body Strong" },
        .{ .x = 320, .y = 20, .title = "Title", .tip = "Title" },
        .{ .x = 160, .y = 110, .title = "Display", .tip = null },
    };
    var kids = std.ArrayListUnmanaged(View).empty;
    const a = ctx.arena.allocator();
    kids.append(a, image) catch {};
    for (tiers, 0..) |t, i| {
        const idx: u8 = @intCast(i + 1);
        const key = std.fmt.allocPrint(a, "typo-tip-{d}", .{idx}) catch "typo-tip";
        const slot = ctx.useRef(?*RefSlot, key, null);
        if (slot.value == null) slot.value = ctx.elementRef();

        kids.append(a, ctx.ref(ctx.buttonWith(ctx.fontIcon(.{ .glyph = "\u{E946}", .font_size = 16 }), openTip(idx)).styled(.{
            .padding = .{ 4, 4, 4, 4 },
            .automation_name = "Show typography",
            .tool_tip = t.tip,
            .h_align = .right,
            .v_align = .top,
            .canvas_z_index = 1,
        }).canvasAt(t.x, t.y, 1), slot.value.?)) catch {};
        const open = st.tip_open == idx;

        var scoped_tip = ScopedTypoTip{ .idx = idx, .title = t.title, .open = open };
        kids.append(a, ctx.scopedAuto(ScopedTypoTip, ScopedTypoTip.build, &scoped_tip)) catch {};
    }
    const canvas = ctx.canvas(kids.items, .{}).styled(.{ .width = 750, .height = 450, .h_align = .left });
    return ctx.scrollViewer(canvas).styled(.{ .height = 450, .scroll_horizontal_bar = .auto, .scroll_vertical_bar = .hidden });
}

const source_ramp = @embedFile("TypographyRamp.txt");

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();
    const s = p.g;

    const header = ctx.gridTemplate("*", "272px 136px 112px 164px", &.{
        ctx.text("Example").styled(.{ .apply_style = "CaptionTextBlockStyle", .foreground = .{ .theme = Theme.secondary_text }, .margin = .{ 16, 0, 0, 0 } }).at(0, 0),
        ctx.text("Variable Font").styled(.{ .apply_style = "CaptionTextBlockStyle", .foreground = .{ .theme = Theme.secondary_text } }).at(0, 1),
        ctx.text("Size/Line height").styled(.{ .apply_style = "CaptionTextBlockStyle", .foreground = .{ .theme = Theme.secondary_text } }).at(0, 2),
        ctx.text("Style").styled(.{ .apply_style = "CaptionTextBlockStyle", .foreground = .{ .theme = Theme.secondary_text } }).at(0, 3),
    }).styled(.{ .margin = .{ 0, 48, 0, 24 }, .h_align = .stretch });

    const rows = a.alloc(View, ramp.len + 1) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    rows[0] = header;
    for (ramp, 0..) |r, i| rows[i + 1] = rampRow(ctx, r);

    const table_scroller = ctx.scrollViewer(ctx.vstack(0, rows)).styled(.{
        .scroll_horizontal_bar = .auto,
        .scroll_vertical_bar = .hidden,
    });
    const example = ctx.vstack(0, &.{ designBoard(ctx, st), table_scroller }).styled(.{ .h_align = .stretch });

    const card = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_ramp, "header"),
        .example = example,
        .source = sample_def.section(source_ramp, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    return model.pageAs(Msg, ctx, s, "Typography", "", &.{
        rtb.block(ctx, "typography-intro", &p_intro, 14),
        card,
    }, wrap);
}
