const std = @import("std");

const zw = @import("zig_winui_reactor");
const RefSlot = zw.ui.ir.RefSlot;

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
const Style = model.Style;
const Theme = model.Theme;
pub const Props = @import("../../page_components.zig").Props;
const rich_inline = @import("../../rich_inline.zig");
const sample_def = @import("../../sample_def.zig");

fn tipInfoBar(ctx: anytype) View {
    return ctx.infoBarWith("", hint, .{
        .is_closable = false,
        .icon_source = ctx.fontIconSource(.{ .glyph = "\u{E793}" }),
    }).styled(hint_style);
}

const primary_color: u32 = 0xFF0078D4;
const highlight_brush: u32 = 0xFFA94DC1;
const font_color: u32 = 0xFFFFFFFF;
const background_color: u32 = 0xFFE2241A;
const page_title = "Resources";

const hint = "Toggle the theme using the theme switch button in the top right corner.";
const text_static = "StaticResource uses the value defined when the app starts and does not update when the theme changes.";
const text_theme = "ThemeResource adapts automatically to the current theme. If the app switches from light to dark, the color defined by ThemeResource changes.";
const text_fromcode_note = "FrameworkElement.SetThemeResourceBinding is an experimental API and is the code equivalent of {ThemeResource Key}. Switch the theme of this example to compare it with a one-time resource lookup.";
const text_onetime = "A one-time resource lookup keeps the value from when it was read.";
const text_binding = "SetThemeResourceBinding updates when the theme changes.";

const r_definition = [_]rich_inline.RunSpec{
    .{ .text = "XAML Resources are defined using the " },
    .{ .text = "ResourceDictionary ", .font_family = "Consolas" },
    .{ .text = "element. The important parts are " },
    .{ .text = "the resource's key ", .semi_bold = true },
    .{ .text = "(a unique identifier) and " },
    .{ .text = "the value ", .semi_bold = true },
    .{ .text = "(like a color or brush)." },
};
const p_definition = [_]rich_inline.ParagraphSpec{.{ .runs = &r_definition }};

const r_scope_app = [_]rich_inline.RunSpec{.{ .text = "• App-level: Resources are defined globally, accessible throughout the application." }};
const r_scope_page = [_]rich_inline.RunSpec{.{ .text = "• Page-level: Resources are defined specific to a particular page." }};
const r_scope_control = [_]rich_inline.RunSpec{.{ .text = "• Control-level: Resources are defined local to a specific control, such as a Button or Grid." }};
const p_scope = [_]rich_inline.ParagraphSpec{
    .{ .runs = &r_scope_app },
    .{ .runs = &r_scope_page },
    .{ .runs = &r_scope_control },
};

const r_tips_head = [_]rich_inline.RunSpec{.{ .text = "Tips", .semi_bold = true }};
const r_tips_naming = [_]rich_inline.RunSpec{.{ .text = "• Naming: descriptive keys should always be used for resources to make them easier to identify." }};
const r_tips_scope = [_]rich_inline.RunSpec{.{ .text = "• Scope: Resources should be defined at the narrowest scope possible to improve maintainability." }};
const r_tips_access = [_]rich_inline.RunSpec{
    .{ .text = "• Access: " },
    .{ .text = "{StaticResource Key} ", .font_family = "Consolas" },
    .{ .text = "is used in XAML for most cases, and " },
    .{ .text = "Resources[\"Key\"]", .font_family = "Consolas" },
    .{ .text = " is used in C# for runtime access." },
};
const p_tips = [_]rich_inline.ParagraphSpec{
    .{ .runs = &r_tips_head },
    .{ .runs = &r_tips_naming },
    .{ .runs = &r_tips_scope },
    .{ .runs = &r_tips_access },
};

const r_theme_intro = [_]rich_inline.RunSpec{
    .{ .text = "WinUI 3 includes built-in theme resources for commonly used colors. See all brushes on the " },
    .{ .text = "Color page", .underline = true },
    .{ .text = "." },
};
const p_theme_intro = [_]rich_inline.ParagraphSpec{.{ .runs = &r_theme_intro }};

const r_tr_1 = [_]rich_inline.RunSpec{
    .{ .text = "• " },
    .{ .text = "ThemeResource ", .semi_bold = true },
    .{ .text = "is used for dynamic theme-based updates." },
};
const r_tr_2 = [_]rich_inline.RunSpec{
    .{ .text = "• " },
    .{ .text = "ThemeDictionaries ", .semi_bold = true },
    .{ .text = "are defined to provide different values for light and dark themes." },
};
const r_tr_3 = [_]rich_inline.RunSpec{.{ .text = "• A fallback value should always be provided to ensure compatibility with undefined themes." }};
const r_tr_4 = [_]rich_inline.RunSpec{
    .{ .text = "• " },
    .{ .text = "SetThemeResourceBinding ", .font_family = "Consolas" },
    .{ .text = "(experimental) applies a ThemeResource from code, so the value updates when the theme changes." },
};
const p_theme_bullets = [_]rich_inline.ParagraphSpec{
    .{ .runs = &r_tr_1 },
    .{ .runs = &r_tr_2 },
    .{ .runs = &r_tr_3 },
    .{ .runs = &r_tr_4 },
};

