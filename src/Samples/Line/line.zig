const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const Gen = model.gen_enums;
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;

pub const State = struct {
    send: *const fn (model.Msg) void,
    line_x1: f64 = 0,
    line_y1: f64 = 0,
    line_x2: f64 = 200,
    line_y2: f64 = 0,
    line_thick: f64 = 5,
    poly_thick: f64 = 2,
    poly_points: bool = false,
    path_thick: f64 = 2,
    path_points: bool = false,
    geo_rx: f64 = 30,
    geo_ry: f64 = 30,
};

pub const Msg = union(enum) {
    line_x1_changed: f64,
    line_y1_changed: f64,
    line_x2_changed: f64,
    line_y2_changed: f64,
    line_thick_changed: f64,
    poly_thick_changed: f64,
    poly_points_toggle,
    path_thick_changed: f64,
    path_points_toggle,
    geo_rx_changed: f64,
    geo_ry_changed: f64,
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
        .line_x1_changed => |v| st.line_x1 = v,
        .line_y1_changed => |v| st.line_y1 = v,
        .line_x2_changed => |v| st.line_x2 = v,
        .line_y2_changed => |v| st.line_y2 = v,
        .line_thick_changed => |v| st.line_thick = v,
        .poly_thick_changed => |v| st.poly_thick = v,
        .poly_points_toggle => st.poly_points = !st.poly_points,
        .path_thick_changed => |v| st.path_thick = v,
        .path_points_toggle => st.path_points = !st.path_points,
        .geo_rx_changed => |v| st.geo_rx = v,
        .geo_ry_changed => |v| st.geo_ry = v,
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

const src_line = @embedFile("LineLine.txt");
const src_poly = @embedFile("LinePoly.txt");
const src_path = @embedFile("LinePath.txt");
const src_geo = @embedFile("LineGeo.txt");

fn lineX1Msg(v: f64) Msg {
    return .{ .line_x1_changed = v };
}
fn lineY1Msg(v: f64) Msg {
    return .{ .line_y1_changed = v };
}
fn lineX2Msg(v: f64) Msg {
    return .{ .line_x2_changed = v };
}
fn lineY2Msg(v: f64) Msg {
    return .{ .line_y2_changed = v };
}
fn lineThickMsg(v: f64) Msg {
    return .{ .line_thick_changed = v };
}
fn polyThickMsg(v: f64) Msg {
    return .{ .poly_thick_changed = v };
}
fn pathThickMsg(v: f64) Msg {
    return .{ .path_thick_changed = v };
}
fn geoRxMsg(v: f64) Msg {
    return .{ .geo_rx_changed = v };
}
fn geoRyMsg(v: f64) Msg {
    return .{ .geo_ry_changed = v };
}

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

fn showPointsToggle(key: []const u8, action: Msg, is_on: bool, ctx: anytype) View {
    _ = key;
    return ctx.toggleSwitchWith(action, .{ .header = "Show points" }).styled(.{
        .is_on = is_on,
        .automation_name = "Show points",
    });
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

    const line_node = ctx.line(.{ .x1 = st.line_x1, .y1 = st.line_y1, .x2 = st.line_x2, .y2 = st.line_y2, .stroke_thickness = st.line_thick }).styled(.{
        .stroke = .{ .solid = 0xFF4682B4 },
        .canvas_top = 50,
    });
    const line_canvas = ctx.canvas(&.{line_node}, .{}).styled(.{ .width = 100, .height = 200 });
    const line_opts = ctx.vstack(0, &.{
        optionSlider("line-x1", "Start point X", 0, 100, st.line_x1, lineX1Msg, ctx),
        optionSlider("line-y1", "Start point Y", 0, 100, st.line_y1, lineY1Msg, ctx),
        optionSlider("line-x2", "End point X", 200, 300, st.line_x2, lineX2Msg, ctx),
        optionSlider("line-y2", "End point Y", 0, 100, st.line_y2, lineY2Msg, ctx),
        optionSlider("line-thick", "Stroke Thickness", 5, 10, st.line_thick, lineThickMsg, ctx),
    }).styled(.{ .width = 220 });

    const poly_prose = ctx.text("Draws a series of connected straight lines.").styled(.{
        .margin = .{ 0, 0, 0, 10 },
    });
    const poly_shape = ctx.polyline(.{ .points = "10,100 60,40 200,40 250,100", .stroke_thickness = st.poly_thick }).styled(.{
        .stroke = .{ .solid = 0xFF000000 },
        .width = 320,
        .height = 130,
        .canvas_z_index = 0,
    });
    const poly_canvas = ctx.canvas(&.{
        ctx.vstack(0, &.{ poly_prose, poly_shape }),
        pointLabel("Point #1: (10,100)", 0, 140, st.poly_points, ctx),
        pointLabel("Point #2: (60,40)", 50, 40, st.poly_points, ctx),
        pointLabel("Point #3: (200,40)", 200, 40, st.poly_points, ctx),
        pointLabel("Point #4: (250,100)", 240, 140, st.poly_points, ctx),
    }, .{}).styled(.{ .width = 320, .height = 170 });
    const poly_opts = ctx.vstack(0, &.{
        showPointsToggle("poly-show-points", .poly_points_toggle, st.poly_points, ctx),
        optionSlider("poly-thick", "Stroke Thickness", 2, 10, st.poly_thick, polyThickMsg, ctx),
    }).styled(.{ .width = 220 });

    const path_prose = ctx.text("Draws a series of connected lines and curves.");
    const path_shape = ctx.path(.{ .data = "M 10,100 C 100,25 300,250 400,75 H 200", .stroke_thickness = st.path_thick }).styled(.{
        .stroke = .{ .solid = 0xFFB8860B },
    });
    const path_canvas = ctx.canvas(&.{
        ctx.vstack(0, &.{ path_prose, path_shape }),
        pointLabel("Point #1: (10,100)", 0, 130, st.path_points, ctx),
        pointLabel("Point #2: (100,25)", 40, 75, st.path_points, ctx),
        pointLabel("Point #3: (300,250)", 280, 175, st.path_points, ctx),
        pointLabel("Point #4: (400,75)", 360, 60, st.path_points, ctx),
        pointLabel("Point #5: (200,75)", 170, 60, st.path_points, ctx),
    }, .{}).styled(.{ .width = 320, .height = 200 });
    const path_opts = ctx.vstack(0, &.{
        showPointsToggle("path-show-points", .path_points_toggle, st.path_points, ctx),
        optionSlider("path-thick", "Stroke Thickness", 2, 10, st.path_thick, pathThickMsg, ctx),
    }).styled(.{ .width = 220 });

    const geo_prose = ctx.text("Composite geometry objects can be created using a GeometryGroup.").styled(.{
        .margin = .{ 0, 0, 0, 15 },
    });
    const geo_shape = ctx.generated(Gen.Desc.path, &.{
        .{ .slot = Gen.Prop.path.data, .value = .{ .geometry_group = &.{
            .{ .line_geometry = .{ .start = .{ 10, 10 }, .end = .{ 50, 30 } } },
            .{ .ellipse_geometry = .{ .center = .{ 40, 70 }, .radius_x = st.geo_rx, .radius_y = st.geo_ry } },
            .{ .rectangle_geometry = .{ .rect = .{ 30, 55, 100, 30 } } },
        } } },
        .{ .slot = Gen.Prop.path.stroke_thickness, .value = .{ .number = 4 } },
    }).styled(.{
        .fill = .{ .solid = 0xFFCCCCFF },
        .stroke = .{ .solid = 0xFF000000 },
    });
    const geo_canvas = ctx.canvas(&.{
        ctx.vstack(0, &.{ geo_prose, geo_shape }),
    }, .{}).styled(.{ .width = 100, .height = 170 });
    const geo_opts = ctx.vstack(0, &.{
        optionSlider("geo-rx", "RadiusX", 30, 40, st.geo_rx, geoRxMsg, ctx),
        optionSlider("geo-ry", "RadiusY", 30, 50, st.geo_ry, geoRyMsg, ctx),
    }).styled(.{ .width = 220 });

    const cards = a.alloc(View, 4) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_line, "header"),
        .example = line_canvas,
        .options = line_opts,
        .source = sample_def.section(src_line, "xaml"),
        .source_open = s.source_open,
        .is_experimental = false,
    }, wrap);
    cards[1] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_poly, "header"),
        .example = poly_canvas,
        .options = poly_opts,
        .source = sample_def.section(src_poly, "xaml"),
        .source_open = s.source_open,
        .is_experimental = false,
    }, wrap);
    cards[2] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_path, "header"),
        .example = path_canvas,
        .options = path_opts,
        .source = sample_def.section(src_path, "xaml"),
        .source_open = s.source_open,
        .is_experimental = false,
    }, wrap);
    cards[3] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_geo, "header"),
        .example = geo_canvas,
        .options = geo_opts,
        .source = sample_def.section(src_geo, "xaml"),
        .source_open = s.source_open,
        .is_experimental = false,
    }, wrap);
    return model.pageAs(Msg, ctx, s, "Line", "Draws a straight line between two points.", cards, wrap);
}
