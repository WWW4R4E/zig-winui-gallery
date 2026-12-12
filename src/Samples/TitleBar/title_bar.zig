const std = @import("std");

const zw = @import("zig_winui_reactor");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const read = model.read;
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;
const sample_def = @import("../../sample_def.zig");
const nav_data = @import("../../nav_data.zig");
const title_bar_windows = @import("../../title_bar_windows.zig");

const src_configuration = @embedFile("TitleBarConfiguration.txt");
const src_drag_regions = @embedFile("TitleBarDragRegions.txt");
const src_end_to_end = @embedFile("TitleBarEndToEnd.txt");

pub const State = struct {
    send: *const fn (model.Msg) void,
    title: read.Text = read.Text.fromSlice("WinUI Gallery"),
    subtitle: read.Text = read.Text.fromSlice("Preview"),
    back: bool = false,
    pane: bool = false,
};

pub const Msg = union(enum) {
    title_changed: read.Text,
    subtitle_changed: read.Text,
    back_toggle,
    pane_toggle,
    show_drag,
    show_e2e,
    navigate_title_bar_api,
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
        .title_changed => |v| st.title = v,
        .subtitle_changed => |v| st.subtitle = v,
        .back_toggle => st.back = !st.back,
        .pane_toggle => st.pane = !st.pane,
        .show_drag => title_bar_windows.openDragRegions(),
        .show_e2e => title_bar_windows.openE2E(),
        .navigate_title_bar_api => {
            if (nav_data.indexOfTag("app_window_title_bar")) |tag| st.send(.{ .navigate = tag });
        },
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

fn makeTitle(text: []const u8) Msg {
    return .{ .title_changed = read.Text.fromSlice(text) };
}
fn makeSubtitle(text: []const u8) Msg {
    return .{ .subtitle_changed = read.Text.fromSlice(text) };
}

fn introBlock(ctx: anytype) View {
    const a = ctx.arena.allocator();
    const runs = a.alloc(zw.ui.view.RichRunSpec, 3) catch return ctx.text("");
    runs[0] = .{ .text = "For full title bar customization without using the TitleBar control, see the " };
    runs[1] = .{
        .text = "AppWindowTitleBar",
        .link = ctx.richLink("winui3gallery://item/AppWindowTitleBar", ctx.click(.navigate_title_bar_api).action.?),
    };
    runs[2] = .{ .text = " sample" };
    const paras = a.alloc(zw.ui.view.RichParagraphSpec, 1) catch return ctx.text("");
    paras[0] = .{ .runs = runs };
    return ctx.richInlineAttach(ctx.richTextBlock(.{
        .font_size = 14,
        .text_wrapping = .wrap,
    }), .{ .paragraphs = paras });
}

fn toggleRow(ctx: anytype, header: []const u8, m: Msg, on: bool) View {
    return ctx.toggleSwitchFull(.{
        .header = header,
        .is_on = on,
        .on_toggled = ctx.click(m),
    });
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();
    var cards = std.ArrayListUnmanaged(View).empty;
    const s = p.g;

    cards.append(a, introBlock(ctx)) catch {};

    const titlebar = ctx.titleBar("tb-configuration", .{
        .title = st.title.slice(),
        .subtitle = st.subtitle.slice(),
        .back_button_visible = st.back,
        .pane_toggle_visible = st.pane,
        .content = ctx.autoSuggestBox(.{
            .placeholder_text = "Search...",
            .query_icon_glyph = "\u{E721}",
        }).styled(.{ .max_width = 580, .h_align = .stretch, .v_align = .center }),
        .right_header = ctx.personPicture(.{ .initials = "JD" }).styled(.{ .width = 30, .height = 30 }),
        .icon_uri = s.icon_uri,
    });
    const sample = ctx.border(titlebar, .{}).styled(.{
        .h_align = .stretch,
        .v_align = .center,
        .height = 48,
        .background = .{ .theme = model.Theme.card_background },
        .border_brush = .{ .theme = model.Theme.surface_stroke },
        .border_thickness = .{ 1, 1, 1, 1 },
        .corner_radius_ref = zw.ui.view.ThemeRef{ .key = "OverlayCornerRadius" },
    });
    const options = ctx.vstack(12, &.{
        ctx.textBoxConfig(.{ .header = "Title", .text = st.title.slice(), .on_text_changed = ctx.textChanged("tb-title", makeTitle) }),
        ctx.textBoxConfig(.{ .header = "Subtitle", .text = st.subtitle.slice(), .on_text_changed = ctx.textChanged("tb-subtitle", makeSubtitle) }),
        toggleRow(ctx, "IsBackButtonVisible", .back_toggle, st.back),
        toggleRow(ctx, "IsPaneToggleButtonVisible", .pane_toggle, st.pane),
    }).styled(.{ .width = 240 });
    cards.append(a, ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_configuration, "header"),
        .example = sample,
        .options = options,
        .horizontal_content_alignment = .stretch,
        .substitutions = &.{
            .{ .key = "Title", .value = st.title.slice() },
            .{ .key = "Subtitle", .value = st.subtitle.slice() },
            .{ .key = "BackButtonVisibility", .value = if (st.back) "true" else "false" },
            .{ .key = "PaneToggleVisibility", .value = if (st.pane) "true" else "false" },
        },
        .source = sample_def.section(src_configuration, "xaml"),
        .source_open = s.source_open,
    }, wrap)) catch {};

    const drag_example = ctx.vstack(12, &.{
        ctx.text("Drag regions can only be observed on a real window. Click the button below to open a sample window where you can toggle TitleBar.IsDragRegion on a status badge and call RecomputeDragRegions() after dynamic content changes.").styled(.{
            .foreground = .{ .theme = model.Theme.primary_text },
            .font_size = 14,
            .h_align = .center,
            .text_alignment = .center,
            .text_wrapping = .wrap_whole_words,
        }),
        ctx.button("Show window", .show_drag).styled(.{ .h_align = .center, .apply_style = "AccentButtonStyle" }),
    }).styled(.{ .max_width = 560, .h_align = .center });
    cards.append(a, ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_drag_regions, "header"),
        .example = drag_example,
        .horizontal_content_alignment = .stretch,
        .source = sample_def.section(src_drag_regions, "xaml"),
        .source_open = s.source_open,
    }, wrap)) catch {};

    const e2e_example = ctx.vstack(12, &.{
        ctx.text("Click the button below to see an end to end sample of a TitleBar in an new window, binding some of its properties to the NavigationView and navigation frame.").styled(.{
            .foreground = .{ .theme = model.Theme.primary_text },
            .font_size = 14,
            .h_align = .center,
            .text_alignment = .center,
            .text_wrapping = .wrap_whole_words,
        }),
        ctx.button("Show window", .show_e2e).styled(.{ .h_align = .center, .apply_style = "AccentButtonStyle" }),
    }).styled(.{ .max_width = 560, .h_align = .center });
    cards.append(a, ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_end_to_end, "header"),
        .example = e2e_example,
        .horizontal_content_alignment = .stretch,
        .source = sample_def.section(src_end_to_end, "xaml"),
        .source_open = s.source_open,
    }, wrap)) catch {};

    return model.pageAs(Msg, ctx, s, "TitleBar", "An example showing how to use the default TitleBar control.", cards.items, wrap);
}
