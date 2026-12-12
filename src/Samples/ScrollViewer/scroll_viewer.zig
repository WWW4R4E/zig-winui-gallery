const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");
const RefSlot = zw.ui.ir.RefSlot;
const zoom_bridge = zw.ui.adapter.scroll_viewer_zoom;

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;

pub const State = struct {
    send: *const fn (model.Msg) void,
    zoom_factor: f64 = 4,
    zoom_min: f64 = 0.5,
    zoom_max: f64 = 10,
    zoom_mode: i32 = 1,
    h_scroll_mode: i32 = 1,
    v_scroll_mode: i32 = 1,
    h_bar_visibility: i32 = 1,
    v_bar_visibility: i32 = 1,
    zoom_tick: u64 = 0,
    window_size_tick: u64 = 0,
};

pub const Msg = union(enum) {
    zoom_mode_changed: i32,
    h_scroll_mode_changed: i32,
    v_scroll_mode_changed: i32,
    h_bar_visibility_changed: i32,
    v_bar_visibility_changed: i32,
    zoom_slider_changed: f64,
    zoom_readback: f64,
    zoom_limits_changed: struct { min: f64, max: f64 },
    scrolling_noop,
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
        .zoom_mode_changed => |v| {
            st.zoom_mode = v;
            if (v == 0) {
                st.zoom_factor = 2;
                st.zoom_tick += 1;
            }
        },
        .h_scroll_mode_changed => |v| st.h_scroll_mode = v,
        .v_scroll_mode_changed => |v| st.v_scroll_mode = v,
        .h_bar_visibility_changed => |v| st.h_bar_visibility = v,
        .v_bar_visibility_changed => |v| st.v_bar_visibility = v,
        .zoom_readback => |v| st.zoom_factor = v,
        .zoom_limits_changed => |v| {
            st.zoom_min = v.min;
            st.zoom_max = v.max;
        },
        .zoom_slider_changed => |v| {
            if (@abs(v - st.zoom_factor) > 0.001) {
                st.zoom_factor = v;
                st.zoom_tick += 1;
            }
        },
        .scrolling_noop => {},
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

const source = @embedFile("ScrollViewerSource.txt");

const auto_gl: model.GridLength = .{ .auto = {} };
const star_gl: model.GridLength = .{ .star = 1 };

fn label(ctx: anytype, text: []const u8, row: i32, span: i32, margin: [4]f32, halign: zw.ui.view.HAlign, vcenter: bool) View {
    var v = ctx.text(text).styled(model.body_style).styled(.{
        .grid_row = row,
        .grid_column = 0,
        .grid_column_span = span,
        .h_align = halign,
        .margin = margin,
    });
    if (vcenter) v = v.styled(.{ .v_align = .center });
    return v;
}
fn combo(ctx: anytype, items: []const []const u8, key: []const u8, maker: anytype, row: i32, margin: [4]f32, automation_name: []const u8) View {
    return ctx.comboBoxPayload(items, ctx.selectionChanged(key, maker)).styled(.{
        .grid_row = row,
        .grid_column = 1,
        .h_align = .stretch,
        .selected_index = 1,
        .margin = margin,
        .automation_name = automation_name,
    });
}

const ZoomCtx = struct {
    ref: *RefSlot,
    factor: f64,
};
fn zoomEffect(raw: ?*anyopaque) ?*anyopaque {
    const c: *ZoomCtx = @ptrCast(@alignCast(raw.?));
    zoom_bridge.zoomToFactor(c.ref, @floatCast(c.factor)) catch {};
    return null;
}

fn manipFill(_: model.PayloadSink, sender: ?*anyopaque, _: ?*anyopaque) Msg {
    const factor: f64 = @floatCast(model.read.scrollViewerZoomFactorOf(sender));
    return .{ .zoom_readback = factor };
}

fn viewChangedFill(_: model.PayloadSink, sender: ?*anyopaque, args: ?*anyopaque) Msg {
    if (model.read.scrollViewerIsIntermediateOf(args) orelse false) return .scrolling_noop;
    return .{ .zoom_readback = @floatCast(model.read.scrollViewerZoomFactorOf(sender)) };
}

fn scrollMode(i: i32) zw.ui.view.ScrollMode {
    return switch (i) {
        0 => .disabled,
        2 => .auto,
        else => .enabled,
    };
}

const Limits = struct { min: f64, max: f64 };
fn limitsMsg(_: model.PayloadSink, _: ?*anyopaque, args: ?*anyopaque) Msg {
    const v: *const Limits = @ptrCast(@alignCast(args.?));
    return .{ .zoom_limits_changed = .{ .min = v.min, .max = v.max } };
}
const LimitsCtx = struct {
    ref: *RefSlot,
    send: zw.ui.view.Action,
};
fn limitsEffect(raw: ?*anyopaque) ?*anyopaque {
    const c: *LimitsCtx = @ptrCast(@alignCast(raw.?));
    const obj = c.ref.obj orelse return null;
    var lim = Limits{
        .min = @floatCast(model.read.scrollViewerMinZoomFactorOf(obj)),
        .max = @floatCast(model.read.scrollViewerMaxZoomFactorOf(obj)),
    };
    _ = c.send.invoke(c.send.ctx, null, @ptrCast(&lim));
    return null;
}

fn zoomModeMsg(i: i32) Msg {
    return .{ .zoom_mode_changed = i };
}
fn hScrollModeMsg(i: i32) Msg {
    return .{ .h_scroll_mode_changed = i };
}
fn vScrollModeMsg(i: i32) Msg {
    return .{ .v_scroll_mode_changed = i };
}
fn hBarVisibilityMsg(i: i32) Msg {
    return .{ .h_bar_visibility_changed = i };
}
fn vBarVisibilityMsg(i: i32) Msg {
    return .{ .v_bar_visibility_changed = i };
}
fn zoomSliderMsg(v: f64) Msg {
    return .{ .zoom_slider_changed = v };
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();

    const s = p.g;

    const image_view = ctx.image(ctx.fmt("{s}SampleMedia/cliff.jpg", .{s.assets_base})).styled(.{
        .h_align = .left,
        .v_align = .top,
        .image_stretch = .none,
        .automation_name = "cliff",
    });

    const ref = ctx.useRef(?*RefSlot, "svw-zoom-ref", null);
    if (ref.value == null) ref.value = ctx.elementRef();

    const zoom = ctx.useRef(ZoomCtx, "svw-zoom-ctx", .{ .ref = undefined, .factor = 0 });
    zoom.value.ref = ref.value.?;
    zoom.value.factor = st.zoom_factor;
    ctx.useEffect("svw-zoom", st.zoom_tick, @ptrCast(&zoom.value), zoomEffect, null);

    const limits = ctx.useRef(LimitsCtx, "svw-limits", .{ .ref = undefined, .send = undefined });
    limits.value.ref = ref.value.?;
    limits.value.send = ctx.payloadArgs("svw-limits-send", limitsMsg);
    ctx.useEffect("svw-limits", st.window_size_tick, @ptrCast(&limits.value), limitsEffect, null);

    const hb: zw.ui.view.ScrollBarVisibility = switch (st.h_bar_visibility) {
        0 => .disabled,
        3 => .visible,
        2 => .hidden,
        else => .auto,
    };
    const vb: zw.ui.view.ScrollBarVisibility = switch (st.v_bar_visibility) {
        0 => .disabled,
        3 => .visible,
        2 => .hidden,
        else => .auto,
    };
    const viewer = ctx.ref(ctx.scrollViewerFull(image_view, .{
        .on_view_changed_intermediate = ctx.payloadArgs("svw-view", viewChangedFill),
        .on_manipulation_completed = ctx.payloadArgs("svw-manip", manipFill),
    }).styled(.{
        .width = 400,
        .height = 266,
        .h_align = .left,
        .v_align = .top,
        .is_tab_stop = true,
        .is_vertical_scroll_chaining_enabled = true,
        .scroll_horizontal_bar = hb,
        .scroll_vertical_bar = vb,
        .scroll_horizontal_mode = scrollMode(st.h_scroll_mode),
        .scroll_vertical_mode = scrollMode(st.v_scroll_mode),
        .zoom_mode = if (st.zoom_mode == 1) .enabled else .disabled,
    }), ref.value.?);

    const rows = [_]model.GridLength{ auto_gl, auto_gl, auto_gl, auto_gl, auto_gl, auto_gl, auto_gl, auto_gl };
    const cols = [_]model.GridLength{ auto_gl, star_gl };
    const options = ctx.gridFull(&rows, &cols, &.{
        label(ctx, "ZoomMode", 0, 1, .{ 0, 0, 10, 0 }, .left, true),
        combo(ctx, &.{ "Disabled", "Enabled" }, "svw-zoom", zoomModeMsg, 0, .{ 0, 0, 0, 0 }, "zoom mode"),
        ctx.sliderPayload(ctx.valueChanged("svw-zoom-slider", zoomSliderMsg)).styled(.{
            .grid_row = 1,
            .grid_column_span = 2,
            .margin = .{ 0, 10, 0, 0 },
            .header = "Zoom",
            .minimum = st.zoom_min,
            .maximum = st.zoom_max,
            .value = st.zoom_factor,
            .is_enabled = st.zoom_mode == 1,
        }),
        label(ctx, "ScrollMode", 2, 2, .{ 0, 12, 0, 12 }, .center, false),
        label(ctx, "Horizontal", 3, 1, .{ 0, 0, 10, 0 }, .left, true),
        combo(ctx, &.{ "Disabled", "Enabled", "Auto" }, "svw-hsm", hScrollModeMsg, 3, .{ 0, 0, 0, 0 }, "horizontal scroll mode"),
        label(ctx, "Vertical", 4, 1, .{ 0, 8, 10, 0 }, .left, true),
        combo(ctx, &.{ "Disabled", "Enabled", "Auto" }, "svw-vsm", vScrollModeMsg, 4, .{ 0, 8, 0, 0 }, "vertical scroll mode"),
        label(ctx, "ScrollbarVisibility", 5, 2, .{ 0, 20, 0, 12 }, .center, false),
        label(ctx, "Horizontal", 6, 1, .{ 0, 0, 10, 0 }, .left, true),
        combo(ctx, &.{ "Disabled", "Auto", "Hidden", "Visible" }, "svw-hsbv", hBarVisibilityMsg, 6, .{ 0, 0, 0, 0 }, "horizontal scroll bar visibility"),
        label(ctx, "Vertical", 7, 1, .{ 0, 8, 10, 0 }, .left, true),
        combo(ctx, &.{ "Disabled", "Auto", "Hidden", "Visible" }, "svw-vsbv", vBarVisibilityMsg, 7, .{ 0, 8, 0, 0 }, "vertical scroll bar visibility"),
    }, .{}).styled(.{ .min_width = 200 });

    const cards = a.alloc(View, 1) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source, "header"),
        .example = viewer,
        .options = options,
        .source = sample_def.section(source, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    return model.pageAs(Msg, ctx, s, "ScrollViewer", "A ScrollViewer lets a user scroll, pan, and zoom to see content that's larger than the viewable area. Many content controls, like ListView, have ScrollViewers built into their control templates to provide automatic scrolling.", cards, wrap);
}
