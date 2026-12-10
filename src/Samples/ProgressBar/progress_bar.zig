const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;

pub const State = struct {
    send: *const fn (model.Msg) void,
    pb_state: i32 = 0,
};

pub const Msg = union(enum) {
    pb_state_changed: i32,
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
        .pb_state_changed => |v| st.pb_state = v,
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

fn pbStateChanged(i: i32) Msg {
    return .{ .pb_state_changed = i };
}

fn progressChanged(v: f64) Msg {
    return wrap(.{ .slid = v });
}

const src_indet = @embedFile("ProgressBarIndet.txt");

const src_det = @embedFile("ProgressBarDet.txt");

const output_style: model.Style = .{
    .width = 60,
    .text_alignment = .center,
    .v_align = .center,
    .foreground = .{ .theme = model.Theme.primary_text },
};

fn indeterminateBar(ctx: anytype, state: i32) View {
    return ctx.generated(zw.ui.generated_controls.Desc.progress_bar, &.{
        .{ .slot = 0, .value = .{ .flag = 1 } },
        .{ .slot = 1, .value = .{ .flag = @intFromBool(state == 2) } },
        .{ .slot = 2, .value = .{ .flag = @intFromBool(state == 1) } },
    }).styled(.{ .width = 130, .margin = .{ 10, 10, 0, 0 }, .v_align = .top });
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();

    const s = p.g;

    const indet = indeterminateBar(ctx, st.pb_state);
    const indet_options = ctx.radioButtons(.{
        .items = &.{ "Running", "Paused", "Error" },
        .selected_index = st.pb_state,
        .max_columns = null,
        .header = "Progress state",
        .on_change = ctx.selectionChanged("pb-state", pbStateChanged).action,
    });

    const det = ctx.hstack(0, &.{
        ctx.progressBar(.{}).styled(.{
            .width = 130,
            .value = s.progress,
            .minimum = 0,
            .maximum = 100,
            .automation_name = "Determinate progress example",
        }),
        ctx.text("").styled(output_style),
        ctx.text("Progress").styled(.{ .margin = .{ 0, 0, 10, 0 }, .v_align = .center }),
        ctx.numberBox(.{
            .value = s.progress,
            .minimum = 0,
            .maximum = 100,
            .spin_button_placement = .@"inline",
            .on_value_changed = ctx.valueChanged("pb-nb", progressChanged),
        }).styled(.{ .automation_name = "NumberBox controlling ProgressBar2 value" }),
    });

    const cards = a.alloc(View, 2) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_indet, "header"),
        .example = indet,
        .options = indet_options,
        .source = sample_def.section(src_indet, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[1] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_det, "header"),
        .example = det,
        .source = sample_def.section(src_det, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    return model.pageAs(Msg, ctx, s, "ProgressBar", "The ProgressBar has two different visual representations:\nIndeterminate - shows that a task is ongoing, but doesn't block user interaction.\nDeterminate - shows how much progress has been made on a known amount of work.", cards, wrap);
}
