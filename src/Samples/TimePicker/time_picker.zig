const win32 = @import("win32");
const zw = @import("zig_winui_reactor");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;
const sample_def = @import("../../sample_def.zig");

pub const State = struct {
    send: *const fn (model.Msg) void,
};

pub const Msg = union(enum) {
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
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

fn localTimeOfDayTicks() i64 {
    var st: win32.foundation.SYSTEMTIME = undefined;
    win32.kernel32.GetLocalTime(&st);
    const secs: i64 = (@as(i64, st.wHour) * 3600) +
        (@as(i64, st.wMinute) * 60) +
        @as(i64, st.wSecond);
    return secs * 10_000_000 + @as(i64, st.wMilliseconds) * 10_000;
}

const source_simple = @embedFile("TimePickerSimple.txt");
const source_increment = @embedFile("TimePickerIncrement.txt");
const source_clock = @embedFile("TimePickerClock.txt");

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    _ = st;
    const a = ctx.arena.allocator();
    const s = p.g;

    const cards = a.alloc(View, 3) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);

    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_simple, "header"),
        .example = ctx.timePicker(.{}).styled(.{ .h_align = .left }),
        .source = sample_def.section(source_simple, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    cards[1] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_increment, "header"),
        .example = ctx.timePicker(.{
            .header = "Arrival time",
            .minute_increment = 15,
        }).styled(.{ .h_align = .left }),
        .source = sample_def.section(source_increment, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    const initial_time_ticks = localTimeOfDayTicks();
    const clock12 = ctx.timePicker(.{
        .clock_identifier = "12HourClock",
        .header = "12-hour clock",
        .selected_time = initial_time_ticks,
    }).styled(.{ .h_align = .left });
    const clock24 = ctx.timePicker(.{
        .clock_identifier = "24HourClock",
        .header = "24-hour clock",
        .selected_time = initial_time_ticks,
    }).styled(.{ .h_align = .left });

    cards[2] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_clock, "header"),
        .example = ctx.vstack(8, &.{ clock12, clock24 }),
        .source = sample_def.section(source_clock, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    return model.pageAs(Msg, ctx, s, "TimePicker", "", cards, wrap);
}
