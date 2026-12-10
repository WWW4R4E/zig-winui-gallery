const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;

const source = @embedFile("CanvasSource.txt");

pub const State = struct {
    send: *const fn (model.Msg) void,
    left: f64 = 0,
    top: f64 = 0,
    z: i32 = 0,
};

pub const Msg = union(enum) {
    left_changed: f64,
    top_changed: f64,
    z_changed: f64,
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
        .left_changed => |v| st.left = v,
        .top_changed => |v| st.top = v,
        .z_changed => |v| st.z = @intFromFloat(v),
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

fn canvasLeftMsg(v: f64) Msg {
    return .{ .left_changed = v };
}
fn canvasTopMsg(v: f64) Msg {
    return .{ .top_changed = v };
}
fn canvasZMsg(v: f64) Msg {
    return .{ .z_changed = v };
}

fn rect(fill: u32, ctx: anytype) View {
    return ctx.rectangle(.{ .radius_x = null, .radius_y = null, .stroke_thickness = null }).styled(.{
        .fill = .{ .solid = fill },
        .width = 40,
        .height = 40,
    });
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();

    const s = p.g;

    const content = ctx.canvas(&.{
        rect(0xFFFF0000, ctx).styled(.{
            .canvas_left = st.left,
            .canvas_top = st.top,
            .canvas_z_index = st.z,
        }),
        rect(0xFF0000FF, ctx).styled(.{ .canvas_left = 20, .canvas_top = 20, .canvas_z_index = 1 }),
        rect(0xFF008000, ctx).styled(.{ .canvas_left = 40, .canvas_top = 40, .canvas_z_index = 2 }),
        rect(0xFFFFFF00, ctx).styled(.{ .canvas_left = 60, .canvas_top = 60, .canvas_z_index = 3 }),
    }, .{}).styled(.{
        .background = .{ .solid = 0xFF808080 },
        .width = 140,
        .height = 140,
        .v_align = .top,
    });

    const top_slider = ctx.sliderPayload(ctx.valueChanged("canvas-top", canvasTopMsg)).styled(.{
        .minimum = 0,
        .maximum = 100,
        .step_frequency = 1,
        .slider_orientation = .vertical,
        .height = 110,
        .v_align = .top,
        .is_direction_reversed = true,
    }).withHeader(ctx.child(ctx.text("Canvas.Top").styled(.{ .margin = .{ 0, 0, 0, 10 } })));
    const left_slider = ctx.sliderPayload(ctx.valueChanged("canvas-left", canvasLeftMsg)).styled(.{
        .minimum = 0,
        .maximum = 100,
        .step_frequency = 1,
        .width = 100,
        .header = "Canvas.Left",
    });
    const z_slider = ctx.sliderPayload(ctx.valueChanged("canvas-z", canvasZMsg)).styled(.{
        .minimum = 0,
        .maximum = 4,
        .step_frequency = 1,
        .value = @floatFromInt(st.z),
        .width = 100,
        .header = "Canvas.ZIndex",
    });

    const options = ctx.hstack(0, &.{
        top_slider,
        ctx.vstack(0, &.{ left_slider, z_slider }).styled(.{ .margin = .{ 16, 0, 0, 0 } }),
    });

    const cards = a.alloc(View, 1) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source, "header"),
        .example = content,
        .options = options,
        .source = sample_def.section(source, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    return model.pageAs(Msg, ctx, s, "Canvas", "The Canvas provides absolute positioning of controls or content. Content is positioned relative to the Canvas using the Canvas.Top and Canvas.Left attached properties.", cards, wrap);
}
