const win32 = @import("win32");
const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;

fn ticks(secs: i64) i64 {
    return (secs + 11_644_473_600) * 10_000_000;
}

fn nowTicks() i64 {
    var ft: win32.foundation.FILETIME = undefined;
    win32.kernel32.GetSystemTimeAsFileTime(&ft);
    return (@as(i64, ft.dwHighDateTime) << 32) | ft.dwLowDateTime;
}

const source_simple = @embedFile("DatePickerSimple.txt");
const source_format = @embedFile("DatePickerFormat.txt");

pub const State = struct {
    send: *const fn (model.Msg) void,
    dp_selected_ticks: i64 = 0,
};

pub const Msg = union(enum) {
    dp_date_changed: i64,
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
        .dp_date_changed => |value| st.dp_selected_ticks = value,
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

fn dpDateChanged(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .dp_date_changed = model.read.datePickerDateOf(sender) orelse 0 };
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const s = p.g;
    const a = ctx.arena.allocator();

    const now_ticks = nowTicks();
    const now_secs: i64 = @divFloor(now_ticks, 10_000_000) - 11_644_473_600;
    const date_default = ticks(now_secs + 61 * 86400);
    const min_year = ticks(now_secs);
    const max_year = ticks(now_secs + 1826 * 86400);
    const picker1 = ctx.datePicker(.{
        .header = "Pick a date",
    }).styled(.{ .h_align = .left });

    const picker2 = ctx.datePicker(.{
        .date = date_default,
        .min_year = min_year,
        .max_year = max_year,
        .day_format = "{day.integer} ({dayofweek.abbreviated})",
        .year_visible = false,
        .on_date_changed = .{ .key = "dp-date", .action = ctx.payload("dp-date", dpDateChanged) },
    }).styled(.{ .h_align = .left });

    var date_buf: [32]u8 = undefined;
    const shown = model.formatFiletimeDate(&date_buf, st.dp_selected_ticks);
    const output = ctx.text(if (st.dp_selected_ticks == 0) "" else ctx.fmt("Selected: {s}", .{shown}))
        .styled(model.body_style);
    const example2 = ctx.hstack(0, &.{ picker2, output });

    const cards = a.alloc(View, 2) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_simple, "header"),
        .example = picker1,
        .source = sample_def.section(source_simple, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[1] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_format, "header"),
        .example = example2,
        .source = sample_def.section(source_format, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    return model.pageAs(Msg, ctx, s, "DatePicker", "A control that lets a user pick a date value.", cards, wrap);
}
