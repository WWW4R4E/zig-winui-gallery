const std = @import("std");

const zw = @import("zig_winui_reactor");

const model = @import("../../model.zig");
const View = model.View;
const GridLength = model.GridLength;
pub const Props = @import("../../page_components.zig").Props;
const page_shell = @import("../../page_shell.zig");
const data = @import("../../SampleSupport/design_color_data.zig");
const support = @import("../../SampleSupport/design_color_support.zig");

pub const State = struct {
    send: *const fn (model.Msg) void,
    color_section: model.read.Text = .{},
};

pub const Msg = union(enum) {
    color_changed: model.read.Text,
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
        .color_changed => |t| st.color_section = t,
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

fn colorSectionMsg(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .color_changed = model.read.selectorBarTextOf(sender) };
}

const intro_text = "The brushes below are part of WinUI 3 and you can reference them in your app. For example:";
const sample_code = "<TextBlock Text=\"...\" Foreground=\"{ThemeResource TextFillColorPrimaryBrush}\" />";
const hc_intro = "Below are the default high contrast themes shown. The brush names are the same, and the OS will choose the right colors based on the selected theme.";

fn tileGrid(comptime M: type, ctx: anytype, grid: data.TileGrid, comptime wrapMsg: fn (model.Msg) M) View {
    const a = ctx.arena.allocator();
    const cols = a.alloc(GridLength, grid.columns) catch return .{ .empty = {} };
    for (cols) |*c| c.* = .{ .star = 1 };
    const row_count: usize = if (grid.columns == 0 or grid.tiles.len == 0)
        1
    else
        (grid.tiles.len + grid.columns - 1) / grid.columns;
    var rows: []const GridLength = &.{};
    if (row_count > 1) {
        const r = a.alloc(GridLength, row_count) catch return .{ .empty = {} };
        for (r) |*e| e.* = .{ .star = 1 };
        rows = r;
    }
    const kids = a.alloc(View, grid.tiles.len) catch return .{ .empty = {} };
    for (grid.tiles, 0..) |t, i| {
        const tile = support.colorTile(M, ctx, t, wrapMsg);
        if (t.col2) {
            kids[i] = tile.at(0, 2);
        } else {
            kids[i] = tile.at(@intCast(i % row_count), @intCast(i / row_count));
        }
    }
    var g = ctx.grid(rows, cols, kids);
    g.grid.column_spacing = 0;
    return g.styled(.{ .apply_style = "GalleryTileGridStyle" });
}

