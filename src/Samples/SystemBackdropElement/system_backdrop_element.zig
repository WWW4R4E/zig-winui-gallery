const zw = @import("zig_winui_reactor");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
const Theme = model.Theme;
pub const Props = @import("../../page_components.zig").Props;
const sample_def = @import("../../sample_def.zig");

const kinds = [_][]const u8{ "Acrylic", "Mica", "Mica Alt" };
const backdrops = [_][]const u8{ "desktop_acrylic", "mica", "mica_alt" };

pub const State = struct {
    send: *const fn (model.Msg) void,
    backdrop_elem_kind: i32 = 0,
    backdrop_elem_radius: f64 = 8,
};

pub const Msg = union(enum) {
    be_kind_changed: i32,
    be_radius_changed: f64,
    root: model.Msg,
};

fn wrap(m: model.Msg) Msg {
    return .{ .root = m };
}

fn beKindChanged(i: i32) Msg {
    return .{ .be_kind_changed = i };
}

fn beRadiusChanged(v: f64) Msg {
    return .{ .be_radius_changed = v };
}

pub fn create(p: Props, _: *anyopaque) !State {
    return .{ .send = p.send };
}

pub fn update(st: *State, m: Msg, _: *anyopaque) void {
    switch (m) {
        .be_kind_changed => |v| st.backdrop_elem_kind = v,
        .be_radius_changed => |v| st.backdrop_elem_radius = v,
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

const src = @embedFile("SystemBackdropElementSrc.txt");

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const s = p.g;

    const radius = @min(@max(st.backdrop_elem_radius, 0), 50);
    const kind_index = @min(@max(st.backdrop_elem_kind, 0), kinds.len - 1);
    const radius_text = ctx.fmt("{d}", .{@as(i64, @intFromFloat(radius))});

    const backdrop_node = ctx.systemBackdropElement(.{
        .system_backdrop = backdrops[@intCast(kind_index)],
        .corner_radius = radius_text,
    }).styled(.{ .h_align = .stretch, .v_align = .stretch });

    const click_me = ctx.button("Click Me", null).styled(.{
        .h_align = .center,
        .v_align = .center,
    });
    const example = ctx.gridTemplate("*", "*", &.{ backdrop_node, click_me }).styled(.{
        .width = 300,
        .height = 200,
        .h_align = .center,
    });
    const kind_combo = ctx.comboBoxWithPayload(&kinds, ctx.selectionChanged("be-kind", beKindChanged), .{
        .header = "Backdrop Type",
    }).styled(.{ .selected_index = kind_index });
    const radius_slider = ctx.sliderPayload(ctx.valueChanged("be-radius", beRadiusChanged)).styled(.{
        .minimum = 0,
        .maximum = 50,
        .value = radius,
        .step_frequency = 1,
        .tick_frequency = 1,
        .header = "Corner radius",
    });
    const options = ctx.vstack(12, &.{ kind_combo, radius_slider });

    const note = ctx.text(
        "Theme updates for SystemBackdropElement are triggered by app or OS theme changes, not by setting theme directly on the element or a parent control.",
    ).styled(.{
        .margin = .{ 0, 12, 0, 0 },
        .text_wrapping = .wrap_whole_words,
        .foreground = .{ .theme = Theme.secondary_text },
        .font_size = 14,
    });

    const card = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src, "header"),
        .example = example,
        .options = options,
        .source = sample_def.section(src, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    return model.pageAs(Msg, ctx, s, "SystemBackdropElement", "", &.{ card, note }, wrap);
}
