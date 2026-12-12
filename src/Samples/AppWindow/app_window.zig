const std = @import("std");

const zw = @import("zig_winui_reactor");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const read = model.read;
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;
const sample_def = @import("../../sample_def.zig");
const wsp = @import("../../windowing_support.zig");

const src_creating = @embedFile("AppWindowCreating.txt");
const src_centering = @embedFile("AppWindowCentering.txt");
const src_overlapped = @embedFile("AppWindowOverlapped.txt");
const src_minmax = @embedFile("AppWindowMinMax.txt");
const src_modal = @embedFile("AppWindowModal.txt");
const src_fullscreen = @embedFile("AppWindowFullscreen.txt");
const src_compact = @embedFile("AppWindowCompactOverlay.txt");

pub const State = struct {
    send: *const fn (model.Msg) void,
    app_title: read.Text = read.Text.fromSlice("This is a title"),
    app_width: f64 = 800,
    app_height: f64 = 500,
    app_x: f64 = 50,
    app_y: f64 = 50,
    app_always_on_top: bool = false,
    app_maximizable: bool = true,
    app_minimizable: bool = true,
    app_resizable: bool = true,
    app_has_border: bool = true,
    app_has_title_bar: bool = true,
    app_min_width: f64 = 400,
    app_min_height: f64 = 400,
    app_max_width: f64 = 1000,
    app_max_height: f64 = 1000,
    app_compact_size: i32 = 0,
};

