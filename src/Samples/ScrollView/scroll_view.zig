const std = @import("std");

const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");
const RefSlot = zw.ui.ir.RefSlot;
const scroll = zw.ui.adapter.scroll_view_scroll;
const zoom = zw.ui.adapter.scroll_view_zoom;

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;
const anim_support = @import("../../SampleSupport/scroll_view_animation.zig");

pub const State = struct {
    send: *const fn (model.Msg) void,
    zoom_mode: i32 = 0,
    zoom_factor: f64 = 4,
    h_scroll_mode: i32 = 2,
    v_scroll_mode: i32 = 2,
    h_bar_visibility: i32 = 0,
    v_bar_visibility: i32 = 0,
    vertical_velocity: f64 = 30,
    animation: i32 = 0,
    animation_duration: f64 = 1500,
    zoom_tick: u64 = 0,
    velocity_tick: u64 = 0,
    scroll_tick: u64 = 0,
};

pub const Msg = union(enum) {
    zoom_mode_changed: i32,
    zoom_factor_changed: f64,
    h_scroll_mode_changed: i32,
    v_scroll_mode_changed: i32,
    h_bar_visibility_changed: i32,
    v_bar_visibility_changed: i32,
    vertical_velocity_changed: f64,
    animation_changed: i32,
    animation_duration_changed: f64,
    scroll_cmd,
    anim_event: i32,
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
        .zoom_mode_changed => |v| st.zoom_mode = v,
        .zoom_factor_changed => |v| {
            st.zoom_factor = v;
            st.zoom_tick += 1;
        },
        .h_scroll_mode_changed => |v| st.h_scroll_mode = v,
        .v_scroll_mode_changed => |v| st.v_scroll_mode = v,
        .h_bar_visibility_changed => |v| st.h_bar_visibility = v,
        .v_bar_visibility_changed => |v| st.v_bar_visibility = v,
        .vertical_velocity_changed => |v| {
            if (st.vertical_velocity != v) {
                st.vertical_velocity = v;
                st.velocity_tick += 1;
            }
        },
        .animation_changed => |v| st.animation = v,
        .animation_duration_changed => |v| st.animation_duration = v,
        .scroll_cmd => st.scroll_tick += 1,
        .anim_event => |id| {
            _ = id;
        },
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

const source1 = @embedFile("ScrollViewSource1.txt");
const source2 = @embedFile("ScrollViewSource2.txt");
const source3 = @embedFile("ScrollViewSource3.txt");

const auto_gl: model.GridLength = .{ .auto = {} };
const star_gl: model.GridLength = .{ .star = 1 };

fn label(ctx: anytype, text: []const u8, row: i32, col: i32, span: i32, halign: zw.ui.view.HAlign) View {
    return ctx.text(text).styled(model.body_style).styled(.{
        .grid_row = row,
        .grid_column = col,
        .grid_column_span = span,
        .h_align = halign,
        .v_align = .center,
    });
}
fn combo(ctx: anytype, items: []const []const u8, key: []const u8, maker: anytype, default_index: i32, row: i32, automation_name: []const u8) View {
    return ctx.comboBoxPayload(items, ctx.selectionChanged(key, maker)).styled(.{
        .grid_row = row,
        .grid_column = 1,
        .h_align = .stretch,
        .selected_index = default_index,
        .automation_name = automation_name,
    });
}
fn numBox(ctx: anytype, cfg: zw.ui.component.NumberBoxConfig, row: i32, automation_name: []const u8) View {
    return ctx.numberBox(cfg).styled(.{
        .grid_row = row,
        .grid_column = 1,
        .h_align = .stretch,
        .automation_name = automation_name,
    });
}
fn optionsGrid(ctx: anytype, rows: []const model.GridLength, cols: []const model.GridLength, kids: []const View, min_width: f64) View {
    var g = ctx.gridFull(rows, cols, kids, .{});
    g.grid.row_spacing = 16;
    g.grid.column_spacing = 12;
    return g.styled(.{ .min_width = min_width });
}

const ZoomCtx = struct {
    ref: *RefSlot,
    tick: u64,
    factor: f64,
};
fn zoomEffect(raw: ?*anyopaque) ?*anyopaque {
    const c: *ZoomCtx = @ptrCast(@alignCast(raw.?));
    if (c.tick == 0) {
        zoom.zoomTo(c.ref, 4, .{}) catch {};
    } else {
        zoom.zoomTo(c.ref, @floatCast(c.factor), null) catch {};
    }
    return null;
}

fn velocityWriteMsg(_: model.PayloadSink, _: ?*anyopaque, args: ?*anyopaque) Msg {
    const v: *const f64 = @ptrCast(@alignCast(args.?));
    return .{ .vertical_velocity_changed = v.* };
}
const VelocityCtx = struct {
    ref: *RefSlot,
    send: zw.ui.view.Action,
    tick: u64,
    velocity: f64,
    prev_velocity: f64,
};
fn velocityEffect(raw: ?*anyopaque) ?*anyopaque {
    const c: *VelocityCtx = @ptrCast(@alignCast(raw.?));
    const ref = c.ref;
    if (c.tick == 0) return null;

    const cancel: scroll.ScrollOptions = .{ .animation_mode = 0, .snap_points_mode = 1 };
    scroll.scrollBy(ref, 0, 0, cancel) catch {};

    var v = c.velocity;
    const offset = scroll.verticalOffset(ref) orelse 0;
    const height = scroll.scrollableHeight(ref) orelse 0;
    if (v <= 30 and v >= -30) {
        if (v < c.prev_velocity) {
            v = if (offset == 0) 30 else -30;
        } else {
            v = if (offset == height) -30 else 30;
        }
    } else if (v < 30 and offset == 0) {
        v = 30;
    } else if (v > 30 and offset == height) {
        v = -30;
    }
    c.prev_velocity = c.velocity;
    if (v != c.velocity) {
        var write = v;
        _ = c.send.invoke(c.send.ctx, null, @ptrCast(&write));
    }
    const inertia: scroll.ScrollOptions = .{ .animation_mode = 2, .snap_points_mode = 0 };
    scroll.addScrollVelocity(ref, .{ .X = 0, .Y = @floatCast(v) }, inertia) catch {};
    return null;
}

const ScrollCtx = struct {
    ref: *RefSlot,
    tick: u64,
};
fn scrollEffect(raw: ?*anyopaque) ?*anyopaque {
    const c: *ScrollCtx = @ptrCast(@alignCast(raw.?));
    if (c.tick == 0) return null;
    const height = scroll.scrollableHeight(c.ref) orelse 0;
    const offset = scroll.verticalOffset(c.ref) orelse 0;
    const target = scroll.targetVerticalOffset(height, offset);
    const h = model.read.scrollViewHorizontalOffsetOf(c.ref.obj);
    scroll.scrollTo(c.ref, h, target, .{}) catch {};
    return null;
}

const AnimActionCtx = struct {
    inner: zw.ui.view.Action,
    ref: *RefSlot,
    kind: anim_support.Kind,
    duration_ms: f64,
};
fn animThunk(raw: *anyopaque, sender: ?*anyopaque, args: ?*anyopaque) callconv(.winapi) u32 {
    const c: *AnimActionCtx = @ptrCast(@alignCast(raw));
    anim_support.customize(args, c.ref, c.kind, c.duration_ms);
    return c.inner.invoke(c.inner.ctx, sender, args);
}
fn animFill(_: model.PayloadSink, _: ?*anyopaque, args: ?*anyopaque) Msg {
    return .{ .anim_event = model.read.scrollAnimationCorrelationIdOf(args) orelse -1 };
}

fn zoomModeMsg(i: i32) Msg {
    return .{ .zoom_mode_changed = i };
}
fn zoomFactorMsg(v: f64) Msg {
    return .{ .zoom_factor_changed = v };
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
fn verticalVelocityMsg(v: f64) Msg {
    return .{ .vertical_velocity_changed = v };
}
fn animationMsg(i: i32) Msg {
    return .{ .animation_changed = i };
}
fn animationDurationMsg(v: f64) Msg {
    return .{ .animation_duration_changed = v };
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();
    const s = p.g;
    const cards = a.alloc(View, 3) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);

    const anim_kind: anim_support.Kind = switch (st.animation) {
        1 => .accordion,
        2 => .teleportation,
        else => .default,
    };

    const image1 = ctx.image(ctx.fmt("{s}SampleMedia/cliff.jpg", .{s.assets_base})).styled(.{
        .image_stretch = .uniform,
        .h_align = .center,
        .v_align = .center,
        .automation_name = "cliff",
    });
    const v1_ref = ctx.useRef(?*RefSlot, "sv1-zoom-ref", null);
    if (v1_ref.value == null) v1_ref.value = ctx.elementRef();
    const zoom_ctx = ctx.useRef(ZoomCtx, "sv1-zoom-ctx", .{ .ref = undefined, .tick = 0, .factor = 0 });
    zoom_ctx.value.ref = v1_ref.value.?;
    zoom_ctx.value.tick = st.zoom_tick;
    zoom_ctx.value.factor = st.zoom_factor;
    ctx.useEffect("sv1-zoom", st.zoom_tick, @ptrCast(&zoom_ctx.value), zoomEffect, null);
    const sv1 = ctx.ref(ctx.scrollView(image1, .{
        .content_orientation = .none,
        .zoom_mode = if (st.zoom_mode == 0) .enabled else .disabled,
        .horizontal_scroll_mode = @enumFromInt(st.h_scroll_mode),
        .vertical_scroll_mode = @enumFromInt(st.v_scroll_mode),
        .horizontal_scroll_bar_visibility = switch (st.h_bar_visibility) {
            1 => .visible,
            2 => .hidden,
            else => .auto,
        },
        .vertical_scroll_bar_visibility = switch (st.v_bar_visibility) {
            1 => .visible,
            2 => .hidden,
            else => .auto,
        },
    }).styled(.{ .width = 400, .height = 266, .h_align = .left, .v_align = .top, .is_tab_stop = true }), v1_ref.value.?);
    const desc1 = ctx.text("This ScrollView allows horizontal and vertical scrolling, as well as zooming. Change the settings on the right to alter those capabilities or the built-in scrollbars' visibility.").styled(model.body_style).styled(.{ .text_wrapping = .wrap });
    const rows1 = [_]model.GridLength{ auto_gl, auto_gl, auto_gl, auto_gl, auto_gl, auto_gl, auto_gl, auto_gl };
    const cols = [_]model.GridLength{ auto_gl, star_gl };
    const options1 = optionsGrid(ctx, &rows1, &cols, &.{
        label(ctx, "ZoomMode", 0, 0, 1, .left),
        combo(ctx, &.{ "Enabled", "Disabled" }, "sv-zoom-mode", zoomModeMsg, 0, 0, "zoom mode"),
        label(ctx, "ZoomFactor", 1, 0, 1, .left),
        numBox(ctx, .{
            .value = st.zoom_factor,
            .minimum = 0.1,
            .maximum = 10,
            .small_change = 1,
            .large_change = 10,
            .spin_button_placement = .@"inline",
            .number_formatter = "0.1,2,1",
            .on_value_changed = ctx.valueChanged("sv-zoom-factor", zoomFactorMsg),
        }, 1, "zoom factor"),
        label(ctx, "ScrollMode", 2, 0, 2, .center),
        label(ctx, "Horizontal", 3, 0, 1, .left),
        combo(ctx, &.{ "Enabled", "Disabled", "Auto" }, "sv-hsm", hScrollModeMsg, 2, 3, "horizontal scroll mode"),
        label(ctx, "Vertical", 4, 0, 1, .left),
        combo(ctx, &.{ "Enabled", "Disabled", "Auto" }, "sv-vsm", vScrollModeMsg, 2, 4, "vertical scroll mode"),
        label(ctx, "ScrollbarVisibility", 5, 0, 2, .center),
        label(ctx, "Horizontal", 6, 0, 1, .left),
        combo(ctx, &.{ "Auto", "Visible", "Hidden" }, "sv-hsbv", hBarVisibilityMsg, 0, 6, "horizontal scroll bar visibility"),
        label(ctx, "Vertical", 7, 0, 1, .left),
        combo(ctx, &.{ "Auto", "Visible", "Hidden" }, "sv-vsbv", vBarVisibilityMsg, 0, 7, "vertical scroll bar visibility"),
    }, 200);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source1, "header"),
        .example = ctx.vstack(16, &.{ desc1, sv1 }),
        .options = options1,
        .source = sample_def.section(source1, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    const velocity_names = [_][]const u8{ "grapes", "rainier", "sunset", "treetops", "valley", "cliff" };
    var pictures2 = std.ArrayListUnmanaged(View).empty;
    for (velocity_names) |name| pictures2.append(a, ctx.image(ctx.fmt("{s}SampleMedia/{s}.jpg", .{ s.assets_base, name }))
        .styled(.{ .image_stretch = .uniform, .automation_name = name })) catch {};
    const v2_ref = ctx.useRef(?*RefSlot, "sv2-scroll-ref", null);
    if (v2_ref.value == null) v2_ref.value = ctx.elementRef();
    const velocity_ctx = ctx.useRef(VelocityCtx, "sv2-velocity-ctx", .{ .ref = undefined, .send = undefined, .tick = 0, .velocity = 0, .prev_velocity = 30 });
    velocity_ctx.value.ref = v2_ref.value.?;
    velocity_ctx.value.send = ctx.payloadArgs("sv2-velocity-write", velocityWriteMsg);
    velocity_ctx.value.tick = st.velocity_tick;
    velocity_ctx.value.velocity = st.vertical_velocity;
    ctx.useEffect("sv2-velocity", st.velocity_tick, @ptrCast(&velocity_ctx.value), velocityEffect, null);
    const sv2 = ctx.ref(ctx.scrollView(ctx.vstack(0, pictures2.items), .{}).styled(.{ .width = 400, .height = 300, .h_align = .left, .v_align = .top, .is_tab_stop = true }), v2_ref.value.?);
    const desc2 = ctx.text("Set the vertical velocity to a value greater than 30 to scroll down, or a value smaller than -30 to scroll up at a constant speed.").styled(model.body_style).styled(.{ .text_wrapping = .wrap });
    const rows2 = [_]model.GridLength{auto_gl};
    const options2 = optionsGrid(ctx, &rows2, &cols, &.{
        label(ctx, "Vertical velocity", 0, 0, 1, .left),
        numBox(ctx, .{
            .value = st.vertical_velocity,
            .minimum = -200,
            .maximum = 200,
            .small_change = 10,
            .large_change = 30,
            .spin_button_placement = .@"inline",
            .on_value_changed = ctx.valueChanged("sv-velocity", verticalVelocityMsg),
        }, 0, "vertical velocity"),
    }, 200);
    cards[1] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source2, "header"),
        .example = ctx.vstack(16, &.{ desc2, sv2 }),
        .options = options2,
        .source = sample_def.section(source2, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    const animation_files = [_][]const u8{
        "LandscapeImage1.jpg", "LandscapeImage2.jpg", "LandscapeImage3.jpg", "LandscapeImage4.jpg",
        "LandscapeImage5.jpg", "LandscapeImage6.jpg", "LandscapeImage7.jpg", "LandscapeImage8.jpg",
    };
    const animation_names = [_][]const u8{ "leaves", "carousel", "bicycles", "pond", "marina", "beach", "rampart", "mountain" };
    var pictures3 = std.ArrayListUnmanaged(View).empty;
    for (animation_files, 0..) |file, i| {
        pictures3.append(a, ctx.image(ctx.fmt("{s}SampleMedia/{s}", .{ s.assets_base, file }))
            .styled(.{ .image_stretch = .uniform, .automation_name = animation_names[i] })) catch {};
    }
    const v3_ref = ctx.useRef(?*RefSlot, "sv3-scroll-ref", null);
    if (v3_ref.value == null) v3_ref.value = ctx.elementRef();
    const anim_ctx = ctx.useRef(AnimActionCtx, "sv3-anim-ctx", .{ .inner = undefined, .ref = undefined, .kind = .default, .duration_ms = 0 });
    anim_ctx.value.inner = ctx.payloadArgs("sv3-anim", animFill);
    anim_ctx.value.ref = v3_ref.value.?;
    anim_ctx.value.kind = anim_kind;
    anim_ctx.value.duration_ms = st.animation_duration;
    const scroll_ctx = ctx.useRef(ScrollCtx, "sv3-scroll-ctx", .{ .ref = undefined, .tick = 0 });
    scroll_ctx.value.ref = v3_ref.value.?;
    scroll_ctx.value.tick = st.scroll_tick;
    ctx.useEffect("sv3-scroll", st.scroll_tick, @ptrCast(&scroll_ctx.value), scrollEffect, null);
    const sv3 = ctx.ref(ctx.scrollViewWithAnimation(ctx.vstack(0, pictures3.items), .{}, .{
        .on_scroll_animation_starting = .{ .ctx = &anim_ctx.value, .invoke = animThunk },
    }).styled(.{ .width = 400, .height = 300, .h_align = .left, .v_align = .top, .is_tab_stop = true }), v3_ref.value.?);
    const desc3 = ctx.text("Pick an animation type and its duration and then click the button on the right to launch a programmatic scroll.").styled(model.body_style).styled(.{ .text_wrapping = .wrap });
    const rows3 = [_]model.GridLength{ auto_gl, auto_gl, auto_gl };
    const options3 = optionsGrid(ctx, &rows3, &cols, &.{
        label(ctx, "Scroll with animation", 0, 0, 1, .left),
        combo(ctx, &.{ "Default", "Accordion", "Teleportation" }, "sv-animation", animationMsg, 0, 0, "vertical animation options"),
        label(ctx, "Animation duration (msec)", 1, 0, 1, .left),
        numBox(ctx, .{
            .value = st.animation_duration,
            .minimum = 1000,
            .maximum = 5000,
            .small_change = 500,
            .large_change = 1000,
            .spin_button_placement = .@"inline",
            .on_value_changed = ctx.valueChanged("sv-duration", animationDurationMsg),
        }, 1, "animation duration"),
        ctx.button("Scroll with animation", .scroll_cmd).styled(.{
            .grid_row = 2,
            .grid_column = 0,
            .grid_column_span = 2,
            .h_align = .stretch,
            .automation_name = "scroll with animation",
        }),
    }, 320);
    cards[2] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source3, "header"),
        .example = ctx.vstack(16, &.{ desc3, sv3 }),
        .options = options3,
        .source = sample_def.section(source3, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    return model.pageAs(Msg, ctx, s, "ScrollView", "A ScrollView lets a user scroll, pan, and zoom to see content that's larger than the viewable area. The ItemsView has a ScrollView built into its control template to provide automatic scrolling.", cards, wrap);
}
