const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
const GridLength = model.GridLength;
pub const Props = @import("../../page_components.zig").Props;

pub const State = struct {
    send: *const fn (model.Msg) void,
    col: f64 = 0,
    row: f64 = 0,
    col_spacing: f64 = 8,
    row_spacing: f64 = 8,
};

pub const Msg = union(enum) {
    col_changed: f64,
    row_changed: f64,
    col_spacing_changed: f64,
    row_spacing_changed: f64,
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
        .col_changed => |v| st.col = v,
        .row_changed => |v| st.row = v,
        .col_spacing_changed => |v| st.col_spacing = v,
        .row_spacing_changed => |v| st.row_spacing = v,
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

fn colChanged(v: f64) Msg {
    return .{ .col_changed = v };
}
fn rowChanged(v: f64) Msg {
    return .{ .row_changed = v };
}
fn colSpacingChanged(v: f64) Msg {
    return .{ .col_spacing_changed = v };
}
fn rowSpacingChanged(v: f64) Msg {
    return .{ .row_spacing_changed = v };
}

const source = @embedFile("GridSource.txt");

fn block(fill: u32, ctx: anytype) View {
    return ctx.rectangle(.{ .radius_x = null, .radius_y = null, .stroke_thickness = null }).styled(.{
        .fill = .{ .solid = fill },
        .width = 50,
        .height = 50,
    });
}

fn optionSlider(
    ctx: anytype,
    comptime maker: *const fn (f64) Msg,
    o: struct {
        key: []const u8,
        header: []const u8,
        vertical: bool,
        value: f64,
        max: f64,
        row: i32,
        col: i32,
    },
) View {
    var slider = ctx.sliderPayload(ctx.valueChanged(o.key, maker)).styled(.{
        .minimum = 0,
        .maximum = o.max,
        .value = o.value,
        .step_frequency = 1,
        .tick_frequency = 1,
        .snaps_to = true,
    });
    if (o.vertical) {
        slider = slider.styled(.{
            .height = 100,
            .v_align = .top,
            .slider_orientation = .vertical,
            .is_direction_reversed = true,
        });
        slider = slider.withHeader(ctx.child(
            ctx.text(o.header).styled(.{ .margin = .{ 0, 0, 0, 10 } }),
        ));
    } else {
        slider = slider.styled(.{
            .header = o.header,
            .margin = .{ 16, 0, 0, 0 },
        });
    }
    return slider.at(o.row, o.col);
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();

    const s = p.g;

    const rows = [_]GridLength{ .{ .pixel = 50 }, .{ .pixel = 50 }, .{ .pixel = 50 } };
    const cols = rows;
    const ci: i32 = @intFromFloat(st.col);
    const ri: i32 = @intFromFloat(st.row);
    var grid = ctx.grid(&rows, &cols, &.{
        block(0xFFFF0000, ctx).at(ri, ci),
        block(0xFF0000FF, ctx).at(1, 0),
        block(0xFF008000, ctx).at(0, 1),
        block(0xFFFFFF00, ctx).at(1, 1),
    });
    grid.grid.column_spacing = @floatCast(st.col_spacing);
    grid.grid.row_spacing = @floatCast(st.row_spacing);
    grid = grid.styled(.{
        .background = .{ .solid = 0xFF808080 },
        .width = 240,
        .height = 160,
        .v_align = .top,
    });

    var options = ctx.gridTemplate("auto auto auto auto", "auto auto", &.{
        ctx.text("Grid").styled(model.body_style).at(0, 0),
        optionSlider(ctx, colSpacingChanged, .{
            .key = "grid-col-spacing",
            .header = "ColumnSpacing",
            .vertical = false,
            .value = st.col_spacing,
            .max = 16,
            .row = 1,
            .col = 0,
        }),
        optionSlider(ctx, rowSpacingChanged, .{
            .key = "grid-row-spacing",
            .header = "RowSpacing",
            .vertical = true,
            .value = st.row_spacing,
            .max = 16,
            .row = 1,
            .col = 1,
        }),
        ctx.text("Red block").styled(model.body_style).at(2, 0),
        optionSlider(ctx, colChanged, .{
            .key = "grid-col",
            .header = "Grid.Column",
            .vertical = false,
            .value = st.col,
            .max = 2,
            .row = 3,
            .col = 0,
        }),
        optionSlider(ctx, rowChanged, .{
            .key = "grid-row",
            .header = "Grid.Row",
            .vertical = true,
            .value = st.row,
            .max = 2,
            .row = 3,
            .col = 1,
        }),
    });
    options.grid.column_spacing = 12;
    options.grid.row_spacing = 12;

    const cards = a.alloc(View, 1) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source, "header"),
        .example = grid,
        .options = options,
        .source = sample_def.section(source, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    return model.pageAs(Msg, ctx, s, "Grid", "The Grid is used to arrange controls and content in rows and columns. Content is positioned in the grid using Grid.Row and Grid.Column attached properties.", cards, wrap);
}
