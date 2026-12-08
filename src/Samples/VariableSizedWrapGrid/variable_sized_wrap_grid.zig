const zw = @import("zig_winui_reactor");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const gen_controls = model.gen_enums;
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;
const sample_def = @import("../../sample_def.zig");

pub const State = struct {
    send: *const fn (model.Msg) void,
    orient: i32 = 1,
};

pub const Msg = union(enum) {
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
        .orient_changed => |v| st.orient = v,
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

const source = @embedFile("VariableSizedWrapGridSource.txt");

fn colorBlock(ctx: anytype, color: u32, width: f64, height: f64) View {
    return ctx.rectangle(.{ .radius_x = null, .radius_y = null, .stroke_thickness = null }).styled(.{
        .fill = .{ .solid = color },
        .width = width,
        .height = height,
    });
}

fn orientChanged(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .orient_changed = model.read.radioButtonsSelectedIndexOf(sender) orelse -1 };
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();
    const s = p.g;
    const orientation: gen_controls.Orientation = if (st.orient == 0) .horizontal else .vertical;

    const grid = ctx.variableSizedWrapGrid(&.{
        colorBlock(ctx, 0xFFFF0000, 44, 44),
        colorBlock(ctx, 0xFF0000FF, 44, 80).rowSpan(2),
        colorBlock(ctx, 0xFF008000, 80, 44).columnSpan(2),
        colorBlock(ctx, 0xFFFFFF00, 80, 80).rowSpan(2).columnSpan(2),
    }, .{
        .item_height = 44,
        .item_width = 44,
        .maximum_rows_or_columns = 3,
        .orientation = orientation,
    }).styled(.{ .width = 400, .h_align = .left });

    const options = ctx.radioButtons(.{
        .items = &.{ "Horizontal", "Vertical" },
        .selected_index = if (st.orient == 0) 0 else 1,
        .max_columns = null,
        .header = "Orientation",
        .on_change = ctx.payload("vswg-orient", orientChanged),
    }).styled(.{ .h_align = .left });

    const cards = a.alloc(View, 1) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source, "header"),
        .example = grid,
        .options = options,
        .source = sample_def.section(source, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    return model.pageAs(Msg, ctx, s, "VariableSizedWrapGrid", "", cards, wrap);
}