fn demoView(ctx: anytype, state: *const model.State, demo: data.Demo) View {
    const aa_big = struct {
        fn make(c: anytype, fg: ?model.Style) View {
            var s: model.Style = .{ .font_size = 42, .font_weight = 600 };
            if (fg) |f| s.foreground = f.foreground;
            return c.text("Aa").styled(s);
        }
    }.make;
    switch (demo) {
        .aa => return aa_big(ctx, null),
        .aa_accent => return aa_big(ctx, .{ .foreground = .{ .theme = model.Theme.accent_text } }),
        .aa_on_accent => return aa_big(ctx, .{ .foreground = .{ .theme = model.Theme.ref("TextOnAccentFillColorPrimaryBrush") } }),
        .button_text => return ctx.button("Text", null),
        .button_accent => return ctx.button("Text", null).styled(.{ .apply_style = "AccentButtonStyle" }),
        .toggle_switch => return ctx.toggleSwitch(null).styled(.{ .min_width = 40, .max_width = 40 }),
        .slider => return ctx.slider(null).styled(.{ .min_width = 240 }),
        .scroll_bar => return ctx.text(""),
        .subtle_fill => return ctx.vstack(0, &.{
            ctx.gridTemplate("*", "*", &.{
                ctx.text("Rest").styled(.{ .padding = .{ 8, 8, 8, 8 } }),
            }),
            ctx.gridTemplate("*", "*", &.{
                ctx.text("Hover"),
            }).styled(.{
                .min_width = 120,
                .padding = .{ 12, 12, 12, 12 },
                .background = .{ .theme = model.Theme.ref("SubtleFillColorSecondaryBrush") },
                .corner_radius = .{ 4, 4, 4, 4 },
            }),
        }),
        .on_image => return ctx.gridTemplate("*", "*", &.{
            ctx.image(ctx.fmt("{s}SampleMedia/valley.jpg", .{state.assets_base})).styled(.{ .max_height = 150 }),
            ctx.border(.{ .empty = {} }, .{}).styled(.{
                .width = 20,
                .height = 20,
                .margin = .{ 8, 8, 8, 8 },
                .h_align = .right,
                .v_align = .top,
                .background = .{ .theme = model.Theme.ref("ControlOnImageFillColorDefaultBrush") },
                .border_brush = .{ .theme = model.Theme.ref("ControlStrongStrokeColorDefaultBrush") },
                .border_thickness = .{ 1, 1, 1, 1 },
                .corner_radius = .{ 4, 4, 4, 4 },
            }),
        }),
        .card_default => return ctx.border(.{ .empty = {} }, .{}).styled(.{
            .width = 60,
            .height = 30,
            .background = .{ .theme = model.Theme.ref("CardBackgroundFillColorDefaultBrush") },
            .border_brush = .{ .theme = model.Theme.card_stroke },
            .border_thickness = .{ 1, 1, 1, 1 },
            .corner_radius = .{ 4, 4, 4, 4 },
        }),
        .card_smoke => return ctx.border(.{ .empty = {} }, .{}).styled(.{
            .width = 120,
            .height = 40,
            .background = .{ .theme = model.Theme.ref("CardBackgroundFillColorDefaultBrush") },
            .border_brush = .{ .theme = model.Theme.card_stroke },
            .border_thickness = .{ 1, 1, 1, 1 },
            .corner_radius = .{ 4, 4, 4, 4 },
        }),
        .layer => return ctx.border(ctx.border(.{ .empty = {} }, .{}).styled(.{
            .width = 90,
            .h_align = .right,
            .background = .{ .theme = model.Theme.ref("LayerFillColorDefaultBrush") },
            .border_brush = .{ .theme = model.Theme.card_stroke },
            .border_thickness = .{ 1, 0, 0, 0 },
        }), .{}).styled(.{
            .width = 120,
            .height = 40,
            .background = .{ .theme = model.Theme.ref("AcrylicBackgroundFillColorBaseBrush") },
            .border_brush = .{ .theme = model.Theme.card_stroke },
            .border_thickness = .{ 1, 1, 1, 1 },
            .corner_radius = .{ 8, 8, 8, 8 },
        }),
        .layer_acrylic => return ctx.grid(&.{}, &.{}, &.{
            ctx.systemBackdropElement(.{ .system_backdrop = "desktop_acrylic", .corner_radius = "8" }),
            ctx.grid(&.{}, &.{}, &.{}).styled(.{
                .width = 90,
                .h_align = .right,
                .background = .{ .theme = model.Theme.ref("LayerOnAcrylicFillColorDefaultBrush") },
                .border_brush = .{ .theme = model.Theme.card_stroke },
                .border_thickness = .{ 1, 0, 0, 0 },
            }),
        }).styled(.{
            .width = 120,
            .height = 40,
            .border_brush = .{ .theme = model.Theme.card_stroke },
            .border_thickness = .{ 1, 1, 1, 1 },
            .corner_radius = .{ 8, 8, 8, 8 },
        }),
        .mica_background => return ctx.grid(&.{}, &.{}, &.{
            ctx.systemBackdropElement(.{ .system_backdrop = "mica", .corner_radius = "8" }),
        }).styled(.{
            .width = 120,
            .height = 40,
            .background = .{ .theme = model.Theme.ref("AcrylicBackgroundFillColorBaseBrush") },
            .border_brush = .{ .theme = model.Theme.card_stroke },
            .border_thickness = .{ 1, 1, 1, 1 },
            .corner_radius = .{ 8, 8, 8, 8 },
        }),
        .acrylic_background => return ctx.grid(&.{}, &.{}, &.{}).styled(.{
            .width = 120,
            .height = 40,
            .background = .{ .theme = model.Theme.ref("AcrylicBackgroundFillColorBaseBrush") },
            .border_brush = .{ .theme = model.Theme.card_stroke },
            .border_thickness = .{ 1, 1, 1, 1 },
            .corner_radius = .{ 8, 8, 8, 8 },
        }),
        .accent_acrylic_background => return ctx.grid(&.{}, &.{}, &.{}).styled(.{
            .width = 120,
            .height = 40,
            .background = .{ .theme = model.Theme.ref("AccentAcrylicBackgroundFillColorBaseBrush") },
            .border_brush = .{ .theme = model.Theme.card_stroke },
            .border_thickness = .{ 1, 1, 1, 1 },
            .corner_radius = .{ 8, 8, 8, 8 },
        }),
        .layer_mica_alt => return ctx.grid(&.{}, &.{}, &.{
            ctx.systemBackdropElement(.{ .system_backdrop = "mica_alt", .corner_radius = "8" }),
            support.tabViewItemDemo(),
        }),
        .solid_background => return ctx.border(.{ .empty = {} }, .{}).styled(.{
            .width = 120,
            .height = 40,
            .background = .{ .theme = model.Theme.ref("GalleryBackgroundBrush") },
            .border_brush = .{ .theme = model.Theme.card_stroke },
            .border_thickness = .{ 1, 1, 1, 1 },
            .corner_radius = .{ 4, 4, 4, 4 },
        }),
        .card_stroke => return ctx.border(.{ .empty = {} }, .{}).styled(.{
            .width = 60,
            .height = 48,
            .background = .{ .theme = model.Theme.ref("CardBackgroundFillColorDefaultBrush") },
            .border_brush = .{ .theme = model.Theme.ref("CardStrokeColorDefaultBrush") },
            .corner_radius = .{ 4, 4, 4, 4 },
        }),
        .elevation_border => return ctx.button("Text", null),
        .surface_stroke => return ctx.border(.{ .empty = {} }, .{}).styled(.{
            .width = 120,
            .height = 40,
            .background = .{ .theme = model.Theme.ref("AcrylicBackgroundFillColorBaseBrush") },
            .border_brush = .{ .theme = model.Theme.surface_stroke },
            .border_thickness = .{ 1, 1, 1, 1 },
            .corner_radius = .{ 4, 4, 4, 4 },
        }),
        .divider_stroke => return ctx.border(ctx.border(.{ .empty = {} }, .{}).styled(.{
            .width = 1,
            .h_align = .center,
            .v_align = .stretch,
            .border_brush = .{ .theme = model.Theme.divider_stroke },
            .border_thickness = .{ 1, 1, 1, 1 },
        }), .{}).styled(.{
            .width = 120,
            .height = 40,
            .background = .{ .theme = model.Theme.ref("AcrylicBackgroundFillColorBaseBrush") },
            .border_brush = .{ .theme = model.Theme.surface_stroke },
            .border_thickness = .{ 1, 1, 1, 1 },
            .corner_radius = .{ 8, 8, 8, 8 },
        }),
        .focus_stroke => return ctx.border(ctx.text("Text").styled(.{ .h_align = .center, .v_align = .center }), .{}).styled(.{
            .width = 120,
            .height = 40,
            .border_brush = .{ .theme = model.Theme.ref("FocusStrokeColorOuterBrush") },
            .border_thickness = .{ 2, 2, 2, 2 },
            .corner_radius = .{ 10, 10, 10, 10 },
        }),
        .info_bar_error => return ctx.infoBarWithSeverity("Title", "This is body text. Windows 11 is faster and more intuitive.", .@"error"),
        .none => return .{ .empty = {} },
    }
}

