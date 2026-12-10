const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;

pub const State = struct {
    send: *const fn (model.Msg) void,
    ellipse_h: f64 = 100,
    ellipse_w: f64 = 100,
    ellipse_thick: f64 = 2,
    rect_h: f64 = 100,
    rect_w: f64 = 100,
    rect_thick: f64 = 2,
    rect_radius_x: f64 = 0,
    rect_radius_y: f64 = 0,
    shape_poly_thick: f64 = 2,
    shape_poly_show_points: bool = false,
};

pub const Msg = union(enum) {
    ellipse_h_changed: f64,
    ellipse_w_changed: f64,
    ellipse_thick_changed: f64,
    rect_h_changed: f64,
    rect_w_changed: f64,
    rect_thick_changed: f64,
    rect_radius_x_changed: f64,
    rect_radius_y_changed: f64,
    shape_poly_thick_changed: f64,
    shape_poly_show_points_toggle,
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
        .ellipse_h_changed => |v| st.ellipse_h = v,
        .ellipse_w_changed => |v| st.ellipse_w = v,
        .ellipse_thick_changed => |v| st.ellipse_thick = v,
        .rect_h_changed => |v| st.rect_h = v,
        .rect_w_changed => |v| st.rect_w = v,
        .rect_thick_changed => |v| st.rect_thick = v,
        .rect_radius_x_changed => |v| st.rect_radius_x = v,
        .rect_radius_y_changed => |v| st.rect_radius_y = v,
        .shape_poly_thick_changed => |v| st.shape_poly_thick = v,
        .shape_poly_show_points_toggle => st.shape_poly_show_points = !st.shape_poly_show_points,
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

fn ellipseHMsg(v: f64) Msg {
    return .{ .ellipse_h_changed = v };
}
fn ellipseWMsg(v: f64) Msg {
    return .{ .ellipse_w_changed = v };
}
fn ellipseThickMsg(v: f64) Msg {
    return .{ .ellipse_thick_changed = v };
}
fn rectHMsg(v: f64) Msg {
    return .{ .rect_h_changed = v };
}
fn rectWMsg(v: f64) Msg {
    return .{ .rect_w_changed = v };
}
fn rectThickMsg(v: f64) Msg {
    return .{ .rect_thick_changed = v };
}
fn rectRadiusXMsg(v: f64) Msg {
    return .{ .rect_radius_x_changed = v };
}
fn rectRadiusYMsg(v: f64) Msg {
    return .{ .rect_radius_y_changed = v };
}
fn shapePolyThickMsg(v: f64) Msg {
    return .{ .shape_poly_thick_changed = v };
}

const src_ellipse = @embedFile("ShapeEllipse.txt");
const src_rect = @embedFile("ShapeRect.txt");
const src_poly = @embedFile("ShapePoly.txt");

const steel_blue: u32 = 0xFF4682B4;
const black: u32 = 0xFF000000;

fn optionSlider(key: []const u8, header: []const u8, min: f64, max: f64, value: f64, comptime make: *const fn (f64) Msg, ctx: anytype) View {
    return ctx.sliderPayload(ctx.valueChanged(key, make)).styled(.{
        .minimum = min,
        .maximum = max,
        .step_frequency = 1,
        .value = value,
        .width = 220,
        .h_align = .left,
        .header = header,
    });
}

fn shapeStyle(width: f64, height: f64) model.Style {
    return .{
        .fill = .{ .solid = steel_blue },
        .stroke = .{ .solid = black },
        .width = width,
        .height = height,
        .h_align = .left,
    };
}

fn pointLabel(text: []const u8, left: f64, top: f64, visible: bool, ctx: anytype) View {
    return ctx.text(text).styled(.{
        .canvas_left = left,
        .canvas_top = top,
        .canvas_z_index = 1,
        .visibility = if (visible) .visible else .collapsed,
    });
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();

    const s = p.g;

    const ellipse_node = ctx.ellipse(.{ .stroke_thickness = st.ellipse_thick }).styled(shapeStyle(st.ellipse_w, st.ellipse_h));
    const ellipse_opts = ctx.vstack(0, &.{
        optionSlider("ellipse-h", "Height", 100, 150, st.ellipse_h, ellipseHMsg, ctx),
        optionSlider("ellipse-w", "Width", 100, 150, st.ellipse_w, ellipseWMsg, ctx),
        optionSlider("ellipse-thick", "Stroke Thickness", 2, 10, st.ellipse_thick, ellipseThickMsg, ctx),
    }).styled(.{ .width = 220 });

    const rect_node = ctx.rectangle(.{ .radius_x = st.rect_radius_x, .radius_y = st.rect_radius_y, .stroke_thickness = st.rect_thick }).styled(shapeStyle(st.rect_w, st.rect_h));
    const rect_opts = ctx.vstack(0, &.{
        optionSlider("rect-h", "Height", 100, 150, st.rect_h, rectHMsg, ctx),
        optionSlider("rect-w", "Width", 100, 150, st.rect_w, rectWMsg, ctx),
        optionSlider("rect-thick", "Stroke Thickness", 2, 10, st.rect_thick, rectThickMsg, ctx),
        optionSlider("rect-ry", "Radius Y", 0, 100, st.rect_radius_y, rectRadiusYMsg, ctx),
        optionSlider("rect-rx", "Radius X", 0, 100, st.rect_radius_x, rectRadiusXMsg, ctx),
    }).styled(.{ .width = 220 });

    const poly_prose = ctx.text("A polygon is a connected series of lines that form a closed shape.").styled(.{
        .margin = .{ 0, 0, 0, 15 },
    });
    const poly_shape = ctx.polygon(.{
        .fill_rule = .nonzero,
        .points = "10,100 60,40 200,40 250,100",
        .stroke_thickness = st.shape_poly_thick,
    }).styled(.{
        .fill = .{ .solid = steel_blue },
        .stroke = .{ .solid = black },
        .width = 320,
        .height = 120,
    });
    const poly_canvas = ctx.canvas(&.{
        ctx.vstack(0, &.{ poly_prose, poly_shape }),
        pointLabel("Point #1: (10,100)", 0, 150, st.shape_poly_show_points, ctx),
        pointLabel("Point #2: (60,40)", 50, 40, st.shape_poly_show_points, ctx),
        pointLabel("Point #3: (200,40)", 200, 40, st.shape_poly_show_points, ctx),
        pointLabel("Point #4: (250,100)", 240, 150, st.shape_poly_show_points, ctx),
    }, .{}).styled(.{ .width = 320, .height = 200 });
    const poly_opts = ctx.vstack(0, &.{
        ctx.toggleSwitchWith(.shape_poly_show_points_toggle, .{ .header = "Show points" }).styled(.{
            .is_on = st.shape_poly_show_points,
            .automation_name = "Show points",
        }),
        optionSlider("poly-thick", "Stroke Thickness", 2, 10, st.shape_poly_thick, shapePolyThickMsg, ctx),
    }).styled(.{ .width = 220 });

    const cards = a.alloc(View, 3) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_ellipse, "header"),
        .example = ellipse_node,
        .options = ellipse_opts,
        .source = sample_def.section(src_ellipse, "xaml"),
        .source_open = s.source_open,
        .is_experimental = false,
    }, wrap);
    cards[1] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_rect, "header"),
        .example = rect_node,
        .options = rect_opts,
        .source = sample_def.section(src_rect, "xaml"),
        .source_open = s.source_open,
        .is_experimental = false,
    }, wrap);
    cards[2] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_poly, "header"),
        .example = poly_canvas,
        .options = poly_opts,
        .source = sample_def.section(src_poly, "xaml"),
        .source_open = s.source_open,
        .is_experimental = false,
    }, wrap);
    return model.pageAs(Msg, ctx, s, "Shape", "Basic shapes are intended for decorative rendering or for compositing non-interactive parts of controls.", cards, wrap);
}
