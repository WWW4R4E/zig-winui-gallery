const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
const Theme = model.Theme;
pub const Props = @import("../../page_components.zig").Props;

pub const State = struct {
    send: *const fn (model.Msg) void,
    pp_open: bool = false,
    pp_light_dismiss: bool = true,
    pp_h_off: f64 = 200,
    pp_v_off: f64 = 0,
};

pub const Msg = union(enum) {
    pp_show,
    pp_close,
    pp_closed,
    pp_light_toggle,
    pp_h_changed: f64,
    pp_v_changed: f64,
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
        .pp_show => st.pp_open = true,
        .pp_close => st.pp_open = false,
        .pp_closed => st.pp_open = false,
        .pp_light_toggle => st.pp_light_dismiss = !st.pp_light_dismiss,
        .pp_h_changed => |v| st.pp_h_off = v,
        .pp_v_changed => |v| st.pp_v_off = v,
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

fn ppHPayload(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .pp_h_changed = model.read.numberBoxValueOf(sender) };
}

fn ppVPayload(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .pp_v_changed = model.read.numberBoxValueOf(sender) };
}

const src = @embedFile("PopupSrc.txt");

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();
    const s = p.g;

    const popup_body = ctx.border(ctx.vstack(8, &.{
        ctx.text("Simple Popup").styled(.{ .font_size = 16 }),
        ctx.button("Close", .pp_close),
    }), .{}).styled(.{
        .padding = .{ 16, 16, 16, 16 },
        .min_width = 240,
        .background = .{ .theme = Theme.ref("AcrylicBackgroundFillColorDefaultBrush") },
        .border_brush = .{ .theme = Theme.ref("SurfaceStrokeColorDefaultBrush") },
        .corner_radius_ref = Theme.ref("OverlayCornerRadius"),
    });

    const example = ctx.gridTemplate("auto", "auto", &.{
        ctx.button("Show Popup (using Offset)", .pp_show).at(0, 0),
        ctx.popup(popup_body, .{
            .is_open = st.pp_open,
            .is_light_dismiss_enabled = st.pp_light_dismiss,
            .horizontal_offset = st.pp_h_off,
            .vertical_offset = st.pp_v_off,
            .on_closed = ctx.click(.pp_closed),
        }).at(0, 0),
    });
    const light_switch = ctx.toggleSwitchWith(.pp_light_toggle, .{
        .header = "IsLightDismissEnabled",
        .on_content = "True",
        .off_content = "False",
    }).styled(.{ .is_on = st.pp_light_dismiss });
    const v_box = ctx.numberBox(.{
        .value = st.pp_v_off,
        .minimum = -100,
        .maximum = 100,
        .small_change = 10,
        .large_change = 100,
        .header = "VerticalOffset",
        .spin_button_placement = .@"inline",
        .on_value_changed = ctx.payloadClick("pp-v", ppVPayload),
    });
    const h_box = ctx.numberBox(.{
        .value = st.pp_h_off,
        .minimum = -100,
        .maximum = 500,
        .small_change = 10,
        .large_change = 100,
        .header = "HorizontalOffset",
        .spin_button_placement = .@"inline",
        .on_value_changed = ctx.payloadClick("pp-h", ppHPayload),
    });
    const options = ctx.vstack(8, &.{ light_switch, v_box, h_box });

    const cards = a.alloc(View, 1) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src, "header"),
        .example = example,
        .options = options,
        .source = sample_def.section(src, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    return model.pageAs(Msg, ctx, s, "Popup", "A UI element displaying temporary content over existing interface.", cards, wrap);
}