const RichCtx = struct {
    slot: *RefSlot,
    paragraphs: []const rich_inline.ParagraphSpec,
};

fn runRichFill(raw: ?*anyopaque) ?*anyopaque {
    const rc: *RichCtx = @ptrCast(@alignCast(raw.?));
    const obj = rc.slot.obj orelse return null;
    rich_inline.fillParagraphs(obj, rc.paragraphs);
    return null;
}

fn richBlock(ctx: anytype, slot_key: []const u8, fx_key: []const u8, paragraphs: []const rich_inline.ParagraphSpec) View {
    const slot = ctx.useRef(?*RefSlot, slot_key, null);
    if (slot.value == null) slot.value = ctx.elementRef();
    const rc = ctx.useRef(RichCtx, fx_key, .{ .slot = slot.value.?, .paragraphs = paragraphs });
    rc.value.slot = slot.value.?;
    rc.value.paragraphs = paragraphs;
    const fp: u64 = @intCast(@intFromPtr(paragraphs.ptr));
    ctx.useEffect(fx_key, fp, @ptrCast(&rc.value), runRichFill, null);
    return ctx.ref(ctx.richTextBlock(.{ .text_wrapping = .wrap }), slot.value.?);
}

const subtitle_style: Style = .{
    .font_size = 20,
    .font_weight = 600,
    .foreground = .{ .theme = Theme.primary_text },
    .margin = .{ 0, 12, 0, 4 },
};

const hint_style: Style = .{ .h_align = .left };
const body16_style: Style = .{
    .foreground = .{ .theme = Theme.primary_text },
    .font_size = 16,
    .text_wrapping = .wrap,
};

fn colorPanel(ctx: anytype, label: []const u8, font_size: f64, fg: u32, bg: u32, margin: [4]f32, child: ?View) View {
    var kids: [2]View = undefined;
    var n: usize = 0;
    kids[n] = ctx.text(label).styled(.{
        .foreground = .{ .solid = fg },
        .font_size = font_size,
        .text_wrapping = .wrap,
    });
    n += 1;
    if (child) |c| {
        kids[n] = c;
        n += 1;
    }
    return ctx.border(ctx.vstack(0, kids[0..n]), .{}).styled(.{
        .background = .{ .solid = bg },
        .corner_radius = .{ 4, 4, 4, 4 },
        .padding = .{ 8, 8, 8, 8 },
        .margin = margin,
    });
}

fn creatingExample(ctx: anytype) View {
    const control_grid = ctx.border(ctx.text("Using control-level resources").styled(.{
        .foreground = .{ .solid = 0xFFFFFFFF },
        .text_wrapping = .wrap,
    }), .{}).styled(.{
        .background = .{ .solid = background_color },
        .corner_radius = .{ 4, 4, 4, 4 },
        .padding = .{ 8, 8, 8, 8 },
    });
    const control_level = ctx.border(control_grid, .{}).styled(.{
        .corner_radius = .{ 4, 4, 4, 4 },
        .padding = .{ 8, 8, 8, 8 },
        .margin = .{ 8, 8, 8, 8 },
    });
    const page_level = colorPanel(ctx, "Using page-level resources", 18, font_color, highlight_brush, .{ 8, 8, 8, 8 }, control_level);
    return colorPanel(ctx, "Using application-level resources", 24, 0xFFFFFFFF, primary_color, .{ 0, 0, 0, 0 }, page_level)
        .styled(.{ .h_align = .left });
}

fn staticVsTheme(ctx: anytype, initial_theme: zw.ui.view.ElementTheme) View {
    const frozen = ctx.border(ctx.text(text_static).styled(body16_style), .{}).styled(.{
        .background = .{ .theme = Theme.solid_background },
        .corner_radius = .{ 4, 4, 4, 4 },
        .padding = .{ 12, 12, 12, 12 },
        .requested_theme = initial_theme,
    });
    const themed = ctx.border(ctx.text(text_theme).styled(body16_style), .{}).styled(.{
        .background = .{ .theme = Theme.solid_background },
        .corner_radius = .{ 4, 4, 4, 4 },
        .padding = .{ 12, 12, 12, 12 },
    });
    return ctx.vstack(8, &.{ tipInfoBar(ctx), frozen, themed });
}

