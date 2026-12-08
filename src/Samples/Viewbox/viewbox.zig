const zw = @import("zig_winui_reactor");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;
const sample_def = @import("../../sample_def.zig");

pub const State = struct {
    send: *const fn (model.Msg) void,
    vb_size: f64 = 200,
    vb_stretch: i32 = 2,
    vb_sd: i32 = 2,
};

pub const Msg = union(enum) {
    vb_size_changed: f64,
    vb_stretch_changed: i32,
    vb_sd_changed: i32,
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
        .vb_size_changed => |v| st.vb_size = v,
        .vb_stretch_changed => |v| st.vb_stretch = v,
        .vb_sd_changed => |v| st.vb_sd = v,
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

fn sizeChanged(v: f64) Msg {
    return .{ .vb_size_changed = v };
}
fn stretchChanged(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .vb_stretch_changed = model.read.radioButtonsSelectedIndexOf(sender) orelse -1 };
}
fn sdChanged(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .vb_sd_changed = model.read.radioButtonsSelectedIndexOf(sender) orelse -1 };
}

const source = @embedFile("ViewboxSource.txt");

const stretch_names = [_][]const u8{ "None", "Fill", "Uniform", "UniformToFill" };
const sd_names = [_][]const u8{ "UpOnly", "DownOnly", "Both" };

fn bar(fill: u32, ctx: anytype) View {
    return ctx.rectangle(.{ .radius_x = null, .radius_y = null, .stroke_thickness = null }).styled(.{
        .fill = .{ .solid = fill },
        .width = 40,
        .height = 10,
    });
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();

    const s = p.g;

    const inner = ctx.border(
        ctx.vstack(0, &.{
            ctx.hstack(0, &.{
                bar(0xFF0000FF, ctx),
                bar(0xFF008000, ctx),
                bar(0xFFFF0000, ctx),
                bar(0xFFFFFF00, ctx),
            }),
            ctx.image(ctx.fmt("{s}SampleMedia/Slices.png", .{s.assets_base})),
            ctx.text("This is text.").styled(.{ .h_align = .center }),
        }).styled(.{ .background = .{ .solid = 0xFFA9A9A9 } }),
        .{},
    ).styled(.{
        .border_brush = .{ .solid = 0xFF808080 },
        .border_thickness = .{ 15, 15, 15, 15 },
    });

    const content = ctx.viewbox(inner, .{
        .stretch = @fromBackingInt(@intCast(@max(st.vb_stretch, 0))),
        .stretch_direction = @fromBackingInt(@intCast(@max(st.vb_sd, 0))),
    }).styled(.{
        .width = st.vb_size,
        .height = st.vb_size,
        .v_align = .top,
    });

    const options = ctx.vstack(12, &.{
        ctx.sliderPayload(ctx.valueChanged("vb-size", sizeChanged)).styled(.{
            .minimum = 20,
            .maximum = 300,
            .value = st.vb_size,
            .width = 200,
            .header = "Width/Height",
        }),
        ctx.radioButtons(.{
            .items = &stretch_names,
            .selected_index = st.vb_stretch,
            .max_columns = null,
            .header = "Stretch",
            .on_change = ctx.payload("vb-stretch", stretchChanged),
        }),
        ctx.radioButtons(.{
            .items = &sd_names,
            .selected_index = st.vb_sd,
            .max_columns = null,
            .header = "StretchDirection",
            .on_change = ctx.payload("vb-sd", sdChanged),
        }),
    }).styled(.{ .width = 200, .h_align = .left });

    const cards = a.alloc(View, 1) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source, "header"),
        .example = content,
        .options = options,
        .source = sample_def.section(source, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    return model.pageAs(Msg, ctx, s, "Viewbox", "", cards, wrap);
}
