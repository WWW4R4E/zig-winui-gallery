const std = @import("std");

const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const Gen = model.gen_enums;
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;

pub const State = struct {
    send: *const fn (model.Msg) void,
    shape: i32 = 0,
    color: model.read.Text = model.read.Text.fromSlice("#FFFFFFFF"),
    alpha_enabled: bool = false,
    show_alpha_slider: bool = true,
    show_alpha_text: bool = true,
    show_channel_input: bool = true,
    show_color_slider: bool = true,
    show_hex: bool = true,
    show_more: bool = false,
};

pub const Msg = union(enum) {
    option_toggle: []const u8,
    color_from_picker: model.read.Text,
    shape_changed: i32,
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
        .option_toggle => |k| {
            if (std.mem.eql(u8, k, "more")) st.show_more = !st.show_more;
            if (std.mem.eql(u8, k, "slider")) st.show_color_slider = !st.show_color_slider;
            if (std.mem.eql(u8, k, "channel")) st.show_channel_input = !st.show_channel_input;
            if (std.mem.eql(u8, k, "hex")) st.show_hex = !st.show_hex;
            if (std.mem.eql(u8, k, "alpha")) st.alpha_enabled = !st.alpha_enabled;
            if (std.mem.eql(u8, k, "alphaSlider")) st.show_alpha_slider = !st.show_alpha_slider;
            if (std.mem.eql(u8, k, "alphaText")) st.show_alpha_text = !st.show_alpha_text;
        },
        .color_from_picker => |t| st.color = t,
        .shape_changed => |v| st.shape = v,
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

const source = @embedFile("ColorPickerSource.txt");

fn colorChanged(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .color_from_picker = @import("zig_winui_reactor").ui.read.colorPickerColorOf(sender) };
}
fn optionToggle(k: []const u8) Msg {
    return .{ .option_toggle = k };
}
fn shapeChanged(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .shape_changed = model.read.radioButtonsSelectedIndexOf(sender) orelse 0 };
}

fn check(ctx: anytype, key: []const u8, label: []const u8, on: bool, enabled: ?bool) View {
    return ctx.checkBox(label, optionToggle(key), optionToggle(key)).styled(.{
        .is_checked = if (on) .checked else .unchecked,
        .is_enabled = enabled,
    });
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const s = p.g;

    const shape: Gen.ColorSpectrumShape = if (st.shape == 0) .box else .ring;
    const picker = ctx.colorPicker(.{
        .is_alpha_enabled = st.alpha_enabled,
        .is_alpha_slider_visible = st.show_alpha_slider,
        .is_alpha_text_input_visible = st.show_alpha_text,
        .is_color_channel_text_input_visible = st.show_channel_input,
        .is_color_slider_visible = st.show_color_slider,
        .is_hex_input_visible = st.show_hex,
        .is_more_button_visible = st.show_more,
        .color_spectrum_shape = shape,
        .on_color_changed = ctx.payloadClick("cp-color", colorChanged),
    }).styled(.{ .h_align = .left });

    const options = ctx.vstack(0, &.{
        check(ctx, "more", "IsMoreButtonVisible", st.show_more, null),
        check(ctx, "slider", "IsColorSliderVisible", st.show_color_slider, null),
        check(ctx, "channel", "IsColorChannelTextInputVisible", st.show_channel_input, null),
        check(ctx, "hex", "IsHexInputVisible", st.show_hex, null),
        check(ctx, "alpha", "Alpha Enabled", st.alpha_enabled, null),
        check(ctx, "alphaSlider", "IsAlphaSliderVisible", st.show_alpha_slider, st.alpha_enabled),
        check(ctx, "alphaText", "IsAlphaTextInputVisible", st.show_alpha_text, st.alpha_enabled),
        ctx.radioButtons(.{
            .items = &.{ "Box", "Ring" },
            .selected_index = st.shape,
            .max_columns = null,
            .header = "Colorspectrum shape",
            .on_change = ctx.payload("cp-shape", shapeChanged),
        }),
        ctx.vstack(0, &.{
            ctx.text("ColorPicker applied on a Rectangle"),
            ctx.rectangle(.{ .radius_x = 4, .radius_y = 4, .stroke_thickness = 1 }).styled(.{
                .fill = .{ .solid = parseColor(st.color.slice()) },
                .height = 100,
                .margin = .{ 0, 12, 0, 0 },
                .stroke = .{ .theme = model.Theme.control_stroke },
            }),
        }).styled(.{ .margin = .{ 0, 12, 0, 0 } }),
    }).styled(.{ .width = 250, .margin = .{ 0, -5, 0, 0 } });

    const cards = ctx.arena.allocator().alloc(View, 1) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source, "header"),
        .example = picker,
        .options = options,
        .source = sample_def.section(source, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    return model.pageAs(Msg, ctx, s, "ColorPicker", "A control that displays a selectable color spectrum.", cards, wrap);
}

fn parseColor(s: []const u8) u32 {
    if (s.len == 9 and s[0] == '#') return std.fmt.parseInt(u32, s[1..], 16) catch 0xFF000000;
    return 0xFF000000;
}