pub const Msg = union(enum) {
    app_title_changed: read.Text,
    app_width_changed: f64,
    app_height_changed: f64,
    app_x_changed: f64,
    app_y_changed: f64,
    app_always_on_top,
    app_maximizable,
    app_minimizable,
    app_resizable,
    app_border,
    app_title_bar,
    app_min_width_changed: f64,
    app_min_height_changed: f64,
    app_max_width_changed: f64,
    app_max_height_changed: f64,
    app_compact_size_changed: i32,
    show_window,
    show_centered,
    show_presenter,
    show_minmax,
    show_modal,
    show_fullscreen,
    show_compact,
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
        .app_title_changed => |v| st.app_title = v,
        .app_width_changed => |v| st.app_width = v,
        .app_height_changed => |v| st.app_height = v,
        .app_x_changed => |v| st.app_x = v,
        .app_y_changed => |v| st.app_y = v,
        .app_always_on_top => st.app_always_on_top = !st.app_always_on_top,
        .app_maximizable => st.app_maximizable = !st.app_maximizable,
        .app_minimizable => st.app_minimizable = !st.app_minimizable,
        .app_resizable => st.app_resizable = !st.app_resizable,
        .app_border => {
            st.app_has_border = !st.app_has_border;
            if (!st.app_has_border) st.app_has_title_bar = false;
        },
        .app_title_bar => {
            st.app_has_title_bar = !st.app_has_title_bar;
            if (st.app_has_title_bar) st.app_has_border = true;
        },
        .app_min_width_changed => |v| st.app_min_width = v,
        .app_min_height_changed => |v| st.app_min_height = v,
        .app_max_width_changed => |v| st.app_max_width = v,
        .app_max_height_changed => |v| st.app_max_height = v,
        .app_compact_size_changed => |v| st.app_compact_size = v,
        .show_window => wsp.open(.configured, .{
            .title = st.app_title.slice(),
            .body = "",
            .content_kind = .creating,
            .width = @intFromFloat(st.app_width),
            .height = @intFromFloat(st.app_height),
            .x = @intFromFloat(st.app_x),
            .y = @intFromFloat(st.app_y),
        }),
        .show_centered => wsp.open(.centered, .{
            .title = "Centered sample window",
            .body = "",
            .content_kind = .centered,
        }),
        .show_presenter => wsp.open(.presenter, .{
            .title = "OverlappedPresenter demo",
            .body = "",
            .content_kind = .presenter,
            .always_on_top = st.app_always_on_top,
            .maximizable = st.app_maximizable,
            .minimizable = st.app_minimizable,
            .resizable = st.app_resizable,
            .border = st.app_has_border,
            .title_bar = st.app_has_title_bar,
        }),
        .show_minmax => wsp.open(.minmax, .{
            .title = "Minimum / maximum size",
            .body = "",
            .content_kind = .minmax,
            .min_w = @intFromFloat(st.app_min_width),
            .min_h = @intFromFloat(st.app_min_height),
            .max_w = @intFromFloat(st.app_max_width),
            .max_h = @intFromFloat(st.app_max_height),
        }),
        .show_modal => wsp.open(.modal, .{
            .title = "Modal window",
            .body = "",
            .content_kind = .modal,
        }),
        .show_fullscreen => wsp.open(.fullscreen, .{
            .title = "Full screen",
            .body = "",
            .content_kind = .fullscreen,
        }),
        .show_compact => wsp.open(.compact, .{
            .no_title = true,
            .body = "",
            .content_kind = .compact,
            .compact = st.app_compact_size,
        }),
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

fn makeAppTitle(text: []const u8) Msg {
    return .{ .app_title_changed = read.Text.fromSlice(text) };
}
fn appWidthMsg(v: f64) Msg {
    return .{ .app_width_changed = v };
}
fn appHeightMsg(v: f64) Msg {
    return .{ .app_height_changed = v };
}
fn appXMsg(v: f64) Msg {
    return .{ .app_x_changed = v };
}
fn appYMsg(v: f64) Msg {
    return .{ .app_y_changed = v };
}
fn appMinWidthMsg(v: f64) Msg {
    return .{ .app_min_width_changed = v };
}
fn appMinHeightMsg(v: f64) Msg {
    return .{ .app_min_height_changed = v };
}
fn appMaxWidthMsg(v: f64) Msg {
    return .{ .app_max_width_changed = v };
}
fn appMaxHeightMsg(v: f64) Msg {
    return .{ .app_max_height_changed = v };
}
fn appCompactMsg(v: i32) Msg {
    return .{ .app_compact_size_changed = v };
}

const NumPlacement = enum { inline_mode, compact, hidden };

fn numBox(ctx: anytype, key: []const u8, header: []const u8, value: f64, min: f64, max: f64, small: f64, large: ?f64, placement: NumPlacement, comptime make: *const fn (f64) Msg) View {
    return ctx.numberBox(.{
        .header = header,
        .value = value,
        .minimum = min,
        .maximum = max,
        .small_change = small,
        .large_change = large,
        .spin_button_placement = switch (placement) {
            .inline_mode => .@"inline",
            .compact => .compact,
            .hidden => .hidden,
        },
        .on_value_changed = ctx.valueChanged(key, make),
    });
}

fn semiBold(ctx: anytype, text: []const u8) View {
    return ctx.text(text).styled(.{
        .foreground = .{ .theme = model.Theme.primary_text },
        .font_size = 14,
        .font_weight = 600,
    });
}

fn body(ctx: anytype, text: []const u8) View {
    return ctx.text(text).styled(.{
        .foreground = .{ .theme = model.Theme.primary_text },
        .font_size = 14,
        .text_wrapping = .wrap,
    });
}

fn toggleRow(ctx: anytype, header: []const u8, action: Msg, on: bool, tip: []const u8) View {
    return ctx.toggleSwitchFull(.{
        .header = header,
        .is_on = on,
        .on_content = "true",
        .off_content = "false",
        .on_toggled = ctx.click(action),
    }).styled(.{ .tool_tip = tip });
}

const warning_runs = [_]zw.ui.view.RichRunSpec{
    .{ .text = "For an " },
    .{ .text = "AppWindow", .semi_bold = true },
    .{ .text = " with " },
    .{ .text = "OverlappedPresenter", .semi_bold = true },
    .{ .text = ", if the title bar (" },
    .{ .text = "HasTitleBar = true", .semi_bold = true },
    .{ .text = ") is enabled, the window must have a border (" },
    .{ .text = "HasBorder = true", .semi_bold = true },
    .{ .text = "). Setting " },
    .{ .text = "HasBorder", .semi_bold = true },
    .{ .text = " to " },
    .{ .text = "false", .semi_bold = true },
    .{ .text = " while " },
    .{ .text = "HasTitleBar", .semi_bold = true },
    .{ .text = " is " },
    .{ .text = "true", .semi_bold = true },
    .{ .text = " will result in a fatal error." },
};
const warning_paras = [_]zw.ui.view.RichParagraphSpec{.{ .runs = &warning_runs }};

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();
    var cards = std.ArrayListUnmanaged(View).empty;
    const s = p.g;

    cards.append(a, ctx.text("General usage of AppWindow").styled(.{
        .apply_style = "SubtitleHeadingTextBlockStyle",
        .foreground = .{ .theme = model.Theme.primary_text },
        .font_size = 20,
        .font_weight = 600,
        .margin = .{ 0, 16, 0, -16 },
    })) catch {};

    const creating_options = ctx.vstack(8, &.{
        semiBold(ctx, "Window title"),
        ctx.textBoxFull(.{
            .value = st.app_title.slice(),
            .placeholder_text = "Enter window title",
            .on_text_changed = ctx.textChanged("app-title", makeAppTitle),
            .h_align = .stretch,
        }),
        semiBold(ctx, "Window size"),
        ctx.hstack(0, &.{
            numBox(ctx, "app-w", "Width", st.app_width, 200, 1000, 10, 100, .inline_mode, appWidthMsg).styled(.{ .width = 144 }),
            numBox(ctx, "app-h", "Height", st.app_height, 200, 700, 10, 100, .inline_mode, appHeightMsg).styled(.{ .width = 144, .margin = .{ 8, 0, 0, 0 } }),
        }),
        semiBold(ctx, "Window postion"),
        ctx.hstack(0, &.{
            numBox(ctx, "app-x", "X", st.app_x, 0, 800, 10, 100, .inline_mode, appXMsg).styled(.{ .width = 144 }),
            numBox(ctx, "app-y", "Y", st.app_y, 0, 300, 10, 100, .inline_mode, appYMsg).styled(.{ .width = 144, .margin = .{ 8, 0, 0, 0 } }),
        }),
    });
    cards.append(a, ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_creating, "header"),
        .example = ctx.button("Show window", .show_window),
        .options = creating_options,
        .substitutions = &.{
            .{ .key = "WindowTitle", .value = st.app_title.slice() },
            .{ .key = "Width", .value = ctx.fmt("{d}", .{@as(i64, @intFromFloat(st.app_width))}) },
            .{ .key = "Height", .value = ctx.fmt("{d}", .{@as(i64, @intFromFloat(st.app_height))}) },
            .{ .key = "X", .value = ctx.fmt("{d}", .{@as(i64, @intFromFloat(st.app_x))}) },
            .{ .key = "Y", .value = ctx.fmt("{d}", .{@as(i64, @intFromFloat(st.app_y))}) },
        },
        .source = sample_def.section(src_creating, "c#"),
        .source_open = s.source_open,
    }, wrap)) catch {};

    cards.append(a, ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_centering, "header"),
        .example = ctx.button("Show centered sample window", .show_centered),
        .source = sample_def.section(src_centering, "c#"),
        .source_open = s.source_open,
    }, wrap)) catch {};

    cards.append(a, ctx.text("AppWindow Presenters").styled(.{
        .apply_style = "SubtitleHeadingTextBlockStyle",
        .foreground = .{ .theme = model.Theme.primary_text },
        .font_size = 20,
        .font_weight = 600,
        .margin = .{ 0, 24, 0, -16 },
    })) catch {};

    const presenter_options = ctx.vstack(8, &.{
        toggleRow(ctx, "IsAlwaysOnTop", .app_always_on_top, st.app_always_on_top, "Keeps the window above all other windows when enabled."),
        toggleRow(ctx, "IsMaximizable", .app_maximizable, st.app_maximizable, "Controls the visibility and enable state of the maximize button."),
        toggleRow(ctx, "IsMinimizable", .app_minimizable, st.app_minimizable, "Controls the visibility and enable state of the minimize button."),
        toggleRow(ctx, "IsResizable", .app_resizable, st.app_resizable, "Allows resizing the window by dragging its edges."),
        toggleRow(ctx, "HasBorder", .app_border, st.app_has_border, "Determines if the window has a visible outer border."),
        toggleRow(ctx, "HasTitleBar", .app_title_bar, st.app_has_title_bar, "Specifies whether the window includes a system title bar."),
    });
    const presenter_example = ctx.vstack(8, &.{
        body(ctx, "OverlappedPresenter is the default presenter for AppWindow, providing a standard resizable window with system buttons. It is used for typical app windows and can be customized to control resizing and button visibility."),
        ctx.infoBarWith("Warning", "", .{
            .severity = .warning,
            .is_open = true,
            .is_closable = false,
            .content = ctx.richInlineAttach(ctx.richTextBlock(.{ .text_wrapping = .wrap }), .{
                .paragraphs = &warning_paras,
            }).styled(.{ .margin = .{ 0, -16, 16, 16 } }),
        }),
        ctx.button("Show window", .show_presenter),
    });
    cards.append(a, ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_overlapped, "header"),
        .example = presenter_example,
        .options = presenter_options,
        .substitutions = &.{
            .{ .key = "IsAlwaysOnTop", .value = if (st.app_always_on_top) "true" else "false" },
            .{ .key = "IsMaximizable", .value = if (st.app_maximizable) "true" else "false" },
            .{ .key = "IsMinimizable", .value = if (st.app_minimizable) "true" else "false" },
            .{ .key = "IsResizable", .value = if (st.app_resizable) "true" else "false" },
            .{ .key = "HasBorder", .value = if (st.app_has_border) "true" else "false" },
            .{ .key = "HasTitleBar", .value = if (st.app_has_title_bar) "true" else "false" },
        },
        .source = sample_def.section(src_overlapped, "c#"),
        .source_open = s.source_open,
    }, wrap)) catch {};

    const minmax_options = ctx.vstack(8, &.{
        numBox(ctx, "app-minw", "PreferredMinimumWidth", st.app_min_width, 0, 100000, 1, null, .inline_mode, appMinWidthMsg),
        numBox(ctx, "app-minh", "PreferredMinimumHeight", st.app_min_height, 0, 100000, 1, null, .inline_mode, appMinHeightMsg),
        numBox(ctx, "app-maxw", "PreferredMaximumWidth", st.app_max_width, 0, 100000, 1, null, .inline_mode, appMaxWidthMsg),
        numBox(ctx, "app-maxh", "PreferredMaximumHeight", st.app_max_height, 0, 100000, 1, null, .inline_mode, appMaxHeightMsg),
    });
    cards.append(a, ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_minmax, "header"),
        .example = ctx.vstack(8, &.{
            body(ctx, "The minimum and maximum width and height can be set on an AppWindow. When setting the maximum width or height, it's recommended to disable the window maximization."),
            ctx.button("Show window", .show_minmax),
        }),
        .options = minmax_options,
        .source = sample_def.section(src_minmax, "c#"),
        .source_open = s.source_open,
    }, wrap)) catch {};

    cards.append(a, ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_modal, "header"),
        .example = ctx.vstack(0, &.{
            body(ctx, "A modal window is a separate window that blocks interaction with its owner window until it is closed, often used for critical actions like confirmations, authentication, or settings. Unlike a ContentDialog, which is a lightweight pop-up within the same window, a modal window is a fully independent window, making it suitable for multi-window applications or scenarios requiring more flexibility in layout and behavior."),
            ctx.button("Show modal window", .show_modal).styled(.{ .margin = .{ 0, 8, 0, 0 } }),
        }),
        .source = sample_def.section(src_modal, "c#"),
        .source_open = s.source_open,
    }, wrap)) catch {};

    cards.append(a, ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_fullscreen, "header"),
        .example = ctx.vstack(8, &.{
            body(ctx, "The FullScreenPresenter makes an AppWindow cover the entire screen, removing the title bar and system UI to create an immersive experience. To ensure usability, an exit mechanism, such as handling the Escape key or close button, should be included, and fullscreen mode should be used in scenarios like media playback or focused tasks."),
            ctx.button("Show window (Fullscreen mode)", .show_fullscreen),
        }),
        .source = sample_def.section(src_fullscreen, "c#"),
        .source_open = s.source_open,
    }, wrap)) catch {};

    const compact_items = [_][]const u8{ "Small", "Medium", "Large" };
    const compact_size: usize = @intCast(@max(0, @min(2, st.app_compact_size)));
    const descriptions = [_][]const u8{
        "Small: Window size is approximately 5% of the display's work area.",
        "Medium: Window size is approximately 15% of the display's work area.",
        "Large: Window size is approximately 25% of the display's work area.",
    };
    const compact_options = ctx.vstack(8, &.{
        ctx.comboBoxWithPayload(&compact_items, ctx.selectionChanged("app-compact", appCompactMsg), .{ .header = "InitialSize" }).styled(.{ .width = 150, .selected_index = @intCast(compact_size) }),
        ctx.text(descriptions[compact_size]).styled(.{
            .foreground = .{ .theme = model.Theme.primary_text },
            .font_size = 14,
            .width = 250,
            .text_wrapping = .wrap,
        }),
    });
    cards.append(a, ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_compact, "header"),
        .example = ctx.vstack(8, &.{
            body(ctx, "CompactOverlayPresenter (Picture-in-Picture mode) keeps an AppWindow always on top while using minimal screen space. To ensure a good user experience, the window should have a small yet functional size (e.g., for media players or floating tools)."),
            ctx.button("Show window (Picture-in-Picture mode)", .show_compact),
        }),
        .options = compact_options,
        .substitutions = &.{
            .{ .key = "InitialSize", .value = compact_items[compact_size] },
        },
        .source = sample_def.section(src_compact, "c#"),
        .source_open = s.source_open,
    }, wrap)) catch {};

    return model.pageAs(Msg, ctx, s, "AppWindow", "A flexible, customizable window management system for app development.", cards.items, wrap);
}
