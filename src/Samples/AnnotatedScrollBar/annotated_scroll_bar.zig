const std = @import("std");

const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;

pub const State = struct {
    send: *const fn (model.Msg) void,
    max_height: f64 = 500,
    items_per_row: i32 = 1,
    labels_ready: bool = false,
};

pub const Msg = union(enum) {
    max_height_changed: f64,
    detail_offset_changed: f64,
    items_per_row_changed: i32,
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
        .max_height_changed => |v| st.max_height = v,
        .detail_offset_changed => {},
        .items_per_row_changed => |v| {
            st.labels_ready = true;
            if (st.items_per_row != v) st.items_per_row = v;
        },
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

const source = @embedFile("AnnotatedScrollBarSource.txt");

const ColorRun = struct { name: []const u8, count: usize, argb: u32 };
const color_runs = [_]ColorRun{
    .{ .name = "Azure", .count = 32, .argb = 0xFFF0FFFF },
    .{ .name = "Crimson", .count = 50, .argb = 0xFFDC143C },
    .{ .name = "Cyan", .count = 8, .argb = 0xFF00FFFF },
    .{ .name = "Fuchsia", .count = 70, .argb = 0xFFFF00FF },
    .{ .name = "Gold", .count = 90, .argb = 0xFFFFD700 },
};
const item_width: f64 = 120;
const item_height: f64 = 90;

fn offsetOfItem(index: usize, per_row: usize) f64 {
    return item_height * @as(f64, @floatFromInt(index / per_row));
}

fn colorAtIndex(index: usize) []const u8 {
    var cum: usize = 0;
    for (color_runs) |run| {
        cum += run.count;
        if (index < cum) return run.name;
    }
    return color_runs[color_runs.len - 1].name;
}

fn detailLabelFor(comptime per_row: usize) *const fn (f64, []u8) []const u8 {
    return struct {
        fn label(offset: f64, buf: []u8) []const u8 {
            _ = buf;
            const boundaries = [_]usize{
                31,
                31 + 50,
                31 + 50 + 8,
                31 + 50 + 8 + 70,
                31 + 50 + 8 + 70 + 90,
            };
            for (boundaries, 0..) |idx, name_i| {
                if (offset <= offsetOfItem(idx, per_row)) return color_runs[name_i].name;
            }
            return color_runs[color_runs.len - 1].name;
        }
    }.label;
}
fn detailMsg(offset: f64) Msg {
    return .{ .detail_offset_changed = offset };
}

var swatch_cell_ctx: u8 = 0;

fn swatchView(arena: std.mem.Allocator, rgba: u32) anyerror!View {
    _ = arena;
    return (View{ .grid = .{ .children = &.{} } }).styled(.{
        .width = 112,
        .height = 82,
        .margin = .{ 4, 4, 4, 4 },
        .background = .{ .solid = rgba },
        .corner_radius = .{ 4, 4, 4, 4 },
    });
}

fn swatchCell(_: *anyopaque, _: i32, _: []const u8, arena: std.mem.Allocator) anyerror!View {
    return swatchView(arena, 0xFF000000);
}

fn swatchCellEx(
    _: *anyopaque,
    _: i32,
    _: []const u8,
    arena: std.mem.Allocator,
    _: *anyopaque,
    payload: zw.ui.view.CellPayload,
) anyerror!View {
    var rgba: u32 = 0xFF000000;
    for (payload.fields) |f| {
        if (!std.mem.eql(u8, f.name, "rgba")) continue;
        switch (f.value) {
            .number => |n| {
                if (n >= 0 and n <= 4_294_967_295.0 and @floor(n) == n) rgba = @intFromFloat(n);
            },
            else => {},
        }
    }
    return swatchView(arena, rgba);
}

fn swatchKey(_: *anyopaque, index: usize, display: []const u8, arena: std.mem.Allocator) anyerror![]const u8 {
    return std.fmt.allocPrint(arena, "{s}-{d}", .{ display, index });
}
var swatch_key_ctx: u8 = 0;

fn perRowFromWidth(width: f64) i32 {
    if (width == 0) return 1;
    return @intFromFloat(@max(width / item_width, 1.0));
}
fn sizeChangedMsg(width: f64) Msg {
    return .{ .items_per_row_changed = perRowFromWidth(width) };
}
fn maxHeightMsg(v: f64) Msg {
    return .{ .max_height_changed = v };
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();

    const s = p.g;
    const per_row: usize = if (st.items_per_row > 0) @intCast(st.items_per_row) else 1;

    var labels = std.ArrayListUnmanaged([]const u8).empty;
    var payloads = std.ArrayListUnmanaged(zw.ui.view.CellPayload).empty;
    for (color_runs) |run| {
        for (0..run.count) |_| {
            labels.append(a, run.name) catch {};
            const fields = a.alloc(zw.ui.view.CellField, 1) catch continue;
            fields[0] = .{ .name = "rgba", .value = .{ .number = @floatFromInt(run.argb) } };
            payloads.append(a, .{ .fields = fields }) catch {};
        }
    }
    const swatch_builder: zw.ui.view.CellBuilder = .{
        .ctx = &swatch_cell_ctx,
        .build = swatchCell,
        .build_ex = swatchCellEx,
        .payloads = payloads.items,
    };
    const repeater = ctx.withEvents(ctx.itemsRepeaterWithPayload(.{
        .items = labels.items,

        .layout = "uniform_grid:0:0:0:0",
        .selector = .{ .ctx = &swatch_key_ctx, .select = swatchKey },
        .payloads = payloads.items,
        .item_template = swatch_builder,
    }).styled(.{ .margin = .{ 2, 2, 2, 2 } }), &.{.{
        .event = .items_repeater_size_changed,
        .action = ctx.itemsRepeaterSizeChanged("asb-size", sizeChangedMsg),
    }});
    const scroll_view = ctx.scrollView(repeater, .{
        .vertical_scroll_bar_visibility = .hidden,
    }).styled(.{
        .grid_column = 0,
        .max_width = 800,
        .max_height = 500,
        .background = .{ .solid = 0xFFD3D3D3 },
    }).named("asb-scrollview");

    var offset: usize = 0;

    const rail_labels = a.alloc(zw.ui.component.AnnotatedScrollBarLabelSpec, color_runs.len) catch
        return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    for (color_runs, 0..) |run, i| {
        rail_labels[i] = .{ .name = run.name, .offset = offsetOfItem(offset, per_row) };
        offset += run.count;
    }

    var detail_action = ctx.detailLabelRequested("asb-detail", detailLabelFor(1), detailMsg);
    inline for (1..33) |n| {
        if (per_row == n) detail_action = ctx.detailLabelRequested("asb-detail", detailLabelFor(n), detailMsg);
    }
    var bar = ctx.annotatedScrollBarWithDetailLabels(.{ .small_change = 1 }, .{
        .on_detail_label_requested = detail_action,
    });

    if (st.labels_ready) bar = ctx.annotatedScrollBarWithLabels(bar, rail_labels);
    bar = ctx.linkScrollController(bar.named("asb-bar"), "asb-scrollview");
    bar = bar.styled(.{
        .grid_column = 1,
        .max_height = st.max_height,
        .margin = .{ 4, 0, 48, 0 },
        .h_align = .right,
    });

    const grid = ctx.gridTemplate("auto", "* auto", &.{
        scroll_view,
        bar,
    });

    const options = ctx.vstack(0, &.{
        ctx.text("Changing the AnnotatedScrollBar height refreshes its Labels layout.").styled(model.body_style).styled(.{ .v_align = .center }),
        ctx.sliderPayload(ctx.valueChanged("asb-max-height", maxHeightMsg)).styled(.{
            .minimum = 100,
            .maximum = 500,
            .value = st.max_height,
            .header = "AnnotatedScrollBar maximum height:",
            .margin = .{ 0, 10, 0, 0 },
        }),
    }).styled(.{ .min_width = 200 });

    const cards = a.alloc(View, 1) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source, "header"),
        .example = grid,
        .options = options,
        .source = sample_def.section(source, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    return model.pageAs(Msg, ctx, s, "AnnotatedScrollBar", "The AnnotatedScrollBar lets you navigate through a large collection of items via a clickable rail with labels which act as markers.", cards, wrap);
}
