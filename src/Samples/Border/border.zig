const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;

pub const State = struct {
    send: *const fn (model.Msg) void,
    thick: f64 = 2,
    bg: i32 = 3,
    brush: i32 = 1,
};

pub const Msg = union(enum) {
    thick_changed: f64,
    bg_changed: i32,
    brush_changed: i32,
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
        .thick_changed => |v| st.thick = v,
        .bg_changed => |v| st.bg = v,
        .brush_changed => |v| st.brush = v,
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

fn thickChanged(v: f64) Msg {
    return .{ .thick_changed = v };
}
fn bgChanged(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .bg_changed = model.read.radioButtonsSelectedIndexOf(sender) orelse -1 };
}
fn brushChanged(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .brush_changed = model.read.radioButtonsSelectedIndexOf(sender) orelse -1 };
}

const source = @embedFile("BorderSource.txt");

const palette = [_]u32{ 0xFF008000, 0xFFFFFF00, 0xFF0000FF, 0xFFFFFFFF };
const palette_names = [_][]const u8{ "Green", "Yellow", "Blue", "White" };
const brush_palette = [_]u32{ 0xFF006400, 0xFFFFD700, 0xFF00008B, 0xFFFFFFFF };

fn colorAt(idx: i32, p: []const u32) u32 {
    const i: usize = @intCast(@max(idx, 0));
    return p[@min(i, p.len - 1)];
}

fn group(header: []const u8, items: []const []const u8, sel: i32, key: []const u8, payload: anytype, ctx: anytype) View {
    return ctx.radioButtons(.{
        .items = items,
        .selected_index = sel,
        .max_columns = null,
        .header = header,
        .on_change = ctx.payload(key, payload),
    }).styled(.{ .h_align = .left });
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();
    const s = p.g;
    const t: f32 = @floatCast(st.thick);

    const content = ctx.border(ctx.text("Text inside a border").styled(.{
        .foreground = .{ .solid = 0xFF000000 },
        .margin = .{ 8, 5, 8, 5 },
        .font_size = 18,
    }), .{}).styled(.{
        .background = .{ .solid = colorAt(st.bg, &palette) },
        .border_brush = .{ .solid = colorAt(st.brush, &brush_palette) },
        .border_thickness = .{ t, t, t, t },
        .v_align = .top,
    });

    const thickness_slider = ctx.sliderPayload(ctx.valueChanged("border-thick", thickChanged)).styled(.{
        .minimum = 0,
        .maximum = 10,
        .value = st.thick,
        .step_frequency = 1,
        .header = "BorderThickness",
        .h_align = .left,
    });

    const options = ctx.vstack(12, &.{
        thickness_slider,
        ctx.hstack(8, &.{
            group("Background", &palette_names, st.bg, "border-bg", bgChanged, ctx),
            group("BorderBrush", &palette_names, st.brush, "border-brush", brushChanged, ctx),
        }).styled(.{ .h_align = .left }),
    });

    const cards = a.alloc(View, 1) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source, "header"),
        .example = content,
        .options = options,
        .source = sample_def.section(source, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    return model.pageAs(Msg, ctx, s, "Border", "A container control that draws a boundary line, background, or both, around another object.", cards, wrap);
}
