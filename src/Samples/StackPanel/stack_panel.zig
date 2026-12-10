const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;

pub const State = struct {
    send: *const fn (model.Msg) void,
    spacing: f64 = 8,
    horizontal: bool = false,
};

pub const Msg = union(enum) {
    spacing_changed: f64,
    orient_changed: i32,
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
        .spacing_changed => |v| st.spacing = v,
        .orient_changed => |v| st.horizontal = v == 0,
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

fn spacingChanged(v: f64) Msg {
    return .{ .spacing_changed = v };
}

fn orientChanged(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .orient_changed = model.read.radioButtonsSelectedIndexOf(sender) orelse -1 };
}

const source = @embedFile("StackPanelSource.txt");

fn rect(fill: u32, ctx: anytype) View {
    return ctx.rectangle(.{ .radius_x = null, .radius_y = null, .stroke_thickness = null }).styled(.{
        .fill = .{ .solid = fill },
        .width = 40,
        .height = 40,
    });
}

fn coloredRow(spacing: f64, horizontal: bool, ctx: anytype) View {
    const kids = &.{ rect(0xFFFF0000, ctx), rect(0xFF0000FF, ctx), rect(0xFF008000, ctx), rect(0xFFFFFF00, ctx) };
    return if (horizontal) ctx.hstack(spacing, kids) else ctx.vstack(spacing, kids);
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();

    const s = p.g;

    const content = coloredRow(st.spacing, st.horizontal, ctx).styled(.{ .v_align = .top });

    const options = ctx.vstack(12, &.{
        ctx.radioButtons(.{
            .items = &.{ "Horizontal", "Vertical" },
            .selected_index = if (st.horizontal) 0 else 1,
            .max_columns = null,
            .header = "Orientation",
            .on_change = ctx.payload("stack-orient", orientChanged),
        }).styled(.{ .h_align = .left }),
        ctx.sliderPayload(ctx.valueChanged("stack-spacing", spacingChanged)).styled(.{
            .header = "Spacing",
            .minimum = 0,
            .maximum = 16,
            .value = st.spacing,
            .step_frequency = 1,
            .tick_frequency = 1,
            .snaps_to = true,
        }),
    });

    const cards = a.alloc(View, 1) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source, "header"),
        .example = content,
        .options = options,

        .source = sample_def.section(source, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    return model.pageAs(Msg, ctx, s, "StackPanel", "A StackPanel is used to arrange items in a line, either horizontally or vertically.", cards, wrap);
}
