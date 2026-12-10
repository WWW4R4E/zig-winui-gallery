const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
const GridLength = model.GridLength;
pub const Props = @import("../../page_components.zig").Props;

const source_simple = @embedFile("SliderSimple.txt");
const source_range = @embedFile("SliderRange.txt");
const source_ticks = @embedFile("SliderTicks.txt");
const source_vertical = @embedFile("SliderVertical.txt");

pub const State = struct {
    send: *const fn (model.Msg) void,
    sl_minimum: f64 = 500,
    sl_maximum: f64 = 1000,
    sl_step: f64 = 10,
    sl_small_change: f64 = 10,
    sl_ticks_value: f64 = 0,
    sl_vertical_value: f64 = 0,
    sl_snaps_to_ticks: bool = false,
};

pub const Msg = union(enum) {
    sl_num_changed: struct { key: u8, value: f64 },
    sl_snaps_changed: i32,
    sl_ticks_changed: f64,
    sl_vertical_changed: f64,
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
        .sl_num_changed => |o| switch (o.key) {
            0 => st.sl_minimum = o.value,
            1 => st.sl_maximum = o.value,
            2 => st.sl_step = o.value,
            3 => st.sl_small_change = o.value,
            else => {},
        },
        .sl_snaps_changed => |i| st.sl_snaps_to_ticks = i == 1,
        .sl_ticks_changed => |v| st.sl_ticks_value = v,
        .sl_vertical_changed => |v| st.sl_vertical_value = v,
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

fn sliderValue(v: f64) Msg {
    return wrap(.{ .slid = v });
}
fn sliderTicksValue(v: f64) Msg {
    return .{ .sl_ticks_changed = v };
}
fn sliderVerticalValue(v: f64) Msg {
    return .{ .sl_vertical_changed = v };
}
fn numChanged(key: u8, v: f64) Msg {
    return .{ .sl_num_changed = .{ .key = key, .value = v } };
}
fn numMin(v: f64) Msg {
    return numChanged(0, v);
}
fn numMax(v: f64) Msg {
    return numChanged(1, v);
}
fn numStep(v: f64) Msg {
    return numChanged(2, v);
}
fn numSmall(v: f64) Msg {
    return numChanged(3, v);
}
fn snapsChanged(i: i32) Msg {
    return .{ .sl_snaps_changed = i };
}

fn numberBox(ctx: anytype, value: f64, key: []const u8, comptime make: *const fn (f64) Msg) View {
    return ctx.numberBox(.{
        .value = value,
        .spin_button_placement = .compact,
        .on_value_changed = ctx.valueChanged(key, make),
    });
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const s = p.g;
    const sl_value: f64 = 800;
    const cards = ctx.arena.allocator().alloc(View, 4) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);

    const simple = ctx.sliderPayload(ctx.valueChanged("sl1", sliderValue)).styled(.{
        .width = 200,
        .value = s.progress,
    });
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_simple, "header"),
        .example = ctx.hstack(0, &.{simple}),
        .output = ctx.text(ctx.fmt("{d}", .{s.progress})).styled(model.body_style),
        .source = sample_def.section(source_simple, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    const range_slider = ctx.sliderPayload(ctx.valueChanged("sl2", sliderValue)).styled(.{
        .width = 200,
        .minimum = st.sl_minimum,
        .maximum = st.sl_maximum,
        .step_frequency = st.sl_step,
        .small_change = st.sl_small_change,
        .value = sl_value,
        .header = "Control header",
    });
    const option_rows = [_]GridLength{
        .{ .auto = {} }, .{ .auto = {} }, .{ .auto = {} }, .{ .auto = {} },
    };
    const option_cols = [_]GridLength{ .{ .auto = {} }, .{ .auto = {} } };
    const options = ctx.grid(&option_rows, &option_cols, &.{
        ctx.text("Minimum:").at(0, 0),
        numberBox(ctx, st.sl_minimum, "sl-min", numMin).styled(.{ .margin = .{ 10, -5, 0, 0 } }).at(0, 1),
        ctx.text("Maximum:").styled(.{ .margin = .{ 0, 7, 0, 0 } }).at(1, 0),
        numberBox(ctx, st.sl_maximum, "sl-max", numMax).styled(.{ .margin = .{ 10, 5, 0, 0 } }).at(1, 1),
        ctx.text("StepFrequency:").styled(.{ .margin = .{ 0, 5, 0, 0 } }).at(2, 0),
        numberBox(ctx, st.sl_step, "sl-step", numStep).styled(.{ .margin = .{ 10, 5, 0, 0 } }).at(2, 1),
        ctx.text("SmallChange:").styled(.{ .margin = .{ 0, 5, 0, 0 } }).at(3, 0),
        numberBox(ctx, st.sl_small_change, "sl-small", numSmall).styled(.{ .margin = .{ 10, 5, 0, 0 } }).at(3, 1),
    });
    cards[1] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_range, "header"),
        .example = ctx.hstack(0, &.{range_slider}).styled(.{ .v_align = .center }),
        .output = ctx.text(ctx.fmt("{d}", .{sl_value})).styled(model.body_style),
        .options = options,
        .source = sample_def.section(source_range, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    const ticks = ctx.sliderPayload(ctx.valueChanged("sl3", sliderTicksValue)).styled(.{
        .width = 290,
        .tick_frequency = 20,
        .tick_placement = .outside,
        .snaps_to = st.sl_snaps_to_ticks,
    });
    const snaps = ctx.radioButtons(.{
        .items = &.{ "StepValues", "Ticks" },
        .selected_index = 0,
        .max_columns = null,
        .header = "Snaps to:",
        .on_change = ctx.selectionChanged("sl-snaps", snapsChanged).action,
    });
    cards[2] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_ticks, "header"),
        .example = ctx.hstack(0, &.{ticks}),
        .output = ctx.text(ctx.fmt("{d}", .{st.sl_ticks_value})).styled(model.body_style),
        .options = ctx.vstack(0, &.{snaps}),
        .source = sample_def.section(source_ticks, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    const vertical = ctx.sliderPayload(ctx.valueChanged("sl4", sliderVerticalValue)).styled(.{
        .width = 100,
        .height = 100,
        .minimum = -50,
        .maximum = 50,
        .slider_orientation = .vertical,
        .tick_frequency = 10,
        .tick_placement = .outside,
    });
    cards[3] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_vertical, "header"),
        .example = ctx.hstack(0, &.{vertical}),
        .output = ctx.text(ctx.fmt("{d}", .{st.sl_vertical_value})).styled(model.body_style),
        .source = sample_def.section(source_vertical, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    return model.pageAs(Msg, ctx, s, "Slider", "A control that lets the user select from a range of values by moving a Thumb control along a track.", cards, wrap);
}