fn highContrastView(comptime M: type, ctx: anytype, comptime wrapMsg: fn (model.Msg) M) View {
    const a = ctx.arena.allocator();
    var children = std.ArrayListUnmanaged(View).empty;
    children.append(a, ctx.text(hc_intro).styled(.{ .text_wrapping = .wrap })) catch {};
    for (data.hc_themes) |theme| {
        children.append(a, ctx.text(theme.name).styled(.{
            .apply_style = "SubtitleTextBlockStyle",
            .margin = .{ 0, theme.top_margin, 0, 0 },
        })) catch {};
        children.append(a, tileGrid(M, ctx, theme.grid, wrapMsg)) catch {};
    }
    return ctx.vstack(4, children.items).styled(.{ .margin = .{ 0, 12, 0, 0 } });
}

fn sectionView(comptime M: type, ctx: anytype, s: *const model.State, section: data.Section, comptime wrapMsg: fn (model.Msg) M) View {
    if (section.high_contrast) return highContrastView(M, ctx, wrapMsg);
    const a = ctx.arena.allocator();
    var children = std.ArrayListUnmanaged(View).empty;
    for (section.examples) |ex| {
        children.append(a, support.colorExample(ctx, ex.title, ex.description, ex.bg, ex.fg, demoView(ctx, s, ex.demo))) catch {};
        for (ex.grids) |g| children.append(a, tileGrid(M, ctx, g, wrapMsg)) catch {};
    }
    return ctx.vstack(4, children.items);
}
const ScopedSection = struct {
    state: *const model.State,
    section: data.Section,

    fn build(ctx: *zw.ui.component.ViewCtx(Msg), c: *ScopedSection) View {
        return sectionView(Msg, ctx, c.state, c.section, wrap);
    }
};

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const s = p.g;
    const sel = st.color_section.slice();
    var section = &data.sections[0];
    for (&data.sections) |*sec| {
        if (std.mem.eql(u8, sec.title, sel)) section = sec;
    }

    const bar = ctx.selectorBarSelected(
        .{
            .items = &data.section_labels,
            .on_change = ctx.payload("color-section", colorSectionMsg),
        },
        0,
    ).styled(.{ .h_align = .left, .margin = .{ -12, 0, 0, 0 } });

    var scoped_section = ScopedSection{ .state = s, .section = section.* };

    const content = ctx.scopedAuto(ScopedSection, ScopedSection.build, &scoped_section);

    const inset: f32 = if (model.isNarrow(s)) page_shell.inset_narrow else page_shell.inset_wide;
    const frame_padded = ctx.gridTemplate("*", "*", &.{content}).styled(.{
        .padding = .{ inset, 0, inset, 36 },
        .v_align = .stretch,
    });

    const body = ctx.gridTemplate("auto auto auto *", "*", &.{
        ctx.text(intro_text).styled(.{ .text_wrapping = .wrap }).at(0, 0),
        support.sampleCodePresenter(Msg, ctx, sample_code, wrap).at(1, 0),
        bar.at(2, 0),
        ctx.scrollViewer(frame_padded).styled(.{ .margin = .{ -inset, 0, -inset, -36 } }).at(3, 0),
    });
    return page_shell.itemPageFillNoScrollAs(Msg, ctx, s, "Color", "", body, wrap);
}
