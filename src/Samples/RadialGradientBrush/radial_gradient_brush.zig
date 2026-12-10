const std = @import("std");

const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");
const radial = zw.ui.brush_bridge;
const RefSlot = zw.ui.ir.RefSlot;
const hooks = zw.ui.hooks;

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;

pub const State = struct {
    send: *const fn (model.Msg) void,
    rg_mapping: i32 = 0,
    rg_spread: i32 = 0,
    rg_center_x: f64 = 0.5,
    rg_center_y: f64 = 0.5,
    rg_radius_x: f64 = 0.5,
    rg_radius_y: f64 = 0.5,
    rg_origin_x: f64 = 0.5,
    rg_origin_y: f64 = 0.5,
};

pub const Msg = union(enum) {
    rg_mapping_changed: i32,
    rg_spread_changed: i32,
    rg_center_x_changed: f64,
    rg_center_y_changed: f64,
    rg_radius_x_changed: f64,
    rg_radius_y_changed: f64,
    rg_origin_x_changed: f64,
    rg_origin_y_changed: f64,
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
        .rg_mapping_changed => |v| st.rg_mapping = v,
        .rg_spread_changed => |v| st.rg_spread = v,
        .rg_center_x_changed => |v| st.rg_center_x = v,
        .rg_center_y_changed => |v| st.rg_center_y = v,
        .rg_radius_x_changed => |v| st.rg_radius_x = v,
        .rg_radius_y_changed => |v| st.rg_radius_y = v,
        .rg_origin_x_changed => |v| st.rg_origin_x = v,
        .rg_origin_y_changed => |v| st.rg_origin_y = v,
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

const BrushBind = struct {
    slot: RefSlot = .{},
    brush: radial.RadialGradientBrushSlot = .{},
    recipe: radial.RadialGradientRecipe = .{},
    gen: u64 = 0,
};

fn runBrush(raw: ?*anyopaque) ?*anyopaque {
    const b: *BrushBind = @ptrCast(@alignCast(raw.?));
    if (b.brush.needsAttach(&b.slot))
        b.brush.attach(&b.slot, b.recipe)
    else
        b.brush.sync(b.recipe);
    return null;
}

fn gradientRect(ctx: anytype, recipe: radial.RadialGradientRecipe) View {
    const b = ctx.useRef(BrushBind, "rg-rect", .{ .recipe = recipe });
    b.value.recipe = recipe;
    b.value.gen +%= 1;
    const fp = hooks.fingerprint(&.{b.value.gen});
    ctx.useEffect("rg-rect-fx", fp, @ptrCast(&b.value), runBrush, null);
    return ctx.ref(ctx.rectangle(.{ .radius_x = null, .radius_y = null, .stroke_thickness = null }).styled(.{
        .width = 200,
        .height = 200,
    }), &b.value.slot);
}

fn slider(ctx: anytype, key: []const u8, label: []const u8, comptime maker: *const fn (f64) Msg, value: f64) View {
    return ctx.sliderPayload(ctx.valueChanged(key, maker)).styled(.{
        .minimum = 0,
        .maximum = 1,
        .value = value,
        .step_frequency = 0.02,
        .tick_frequency = 0.02,
        .width = 200,
        .h_align = .left,
        .header = label,
    });
}

fn mappingMsg(i: i32) Msg {
    return .{ .rg_mapping_changed = i };
}

fn spreadMsg(i: i32) Msg {
    return .{ .rg_spread_changed = i };
}

fn centerXMsg(v: f64) Msg {
    return .{ .rg_center_x_changed = v };
}

fn centerYMsg(v: f64) Msg {
    return .{ .rg_center_y_changed = v };
}

fn radiusXMsg(v: f64) Msg {
    return .{ .rg_radius_x_changed = v };
}

fn radiusYMsg(v: f64) Msg {
    return .{ .rg_radius_y_changed = v };
}

fn originXMsg(v: f64) Msg {
    return .{ .rg_origin_x_changed = v };
}

fn originYMsg(v: f64) Msg {
    return .{ .rg_origin_y_changed = v };
}

const src = @embedFile("RadialGradientBrushSrc.txt");

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const s = p.g;
    const recipe: radial.RadialGradientRecipe = .{
        .mapping = st.rg_mapping,
        .spread = st.rg_spread,
        .center_x = st.rg_center_x,
        .center_y = st.rg_center_y,
        .radius_x = st.rg_radius_x,
        .radius_y = st.rg_radius_y,
        .origin_x = st.rg_origin_x,
        .origin_y = st.rg_origin_y,
    };

    const example = ctx.vstack(0, &.{
        gradientRect(ctx, recipe).styled(.{ .h_align = .center, .v_align = .center }),
    }).styled(.{ .h_align = .center, .v_align = .center });

    const mapping_combo = ctx.comboBoxWithPayload(&.{ "RelativeToBoundingBox", "Absolute" }, ctx.selectionChanged("rg-mapping", mappingMsg), .{
        .header = "MappingMode",
    }).styled(.{ .selected_index = st.rg_mapping });

    const spread_combo = ctx.comboBoxWithPayload(&.{ "Pad", "Reflect", "Repeat" }, ctx.selectionChanged("rg-spread", spreadMsg), .{
        .header = "SpreadMethod",
    }).styled(.{ .selected_index = st.rg_spread });

    const center_x = slider(ctx, "rg-center-x", "Center.X", centerXMsg, recipe.center_x);
    const center_y = slider(ctx, "rg-center-y", "Center.Y", centerYMsg, recipe.center_y);
    const radius_x = slider(ctx, "rg-radius-x", "RadiusX", radiusXMsg, recipe.radius_x);
    const radius_y = slider(ctx, "rg-radius-y", "RadiusY", radiusYMsg, recipe.radius_y);
    const origin_x = slider(ctx, "rg-origin-x", "GradientOrigin.X", originXMsg, recipe.origin_x);
    const origin_y = slider(ctx, "rg-origin-y", "GradientOrigin.Y", originYMsg, recipe.origin_y);

    const options = ctx.gridTemplate("* * * * *", "* *", &.{
        mapping_combo.cell(.{ .row = 0, .column_span = 2 }),
        center_x.at(1, 0),
        center_y.at(1, 1),
        radius_x.at(2, 0),
        radius_y.at(2, 1),
        origin_x.at(3, 0),
        origin_y.at(3, 1),
        spread_combo.cell(.{ .row = 4, .column_span = 2 }),
    });

    return model.pageAs(Msg, ctx, s, "RadialGradientBrush", "Paints an area with a radial gradient. A center point defines the beginning of the gradient, and a radius defines the end point of the gradient.", &.{
        ce.renderAs(Msg, ctx, .{
            .header = sample_def.section(src, "header"),
            .example = example,
            .options = options,
            .source = sample_def.section(src, "xaml"),
            .source_open = s.source_open,
        }, wrap),
    }, wrap);
}
