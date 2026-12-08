const std = @import("std");

const zw = @import("zig_winui_reactor");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const read = model.read;
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;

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
fn appCompactMsg(v: f64) Msg {
    return .{ .app_compact_size_changed = @intFromFloat(v) };
}

fn numRow(ctx: anytype, key: []const u8, header: []const u8, value: f64, comptime make: *const fn (f64) Msg) View {
    return ctx.vstack(2, &.{
        ctx.text(ctx.fmt("{s}: {d:.0}", .{ header, value })).styled(model.secondary_style),
        ctx.sliderPayload(ctx.valueChanged(key, make)).styled(.{
            .minimum = 1,
            .maximum = 1000,
            .value = value,
            .width = 240,
            .h_align = .left,
        }),
    });
}

fn toggleRow(ctx: anytype, key: []const u8, header: []const u8, action: Msg, on: bool) View {
    _ = key;
    return ctx.vstack(2, &.{
        ctx.text(header).styled(model.secondary_style),
        ctx.toggleSwitch(action).styled(.{ .is_on = on }),
    });
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();
    var cards = std.ArrayListUnmanaged(View).empty;
    const s = p.g;

    const create_options = ctx.vstack(8, &.{
        ctx.text("Window title").styled(model.body_style),
        ctx.textBoxPayload(st.app_title.slice(), ctx.textChanged("app-title", makeAppTitle)).styled(.{ .width = 260, .placeholder_text = "Enter window title" }),
        numRow(ctx, "app-w", "Width", st.app_width, appWidthMsg),
        numRow(ctx, "app-h", "Height", st.app_height, appHeightMsg),
        numRow(ctx, "app-x", "X", st.app_x, appXMsg),
        numRow(ctx, "app-y", "Y", st.app_y, appYMsg),
    });
    cards.append(a, ce.renderAs(Msg, ctx, .{
        .header = "General usage of AppWindow",
        .description = "Create a window with a custom title, client size and position.",
        .example = ctx.button("Show window", wrap(.app_show_window)),
        .options = create_options,
        .source = "wsp.open(.configured, .{ .title = t, .width = w, .height = h, .x = x, .y = y });",
        .source_open = s.source_open,
    }, wrap)) catch {};

    cards.append(a, ce.renderAs(Msg, ctx, .{
        .header = "Centering AppWindow on screen",
        .description = "Show a window centered on the primary display's work area.",
        .example = ctx.button("Show centered sample window", wrap(.app_show_centered)),
        .source = "wsp.open(.centered, .{}); // center on primary display",
        .source_open = s.source_open,
    }, wrap)) catch {};

    const presenter_options = ctx.vstack(8, &.{
        toggleRow(ctx, "tg-always", "IsAlwaysOnTop", .app_always_on_top, st.app_always_on_top),
        toggleRow(ctx, "tg-max", "IsMaximizable", .app_maximizable, st.app_maximizable),
        toggleRow(ctx, "tg-min", "IsMinimizable", .app_minimizable, st.app_minimizable),
        toggleRow(ctx, "tg-resize", "IsResizable", .app_resizable, st.app_resizable),
        toggleRow(ctx, "tg-border", "HasBorder", .app_border, st.app_has_border),
        toggleRow(ctx, "tg-titlebar", "HasTitleBar", .app_title_bar, st.app_has_title_bar),
    });
    const note = ctx.vstack(6, &.{
        ctx.text("OverlappedPresenter is the default presenter — a standard resizable window with system buttons.").styled(model.body_style),
        ctx.infoBarWithSeverity("Warning", "For a window with a title bar (HasTitleBar = true), the window must also have a border (HasBorder = true).", .warning),
        ctx.button("Show window", wrap(.app_show_presenter)),
    });
    cards.append(a, ce.renderAs(Msg, ctx, .{
        .header = "AppWindow OverlappedPresenter",
        .description = "Toggle presenter options, then open a window to see them applied.",
        .example = note,
        .options = presenter_options,
        .source = "window.applyPresenter(.{ .always_on_top = ..., .border = ... });",
        .source_open = s.source_open,
    }, wrap)) catch {};

    const minmax_options = ctx.vstack(8, &.{
        numRow(ctx, "app-minw", "PreferredMinimumWidth", st.app_min_width, appMinWidthMsg),
        numRow(ctx, "app-minh", "PreferredMinimumHeight", st.app_min_height, appMinHeightMsg),
        numRow(ctx, "app-maxw", "PreferredMaximumWidth", st.app_max_width, appMaxWidthMsg),
        numRow(ctx, "app-maxh", "PreferredMaximumHeight", st.app_max_height, appMaxHeightMsg),
    });
    cards.append(a, ce.renderAs(Msg, ctx, .{
        .header = "AppWindow minimum / maximum size",
        .description = "When setting a maximum size, maximization is disabled for the window.",
        .example = ctx.button("Show window", wrap(.app_show_minmax)),
        .options = minmax_options,
        .source = "window.setMinSize(min_w, min_h); // + PreferredMaximum*",
        .source_open = s.source_open,
    }, wrap)) catch {};

    cards.append(a, ce.renderAs(Msg, ctx, .{
        .header = "Modal window",
        .description = "A separate top-level window kept above its owner until closed.",
        .example = ctx.vstack(6, &.{
            ctx.text("A modal window blocks interaction with its owner, unlike a ContentDialog which lives inside the same window.").styled(model.body_style),
            ctx.button("Show modal window", wrap(.app_show_modal)),
        }),
        .source = "wsp.open(.modal, .{}); // OverlappedPresenter.IsAlwaysOnTop",
        .source_open = s.source_open,
    }, wrap)) catch {};

    cards.append(a, ce.renderAs(Msg, ctx, .{
        .header = "AppWindow FullScreenPresenter",
        .description = "Cover the entire screen with an immersive, borderless window.",
        .example = ctx.vstack(6, &.{
            ctx.text("FullScreenPresenter removes the title bar and system UI. Close the window (Alt+F4) to exit.").styled(model.body_style),
            ctx.button("Show window (Fullscreen mode)", wrap(.app_show_fullscreen)),
        }),
        .source = "wsp.open(.fullscreen, .{}); // SetPresenter(FullScreen)",
        .source_open = s.source_open,
    }, wrap)) catch {};

    const compact_items = [_][]const u8{ "Small", "Medium", "Large" };
    const compact_size: usize = @intCast(@max(0, @min(2, st.app_compact_size)));
    const compact_options = ctx.vstack(8, &.{
        ctx.text(ctx.fmt("InitialSize: {s}", .{compact_items[compact_size]})).styled(model.body_style),
        ctx.sliderPayload(ctx.valueChanged("app-compact", appCompactMsg)).styled(.{ .minimum = 0, .maximum = 2, .value = @floatFromInt(st.app_compact_size), .width = 240, .h_align = .left }),
        ctx.text("Small ≈ 5%, Medium ≈ 15%, Large ≈ 25% of the display work area.").styled(model.secondary_style),
    });
    cards.append(a, ce.renderAs(Msg, ctx, .{
        .header = "AppWindow CompactOverlayPresenter",
        .description = "Picture-in-picture mode: an always-on-top window using minimal screen space.",
        .example = ctx.button("Show window (Picture-in-Picture mode)", wrap(.app_show_compact)),
        .options = compact_options,
        .source = "wsp.open(.compact, .{ .compact = size }); // SetPresenter(CompactOverlay)",
        .source_open = s.source_open,
    }, wrap)) catch {};

    return model.pageAs(Msg, ctx, s, "AppWindow", "Advanced window management: create, display, and control windows for enhanced flexibility.", cards.items, wrap);
}