fn defineTheme(ctx: anytype, s: *const model.State) View {
    const dark = s.theme_dark;
    const bg: u32 = if (dark) 0xFF333333 else 0xFFEEEEEE;
    const fg: u32 = if (dark) 0xFFEEEEEE else 0xFF333333;
    const label = if (dark) "Dark theme" else "Light theme";

    const themed_card = ctx.border(ctx.vstack(4, &.{
        ctx.text(label).styled(.{
            .foreground = .{ .solid = fg },
            .font_size = 20,
            .font_weight = 600,
            .apply_style = "SubtitleTextBlockStyle",
        }),
        ctx.image("").styled(.{
            .image_source_ref = Theme.ref("ThemeDefinitionImage"),
            .image_stretch = .uniform,
            .h_align = .stretch,
        }),
    }), .{}).styled(.{
        .background = .{ .solid = bg },
        .corner_radius = .{ 4, 4, 4, 4 },
        .padding = .{ 8, 8, 8, 8 },
        .max_width = 700,
        .h_align = .left,
    });
    return ctx.vstack(12, &.{ tipInfoBar(ctx), themed_card });
}

fn fromCode(ctx: anytype, initial_theme: zw.ui.view.ElementTheme) View {
    const on_accent = Theme.ref("TextOnAccentFillColorPrimaryBrush");
    const one_time = ctx.border(ctx.text(text_onetime).styled(.{ .foreground = .{ .theme = on_accent }, .text_wrapping = .wrap }), .{}).styled(.{
        .background = .{ .theme = Theme.accent },
        .corner_radius = .{ 4, 4, 4, 4 },
        .padding = .{ 12, 12, 12, 12 },
        .width = 200,
        .requested_theme = initial_theme,
    });
    const binding = ctx.border(ctx.text(text_binding).styled(.{ .foreground = .{ .theme = on_accent }, .text_wrapping = .wrap }), .{}).styled(.{
        .background = .{ .theme = Theme.accent },
        .corner_radius = .{ 4, 4, 4, 4 },
        .padding = .{ 12, 12, 12, 12 },
        .width = 200,
    });
    return ctx.vstack(12, &.{
        tipInfoBar(ctx),
        ctx.text(text_fromcode_note).styled(.{ .foreground = .{ .theme = Theme.primary_text }, .text_wrapping = .wrap }),
        ctx.hstack(12, &.{ one_time, binding }).styled(.{ .h_align = .left }),
    });
}

const src_creating = @embedFile("XamlResourcesCreating.txt");
const src_static_theme = @embedFile("XamlResourcesStaticTheme.txt");
const src_define_theme = @embedFile("XamlResourcesDefineTheme.txt");
const src_from_code = @embedFile("XamlResourcesFromCode.txt");

pub const State = struct {
    send: *const fn (model.Msg) void,
    initial_theme: zw.ui.view.ElementTheme,
};

pub const Msg = union(enum) {
    root: model.Msg,
};

fn wrap(m: model.Msg) Msg {
    return .{ .root = m };
}

pub fn create(p: Props, _: *anyopaque) !State {
    return .{
        .send = p.send,
        .initial_theme = if (p.g.theme_dark) .dark else .light,
    };
}

pub fn update(st: *State, m: Msg, _: *anyopaque) void {
    switch (m) {
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();
    const s = p.g;
    const intro1 = ctx.vstack(0, &.{
        ctx.text("Creating and using XAML resources").styled(subtitle_style),
        ctx.vstack(12, &.{
            richBlock(ctx, "xr-def-slot", "xr-def-fx", &p_definition),
            richBlock(ctx, "xr-scope-slot", "xr-scope-fx", &p_scope),
            richBlock(ctx, "xr-tips-slot", "xr-tips-fx", &p_tips),
        }),
    });
    const card1 = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_creating, "header"),
        .example = creatingExample(ctx),
        .source = sample_def.section(src_creating, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    const intro2 = ctx.vstack(0, &.{
        ctx.text("Theme resources").styled(subtitle_style),
        ctx.vstack(12, &.{
            richBlock(ctx, "xr-theme-intro-slot", "xr-theme-intro-fx", &p_theme_intro),
            richBlock(ctx, "xr-theme-bullets-slot", "xr-theme-bullets-fx", &p_theme_bullets),
        }),
    });
    const card2 = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_static_theme, "header"),
        .example = staticVsTheme(ctx, st.initial_theme),
        .source = sample_def.section(src_static_theme, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    const card3 = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_define_theme, "header"),
        .example = defineTheme(ctx, s),
        .source = sample_def.section(src_define_theme, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    const card4 = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_from_code, "header"),
        .example = fromCode(ctx, st.initial_theme),
        .source = sample_def.section(src_from_code, "xaml"),
        .source_open = s.source_open,
        .is_experimental = true,
    }, wrap);
    const cards = a.alloc(View, 6) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = intro1;
    cards[1] = card1;
    cards[2] = intro2;
    cards[3] = card2;
    cards[4] = card3;
    cards[5] = card4;
    return model.pageAs(Msg, ctx, s, page_title, "", cards, wrap);
}
