const std = @import("std");

const zw = @import("zig_winui_reactor");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
const read = model.read;
pub const Props = @import("../../page_components.zig").Props;
const sample_def = @import("../../sample_def.zig");

pub const State = struct {
    send: *const fn (model.Msg) void,
    ir_realized_count: i32 = 0,
    ir_basic_layout: i32 = 0,
    ir_virtual_layout: i32 = 1,
    ir2_bar_count: usize = 3,
    ir2_flow_orientation: i32 = 0,
    ir2_flow_line_alignment: i32 = 0,
    ir2_flow_min_item_spacing: f64 = 8,
    ir2_flow_line_spacing: f64 = 8,
    ir2_recipe_filter: read.Text = .{},
    ir2_recipe_sort_desc: bool = false,
};

pub const Msg = union(enum) {
    ir_realized_prepared: i32,
    ir_realized_cleared,
    ir_basic_layout_changed: i32,
    ir_virtual_layout_changed: i32,
    ir2_add_bar,
    ir2_remove_bar,
    ir2_flow_orientation_changed: i32,
    ir2_flow_line_alignment_changed: i32,
    ir2_flow_min_item_spacing_changed: f64,
    ir2_flow_line_spacing_changed: f64,
    ir2_recipe_filter_changed: read.Text,
    ir2_recipe_sort_asc,
    ir2_recipe_sort_desc,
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
        .ir_realized_prepared => |idx| {
            _ = idx;
            st.ir_realized_count += 1;
        },
        .ir_realized_cleared => {
            if (st.ir_realized_count > 0) st.ir_realized_count -= 1;
        },
        .ir_basic_layout_changed => |v| st.ir_basic_layout = v,
        .ir_virtual_layout_changed => |v| st.ir_virtual_layout = v,
        .ir2_add_bar => {
            if (st.ir2_bar_count < 64) st.ir2_bar_count += 1;
        },
        .ir2_remove_bar => {
            if (st.ir2_bar_count > 0) st.ir2_bar_count -= 1;
        },
        .ir2_flow_orientation_changed => |v| st.ir2_flow_orientation = std.math.clamp(v, 0, 1),
        .ir2_flow_line_alignment_changed => |v| st.ir2_flow_line_alignment = std.math.clamp(v, 0, 3),
        .ir2_flow_min_item_spacing_changed => |v| st.ir2_flow_min_item_spacing = v,
        .ir2_flow_line_spacing_changed => |v| st.ir2_flow_line_spacing = v,
        .ir2_recipe_filter_changed => |t| st.ir2_recipe_filter = t,
        .ir2_recipe_sort_asc => st.ir2_recipe_sort_desc = false,
        .ir2_recipe_sort_desc => st.ir2_recipe_sort_desc = true,
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

var ir1_cell_ctx: u8 = 0;
var ir2_cell_ctx: u8 = 0;
var ir3_cell_ctx: u8 = 0;
var ir4_cell_ctx: u8 = 0;
var ir5_cell_ctx: u8 = 0;
var ir6_cell_ctx: u8 = 0;
var ir7_cell_ctx: u8 = 0;

fn panel(arena: std.mem.Allocator, kids: []const View, horizontal: bool, spacing: f64) !View {
    const props = try arena.create([2]zw.ui.view.GeneratedProp);
    props.* = .{
        .{ .slot = 0, .value = .{ .number = spacing } },
        .{ .slot = 1, .value = .{ .flag = if (horizontal) 1 else 0 } },
    };
    const child = try arena.create([1]zw.ui.view.GeneratedChild);
    child.* = .{.{ .slot = 0, .views = kids }};
    return zw.ui.factories.generatedWithChildren(2, 1, zw.ui.generated_controls.Desc.stack_panel, props, child);
}

fn borderChild(arena: std.mem.Allocator, child: View) !View {
    const no_props = try arena.create([0]zw.ui.view.GeneratedProp);
    const kid = try arena.create(View);
    kid.* = child;
    const kids = try arena.create([1]zw.ui.view.GeneratedChild);
    kids.* = .{.{ .slot = 0, .view = kid }};
    return zw.ui.factories.generatedWithChildren(0, 1, zw.ui.generated_controls.Desc.border, no_props, kids);
}

fn generatedShape(arena: std.mem.Allocator, descriptor: usize) !View {
    const no_props = try arena.create([0]zw.ui.view.GeneratedProp);
    const no_kids = try arena.create([0]zw.ui.view.GeneratedChild);
    return zw.ui.factories.generatedWithChildren(0, 0, descriptor, no_props, no_kids);
}

const bar_lengths = [_]f64{ 300, 25, 175, 220, 90, 260, 140, 200 };
fn barLength(index: i32) f64 {
    return bar_lengths[@intCast(@mod(@as(usize, @intCast(@max(index, 0))), bar_lengths.len))];
}
fn barHorizontalCell(_: *anyopaque, index: i32, _: []const u8, arena: std.mem.Allocator) anyerror!View {
    const rect = (try generatedShape(arena, zw.ui.generated_controls.Desc.rectangle)).styled(.{
        .width = barLength(index),
        .height = 24,
        .h_align = .left,
        .fill = .{ .theme = model.Theme.ref("SystemAccentColor") },
    });
    return (try borderChild(arena, rect)).styled(.{
        .width = 425,
        .background = .{ .theme = model.Theme.ref("SystemChromeLowColor") },
    });
}
fn barVerticalCell(_: *anyopaque, index: i32, _: []const u8, arena: std.mem.Allocator) anyerror!View {
    const rect = (try generatedShape(arena, zw.ui.generated_controls.Desc.rectangle)).styled(.{
        .width = 48,
        .height = barLength(index) / 4,
        .v_align = .top,
        .fill = .{ .theme = model.Theme.ref("SystemAccentColor") },
    });
    return (try borderChild(arena, rect)).styled(.{
        .height = 106,
        .background = .{ .theme = model.Theme.ref("SystemChromeLowColor") },
    });
}
fn barCircularCell(_: *anyopaque, index: i32, _: []const u8, arena: std.mem.Allocator) anyerror!View {
    const gray = (try generatedShape(arena, zw.ui.generated_controls.Desc.ellipse)).styled(.{
        .width = 71,
        .height = 71,
        .h_align = .center,
        .v_align = .center,
        .fill = .{ .theme = model.Theme.ref("SystemChromeLowColor") },
    });
    const blue = (try generatedShape(arena, zw.ui.generated_controls.Desc.ellipse)).styled(.{
        .width = barLength(index) / 6,
        .height = barLength(index) / 6,
        .h_align = .center,
        .v_align = .center,
        .fill = .{ .theme = model.Theme.ref("SystemAccentColor") },
    });
    const kids = try arena.alloc(View, 2);
    kids[0] = gray;
    kids[1] = blue;
    return zw.ui.factories.gridTemplate("*", "*", kids);
}

fn numberCell(_: *anyopaque, _: i32, row: []const u8, arena: std.mem.Allocator) anyerror!View {
    const n = std.fmt.parseInt(i32, row, 10) catch 0;
    const accent = @mod(n, 2) != 0;
    const text = zw.ui.factories.text(try arena.dupe(u8, row)).styled(.{
        .h_align = .center,
        .v_align = .center,
        .foreground = .{ .theme = model.Theme.ref(if (accent) "SystemControlForegroundChromeWhiteBrush" else "SystemControlForegroundBaseHighBrush") },
    });
    return (try borderChild(arena, text)).styled(.{
        .h_align = .stretch,
        .v_align = .stretch,
        .background = .{ .theme = model.Theme.ref(if (accent) "SystemControlBackgroundAccentBrush" else "SystemControlBackgroundChromeMediumBrush") },
    });
}

fn flowCell(_: *anyopaque, _: i32, row: []const u8, arena: std.mem.Allocator) anyerror!View {
    const text = zw.ui.factories.text(try arena.dupe(u8, row)).styled(.{ .h_align = .center, .v_align = .center });
    return (try borderChild(arena, text)).styled(.{
        .width = 96,
        .height = 64,
        .background = .{ .theme = model.Theme.ref("ControlFillColorDefaultBrush") },
        .border_brush = .{ .theme = model.Theme.ref("ControlStrokeColorDefaultBrush") },
        .border_thickness = .{ 1, 1, 1, 1 },
        .corner_radius = .{ 4, 4, 4, 4 },
    });
}

fn mixedCellView(is_int: bool, row: []const u8, arena: std.mem.Allocator) anyerror!View {
    if (is_int) {
        const text = zw.ui.factories.text(try arena.dupe(u8, row)).styled(.{
            .apply_style = "HeaderTextBlockStyle",
            .h_align = .center,
            .v_align = .center,
        });
        const kids = try arena.alloc(View, 1);
        kids[0] = text;
        return zw.ui.factories.gridTemplate("*", "*", kids).styled(.{
            .margin = .{ 10, 10, 10, 10 },
            .background = .{ .theme = model.Theme.ref("SystemControlBackgroundChromeMediumBrush") },
        });
    }
    const text = zw.ui.factories.text(try arena.dupe(u8, row)).styled(.{
        .padding = .{ 10, 10, 10, 10 },
        .h_align = .center,
        .v_align = .center,
        .foreground = .{ .theme = model.Theme.ref("SystemControlForegroundChromeWhiteBrush") },
        .text_wrapping = .wrap,
    });
    const kids = try arena.alloc(View, 1);
    kids[0] = text;
    return zw.ui.factories.gridTemplate("*", "*", kids).styled(.{
        .margin = .{ 10, 10, 10, 10 },
        .background = .{ .theme = model.Theme.ref("SystemControlBackgroundAccentBrush") },
    });
}

fn mixedCell(_: *anyopaque, _: i32, row: []const u8, arena: std.mem.Allocator) anyerror!View {
    return mixedCellView((std.fmt.parseInt(i32, row, 10) catch null) != null, row, arena);
}

var ir4_int_ctx: u8 = 0;
var ir4_str_ctx: u8 = 0;
var ir4_sel_ctx: u8 = 0;
fn mixedIntEx(_: *anyopaque, _: i32, row: []const u8, arena: std.mem.Allocator, _: *anyopaque, _: zw.ui.view.CellPayload) anyerror!View {
    return mixedCellView(true, row, arena);
}
fn mixedStrEx(_: *anyopaque, _: i32, row: []const u8, arena: std.mem.Allocator, _: *anyopaque, _: zw.ui.view.CellPayload) anyerror!View {
    return mixedCellView(false, row, arena);
}
fn mixedSelect(_: *anyopaque, _: i32, payload: zw.ui.view.CellPayload, _: std.mem.Allocator) ?zw.ui.view.SelectedTemplate {
    return switch (payload.tag) {
        1 => .{ .ctx = &ir4_int_ctx, .build_ex = mixedIntEx },
        2 => .{ .ctx = &ir4_str_ctx, .build_ex = mixedStrEx },
        else => null,
    };
}

const category_items = [_][]const []const u8{
    &.{ "Apricots", "Bananas", "Grapes", "Strawberries", "Watermelon", "Plums", "Blueberries" },
    &.{ "Broccoli", "Spinach", "Sweet potato", "Cauliflower", "Onion", "Brussels sprouts", "Carrots" },
    &.{ "Rice", "Quinoa", "Pasta", "Bread", "Farro", "Oats", "Barley" },
    &.{ "Steak", "Chicken", "Tofu", "Salmon", "Pork", "Chickpeas", "Eggs" },
};
fn categoryCell(_: *anyopaque, _: i32, row: []const u8, arena: std.mem.Allocator) anyerror!View {
    const title = zw.ui.factories.text(try arena.dupe(u8, row)).styled(.{
        .padding = .{ 8, 8, 8, 8 },
        .apply_style = "TitleTextBlockStyle",
    });
    var which: usize = 0;
    for ([_][]const u8{ "Fruits", "Vegetables", "Grains", "Proteins" }, 0..) |name, i| {
        if (std.mem.eql(u8, name, row)) which = i;
    }
    var chips = std.ArrayListUnmanaged(View).empty;
    for (category_items[which]) |chip| {
        const t = zw.ui.factories.text(try arena.dupe(u8, chip)).styled(.{
            .padding = .{ 6, 4, 6, 4 },
            .h_align = .center,
            .v_align = .center,
            .foreground = .{ .theme = model.Theme.ref("SystemControlForegroundChromeWhiteBrush") },
        });
        const kids = try arena.alloc(View, 1);
        kids[0] = t;
        chips.append(arena, zw.ui.factories.gridTemplate("*", "*", kids).styled(.{
            .height = 40,
            .margin = .{ 6, 6, 6, 6 },
            .background = .{ .theme = model.Theme.ref("SystemControlBackgroundAccentBrush") },
        })) catch {};
    }
    const chip_row = try panel(arena, chips.items, true, 0);
    const stack_kids = try arena.alloc(View, 2);
    stack_kids[0] = title;
    stack_kids[1] = chip_row;
    return try panel(arena, stack_kids, false, 0);
}

var ir5_chip_ctx: u8 = 0;
fn chipCell(_: *anyopaque, _: i32, row: []const u8, arena: std.mem.Allocator) anyerror!View {
    const t = zw.ui.factories.text(try arena.dupe(u8, row)).styled(.{
        .padding = .{ 10, 10, 10, 10 },
        .h_align = .center,
        .v_align = .center,
        .foreground = .{ .theme = model.Theme.ref("SystemControlForegroundChromeWhiteBrush") },
    });
    const kids = try arena.alloc(View, 1);
    kids[0] = t;
    return zw.ui.factories.gridTemplate("*", "*", kids).styled(.{
        .margin = .{ 10, 10, 10, 10 },
        .background = .{ .theme = model.Theme.ref("SystemControlBackgroundAccentBrush") },
    });
}
fn categoryItemsFor(row: []const u8) []const []const u8 {
    for ([_][]const u8{ "Fruits", "Vegetables", "Grains", "Proteins" }, 0..) |name, i| {
        if (std.mem.eql(u8, name, row)) return category_items[i];
    }
    return category_items[0];
}
fn categoryCellEx(_: *anyopaque, _: i32, row: []const u8, arena: std.mem.Allocator, vctx: *anyopaque, _: zw.ui.view.CellPayload) anyerror!View {
    const vc: *zw.ui.component.CellViewCtx = @ptrCast(@alignCast(vctx));
    const title = vc.text(row).styled(.{
        .padding = .{ 8, 8, 8, 8 },
        .apply_style = "TitleTextBlockStyle",
    });
    const inner = vc.itemsRepeater(.{
        .items = categoryItemsFor(row),
        .layout = "stack:h:8",
        .item_template = .{ .ctx = &ir5_chip_ctx, .build = chipCell },
    });
    const kids = try arena.alloc(View, 2);
    kids[0] = title;
    kids[1] = inner;
    return vc.vstack(0, kids);
}

fn colorCell(_: *anyopaque, _: i32, row: []const u8, arena: std.mem.Allocator) anyerror!View {
    const named = [_][]const u8{
        "Blue",        "BlueViolet",      "Crimson",   "DarkCyan",      "DarkGoldenrod",
        "DarkMagenta", "DarkOliveGreen",  "DarkRed",   "DarkSlateBlue", "DeepPink",
        "IndianRed",   "MediumSlateBlue", "Maroon",    "MidnightBlue",  "Peru",
        "SaddleBrown", "SteelBlue",       "OrangeRed", "Firebrick",     "DarkKhaki",
    };
    const rgb = [_]u32{
        0xFF0000FF, 0xFF8A2BE2, 0xFFDC143C, 0xFF008B8B, 0xFFB8860B,
        0xFF8B008B, 0xFF556B2F, 0xFF8B0000, 0xFF483D8B, 0xFFFF1493,
        0xFFCD5C5C, 0xFF7B68EE, 0xFF800000, 0xFF191970, 0xFFCD853F,
        0xFF8B4513, 0xFF4682B4, 0xFFFF4500, 0xFFB22222, 0xFFBDB76B,
    };
    var color: u32 = 0xFF0000FF;
    for (named, 0..) |name, i| {
        if (std.mem.eql(u8, name, row)) {
            color = rgb[i];
            break;
        }
    }
    const text = zw.ui.factories.text(try arena.dupe(u8, row)).styled(.{
        .h_align = .center,
        .v_align = .center,
        .foreground = .{ .theme = model.Theme.ref("ButtonForeground") },
    });
    return (try borderChild(arena, text)).styled(.{ .width = 200, .height = 40, .background = .{ .solid = color } });
}

fn recipeCell(_: *anyopaque, _: i32, row: []const u8, arena: std.mem.Allocator) anyerror!View {
    const n = std.fmt.parseInt(u32, row[std.mem.lastIndexOfScalar(u8, row, ' ') orelse 0 ..], 10) catch 1;
    const num = zw.ui.factories.text(try std.fmt.allocPrint(arena, "{d}", .{n})).styled(.{
        .padding = .{ 12, 12, 12, 12 },
        .font_size = 35,
        .h_align = .center,
        .foreground = .{ .theme = model.Theme.ref("SystemControlForegroundAltHighBrush") },
    });
    const num_kids = try arena.alloc(View, 1);
    num_kids[0] = num;
    const inner = (try panel(arena, num_kids, false, 0)).styled(.{
        .margin = .{ 8, 8, 8, 8 },
        .height = 75,
        .opacity = 0.8,
        .background = .{ .solid = 0xFF0078D4 },
    });
    const name = zw.ui.factories.text(try arena.dupe(u8, row)).styled(.{
        .apply_style = "TitleTextBlockStyle",
        .margin = .{ 15, 0, 10, 0 },
    });
    const ing = zw.ui.factories.text("Ingredients: Lorem ipsum dolor sit amet.").styled(.{
        .apply_style = "BodyTextBlockStyle",
        .margin = .{ 15, 0, 15, 15 },
    });
    const outer_kids = try arena.alloc(View, 3);
    outer_kids[0] = inner;
    outer_kids[1] = name;
    outer_kids[2] = ing;
    const outer = try panel(arena, outer_kids, false, 0);
    return outer.styled(.{
        .margin = .{ 5, 5, 5, 5 },
        .border_thickness = .{ 1, 1, 1, 1 },
        .border_brush = .{ .solid = 0xFF000000 },
        .background = .{ .solid = 0xFFD3D3D3 },
    });
}

const basic_layouts = [_][]const u8{ "stack:v:8", "stack:h:8", "uniform_grid:8:0:8:0" };
const virtual_layouts = [_][]const u8{ "uniform_grid:12:108:12:0", "activity_feed:12:80:108:12" };

fn onPrepared(_: model.PayloadSink, _: ?*anyopaque, args: ?*anyopaque) Msg {
    return .{ .ir_realized_prepared = read.itemsRepeaterPreparedIndexOf(args) };
}
fn onClearing(_: model.PayloadSink, _: ?*anyopaque, _: ?*anyopaque) Msg {
    return .ir_realized_cleared;
}
fn irBasicLayoutChanged(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .ir_basic_layout_changed = read.radioButtonsSelectedIndexOf(sender) orelse 0 };
}
fn irVirtualLayoutChanged(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .ir_virtual_layout_changed = read.radioButtonsSelectedIndexOf(sender) orelse 0 };
}

fn ir2FlowOrientationChanged(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .ir2_flow_orientation_changed = read.radioButtonsSelectedIndexOf(sender) orelse 0 };
}
fn ir2FlowLineAlignMsg(v: i32) Msg {
    return .{ .ir2_flow_line_alignment_changed = v };
}
fn ir2FlowMinSpacingMsg(v: f64) Msg {
    return .{ .ir2_flow_min_item_spacing_changed = v };
}
fn ir2FlowLineSpacingMsg(v: f64) Msg {
    return .{ .ir2_flow_line_spacing_changed = v };
}
fn ir2RecipeFilterMsg(text: []const u8) Msg {
    return .{ .ir2_recipe_filter_changed = read.Text.fromSlice(text) };
}

const colors = [_][]const u8{
    "Blue",          "BlueViolet",   "Crimson",        "DarkCyan",
    "DarkGoldenrod", "DarkMagenta",  "DarkOliveGreen", "DarkRed",
    "DarkSlateBlue", "DeepPink",     "IndianRed",      "MediumSlateBlue",
    "Maroon",        "MidnightBlue", "Peru",           "SaddleBrown",
    "SteelBlue",     "OrangeRed",    "Firebrick",      "DarkKhaki",
};

const recipe_count = 1000;
const ingredient_names = [_][]const u8{
    "Apricots", "Bananas", "Grapes",       "Strawberries", "Watermelon",  "Plums",            "Blueberries",
    "Broccoli", "Spinach", "Sweet potato", "Cauliflower",  "Onion",       "Brussels sprouts", "Carrots",
    "Rice",     "Quinoa",  "Pasta",        "Bread",        "Farro",       "Oats",             "Barley",
    "Steak",    "Chicken", "Tofu",         "Salmon",       "Pork",        "Chickpeas",        "Eggs",
    "Garlic",   "Lemon",   "Butter",       "Lime",         "Feta Cheese", "Parmesan Cheese",  "Breadcrumbs",
};
const RecipeDesc = struct { index: u16, n_ing: u8, ing: [7]u8 };
const recipe_catalog = blk: {
    @setEvalBranchQuota(200000);
    var out: [recipe_count]RecipeDesc = undefined;
    for (0..recipe_count) |k| {
        var r = RecipeDesc{ .index = @intCast(k), .n_ing = 4, .ing = undefined };
        r.ing[0] = @intCast(k % 7);
        r.ing[1] = @intCast(7 + (k / 7) % 7);
        r.ing[2] = @intCast(14 + (k / 49) % 7);
        r.ing[3] = @intCast(21 + (k / 343) % 7);
        var n: usize = 4;
        for (0..k % 4) |j| {
            const e: u8 = @intCast(28 + (k + j) % 7);
            var dup = false;
            for (r.ing[0..n]) |x| {
                if (x == e) {
                    dup = true;
                    break;
                }
            }
            if (!dup) {
                r.ing[n] = e;
                n += 1;
            }
        }
        r.n_ing = @intCast(n);
        out[k] = r;
    }
    break :blk out;
};

fn containsIgnoreCase(haystack: []const u8, needle: []const u8) bool {
    if (needle.len == 0) return true;
    if (needle.len > haystack.len) return false;
    var i: usize = 0;
    while (i + needle.len <= haystack.len) : (i += 1) {
        var j: usize = 0;
        while (j < needle.len) : (j += 1) {
            if (std.ascii.toLower(haystack[i + j]) != std.ascii.toLower(needle[j])) break;
        }
        if (j == needle.len) return true;
    }
    return false;
}

fn filteredRecipeNames(ctx: anytype, st: *const State) []const []const u8 {
    const a = ctx.arena.allocator();
    const filter = st.ir2_recipe_filter.slice();
    const matched = a.alloc(RecipeDesc, recipe_count) catch return &.{};
    var n: usize = 0;
    for (recipe_catalog) |r| {
        var hit = filter.len == 0;
        if (!hit) {
            for (r.ing[0..r.n_ing]) |idx| {
                if (containsIgnoreCase(ingredient_names[idx], filter)) {
                    hit = true;
                    break;
                }
            }
        }
        if (hit) {
            matched[n] = r;
            n += 1;
        }
    }
    const slice = matched[0..n];
    const SortCtx = struct {
        desc: bool,
        fn lessThan(c: @This(), lhs: RecipeDesc, rhs: RecipeDesc) bool {
            if (lhs.n_ing != rhs.n_ing) return if (c.desc) lhs.n_ing > rhs.n_ing else lhs.n_ing < rhs.n_ing;
            return lhs.index < rhs.index;
        }
    };
    std.mem.sort(RecipeDesc, slice, SortCtx{ .desc = st.ir2_recipe_sort_desc }, SortCtx.lessThan);
    const names = a.alloc([]const u8, n) catch return &.{};
    for (names, slice) |*name, r| name.* = ctx.fmt("Recipe {d}", .{r.index});
    return names;
}

const source_basic = @embedFile("ItemsRepeaterBasic.txt");

const source_virtualizing =
    "--- header\n" ++
    "Virtualizing, scrollable list of items laid out by ItemsRepeater\n" ++
    "--- xaml\n" ++
    "<!-- XAML Code -->\n" ++
    "\n" ++
    "<!-- The ItemsRepeater and ScrollViewer used: -->\n" ++
    "<ScrollViewer x:Name=\"scrollViewer\"\n" ++
    "                Height=\"400\"\n" ++
    "                IsVerticalScrollChainingEnabled=\"False\"\n" ++
    "                Padding=\"0,0,16,0\">\n" ++
    "    <ItemsRepeater\n" ++
    "            ItemsSource=\"{x:Bind NumberedItems}\"\n" ++
    "            Layout=\"{StaticResource $(Layout)}\"\n" ++
    "            ItemTemplate=\"{StaticResource $(ItemTemplate)}\" />\n" ++
    "</ScrollViewer> \n" ++
    "                    \n" ++
    "<!-- The Layout specifications used: -->\n" ++
    "                    \n" ++
    "$(SampleCodeLayout2)     \n" ++
    "                    \n" ++
    "<!-- The ItemTemplate is bound to a DataTemplateSelector called MyDataTemplateSelector. \n" ++
    "MyDataTemplateSelector is defined in the code-behind to return the Accent DataTemplate \n" ++
    "for odd-numbered-items, and returns the Normal DataTemplate for even-numbered-items \n" ++
    "(shown in C# code-behind section below). The two data templates and the XAML declaration\n" ++
    "of MyDataTemplateSelector are below: -->\n" ++
    "\n" ++
    "<MyDataTemplateSelector x:Key=\"MyDataTemplateSelector\"\n" ++
    "                            Normal=\"{StaticResource NormalItemTemplate}\"\n" ++
    "                            Accent=\"{StaticResource AccentItemTemplate}\"/>    \n" ++
    "                    \n" ++
    "<DataTemplate x:Key=\"NormalItemTemplate\" x:DataType=\"x:Int32\">\n" ++
    "    <Button HorizontalAlignment=\"Stretch\" VerticalAlignment=\"Stretch\" \n" ++
    "\t    Background=\"{ThemeResource SystemChromeLowColor}\">\n" ++
    "        <TextBlock Text=\"{x:Bind}\" />\n" ++
    "    </Button>\n" ++
    "</DataTemplate>\n" ++
    "\n" ++
    "<DataTemplate x:Key=\"AccentItemTemplate\" x:DataType=\"x:Int32\">\n" ++
    "    <Button HorizontalAlignment=\"Stretch\" VerticalAlignment=\"Stretch\" \n" ++
    "\t    Background=\"{ThemeResource SystemAccentColor}\">\n" ++
    "        <TextBlock Text=\"{x:Bind}\" />\n" ++
    "    </Button>\n" ++
    "</DataTemplate>\n" ++
    "                    \n" ++
    "<!-- The ItemsSource for this ItemsRepeater is a list of integers called NumberedItems.-->\n" ++
    "                    \n" ++
    "<!-- ActivityFeedLayout is a custom designed virtualizing layout that loads images only as you come \n" ++
    "accross them, defined in the code-behind. View the WinUI Gallery source code to see more\n" ++
    "details about this custom layout. -->";

const source_flow = @embedFile("ItemsRepeaterFlow.txt");

const source_mixed = @embedFile("ItemsRepeaterMixed.txt");

const source_nested = @embedFile("ItemsRepeaterNested.txt");

const source_animated = @embedFile("ItemsRepeaterAnimated.txt");

const source_recipes =
    "--- header\n" ++
    "Virtualized, Content-Heavy Layout with Filtering and Sorting\n" ++
    "--- xaml\n" ++
    "<!-- XAML Code: -->\n" ++
    "<ItemsRepeaterScrollHost>\n" ++
    "    <ScrollViewer>\n" ++
    "        <ItemsRepeater x:Name=\"VariedImageSizeRepeater\" \n" ++
    "\t\t\t    ItemTemplate=\"{StaticResource RecipeTemplate}\">\n" ++
    "\t    \n" ++
    "           <!-- IMPORTANT: This ItemsRepeater uses a custom-created layout \n" ++
    "\t\tcalled VariedImageSize Layout (referenced below).You can find \n" ++
    "  \t\tthe full source code for this layout in the file \n" ++
    "\t\tVariedImageSizeLayout.cs in the WinUI Gallery repo. -->\n" ++
    "\n" ++
    "            <ItemsRepeater.Layout>\n" ++
    "                <common:VariedImageSizeLayout Width=\"200\" />\n" ++
    "            </ItemsRepeater.Layout>\n" ++
    "        </ItemsRepeater>\n" ++
    "    </ScrollViewer>\n" ++
    "</ItemsRepeaterScrollHost>\n" ++
    "\n" ++
    "<!-- DataTemplate used: -->\n" ++
    "<!-- This repeater holds Recipe objects, which is a custom class defined in \n" ++
    "     the code-behind, and shown below. -->\n" ++
    "<DataTemplate x:DataType=\"l:Recipe\" x:Key=\"RecipeTemplate\">\n" ++
    "    <StackPanel BorderThickness=\"1\" Background=\"LightGray\" Margin=\"5\">\n" ++
    "        <StackPanel Background=\"{x:Bind Color}\" Margin=\"8\" Height=\"75\" Opacity=\".8\">\n" ++
    "            <TextBlock Text=\"{x:Bind Num.ToString()}\" FontSize=\"35\" TextAlignment=\"Center\" \n" ++
    "                        Padding=\"12\"  Foreground=\"{ThemeResource SystemControlForegroundAltHighBrush}\"/>\n" ++
    "        </StackPanel>\n" ++
    "        <TextBlock \n" ++
    "            x:Name=\"recipeName\" \n" ++
    "            Text=\"{x:Bind Name}\"\n" ++
    "            TextWrapping=\"Wrap\"\n" ++
    "            Margin=\"15,0,10,0\" \n" ++
    "            Style=\"{StaticResource TitleTextBlockStyle}\"/>\n" ++
    "        <TextBlock Text=\"{x:Bind Ingredients}\" Style=\"{StaticResource BodyTextBlockStyle}\" Margin=\"15,0,15,15\"/>\n" ++
    "    </StackPanel>\n" ++
    "</DataTemplate>";

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();
    const s = p.g;

    const bar_count = @min(st.ir2_bar_count, 64);
    const bars = a.alloc([]const u8, bar_count) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    for (bars, 0..) |*row, i| row.* = ctx.fmt("Bar {d}", .{i + 1});
    const basic_layout = basic_layouts[@intCast(@min(@as(i32, @max(st.ir_basic_layout, 0)), @as(i32, @intCast(basic_layouts.len - 1))))];
    const basic_builder: zw.ui.view.CellBuilder = switch (@as(i32, @max(st.ir_basic_layout, 0))) {
        1 => .{ .ctx = &ir1_cell_ctx, .build = barVerticalCell },
        2 => .{ .ctx = &ir1_cell_ctx, .build = barCircularCell },
        else => .{ .ctx = &ir1_cell_ctx, .build = barHorizontalCell },
    };
    const basic_example = ctx.scrollViewer(ctx.itemsRepeater(.{
        .items = bars,
        .layout = basic_layout,
        .item_template = basic_builder,
    }).withKey(ctx.fmt("ir-basic-{d}", .{st.ir_basic_layout}))).styled(.{ .max_height = 500 });
    const basic_options = ctx.vstack(12, &.{
        ctx.button("Add Item", .ir2_add_bar).styled(.{ .min_width = 150 }),
        ctx.button("Remove Item", .ir2_remove_bar).styled(.{ .min_width = 150 }),
        ctx.radioButtons(.{
            .items = &.{ "StackLayout - Vertical", "StackLayout - Horizontal", "UniformGridLayout" },
            .selected_index = @intCast(st.ir_basic_layout),
            .max_columns = null,
            .header = "Layout",
            .on_change = ctx.payload("ir-basic-layout", irBasicLayoutChanged),
        }),
    });

    const numbers = [_][]const u8{
        "0",  "1",  "2",  "3",  "4",  "5",  "6",  "7",  "8",  "9",
        "10", "11", "12", "13", "14", "15", "16", "17", "18", "19",
    };
    const virtual_layout = virtual_layouts[@intCast(@min(@as(i32, @max(st.ir_virtual_layout, 0)), @as(i32, @intCast(virtual_layouts.len - 1))))];
    const virtual_example = ctx.scrollViewer(ctx.itemsRepeater(.{
        .items = &numbers,
        .layout = virtual_layout,
        .item_template = .{ .ctx = &ir2_cell_ctx, .build = numberCell },
    }).withKey(ctx.fmt("ir-virtual-{d}", .{st.ir_virtual_layout}))).styled(.{ .height = 400 });
    const virtual_options = ctx.radioButtons(.{
        .items = &.{ "Uniform grid", "Custom virtualizing layout" },
        .selected_index = @intCast(st.ir_virtual_layout),
        .max_columns = null,
        .on_change = ctx.payload("ir-virtual-layout", irVirtualLayoutChanged),
    });

    const flow_items = a.alloc([]const u8, 500) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    for (flow_items, 1..) |*item, i| item.* = ctx.fmt("Item {d}", .{i});
    const min_col: i32 = @intFromFloat(@max(@as(f64, 0), @min(@as(f64, 32), st.ir2_flow_min_item_spacing)));
    const row_spacing: i32 = @intFromFloat(@max(@as(f64, 0), @min(@as(f64, 32), st.ir2_flow_line_spacing)));
    const flow_layout = if (st.ir2_flow_orientation == 1)
        ctx.fmt("uniform_grid:8:0:{d}:3", .{row_spacing})
    else
        ctx.fmt("uniform_grid:{d}:0:{d}:0", .{ min_col, row_spacing });
    var flow_repeater = ctx.itemsRepeater(.{
        .items = flow_items,
        .layout = flow_layout,
        .item_template = .{ .ctx = &ir3_cell_ctx, .build = flowCell },
    });
    flow_repeater = ctx.withEvents(flow_repeater, &.{
        .{ .event = .element_prepared, .action = ctx.payloadArgs("ir-flow-prep", onPrepared) },
        .{ .event = .element_clearing, .action = ctx.payloadArgs("ir-flow-clear", onClearing) },
    });
    const flow_example = ctx.vstack(8, &.{
        ctx.text("Scroll through 500 items. ItemsRepeater creates and recycles only the elements needed near the viewport.")
            .styled(.{ .text_wrapping = .wrap }),
        ctx.scrollViewer(flow_repeater).styled(.{
            .width = 520,
            .height = 320,
            .h_align = switch (st.ir2_flow_line_alignment) {
                1 => .center,
                2 => .right,
                3 => .stretch,
                else => .left,
            },
        }),
        ctx.text(ctx.fmt("Realized elements: {d} of 500", .{st.ir_realized_count}))
            .styled(model.body_style)
            .styled(.{ .live_setting = .polite }),
    });
    const flow_options = ctx.vstack(12, &.{
        ctx.radioButtons(.{
            .items = &.{ "Horizontal", "Vertical" },
            .selected_index = @intCast(st.ir2_flow_orientation),
            .max_columns = null,
            .header = "Orientation",
            .on_change = ctx.payload("ir2-flow-orientation", ir2FlowOrientationChanged),
        }),
        ctx.comboBoxWithPayload(&.{ "Start", "Center", "Space between", "Space evenly" }, ctx.selectionChanged("ir2-flow-line-alignment", ir2FlowLineAlignMsg), .{
            .header = "LineAlignment",
        }).styled(.{ .selected_index = st.ir2_flow_line_alignment }),
        ctx.sliderPayload(ctx.valueChanged("ir2-flow-min-spacing", ir2FlowMinSpacingMsg)).styled(.{
            .minimum = 0,
            .maximum = 32,
            .value = st.ir2_flow_min_item_spacing,
            .snaps_to = true,
            .tick_frequency = 2,
            .step_frequency = 2,
            .header = "MinItemSpacing",
        }),
        ctx.sliderPayload(ctx.valueChanged("ir2-flow-line-spacing", ir2FlowLineSpacingMsg)).styled(.{
            .minimum = 0,
            .maximum = 32,
            .value = st.ir2_flow_line_spacing,
            .snaps_to = true,
            .tick_frequency = 2,
            .step_frequency = 2,
            .header = "LineSpacing",
        }),
    });

    const mixed_items = [_][]const u8{
        "64",
        "Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua.",
        "128",
        "Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris nisi ut aliquip ex ea commodo consequat.",
        "256",
        "Duis aute irure dolor in reprehenderit in voluptate velit esse cillum dolore eu fugiat nulla pariatur.",
        "512",
        "Excepteur sint occaecat cupidatat non proident, sunt in culpa qui officia deserunt mollit anim id est laborum.",
        "1024",
    };
    const mixed_payloads = a.alloc(zw.ui.view.CellPayload, mixed_items.len) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    for (mixed_items, 0..) |item, i| {
        mixed_payloads[i] = .{ .tag = if ((std.fmt.parseInt(i32, item, 10) catch null) != null) 1 else 2 };
    }
    const mixed_example = ctx.vstack(0, &.{
        ctx.text("This is an ItemsRepeater that displays both integer and string items. It uses a DataTemplateSelector to choose the correct layout for each of its items.")
            .styled(.{ .text_wrapping = .wrap }),
        ctx.itemsRepeaterWithPayload(.{
            .items = &mixed_items,
            .layout = "uniform_grid:12:200:12:0",
            .payloads = mixed_payloads,
            .item_template = .{
                .ctx = &ir4_cell_ctx,
                .build = mixedCell,
                .selector = .{ .ctx = &ir4_sel_ctx, .select = mixedSelect },
                .payloads = mixed_payloads,
            },
        }),
    });

    const categories = [_][]const u8{ "Fruits", "Vegetables", "Grains", "Proteins" };
    const nested_example = ctx.scrollViewer(ctx.itemsRepeater(.{
        .items = &categories,
        .layout = "stack:v:8",
        .item_template = .{
            .ctx = &ir5_cell_ctx,
            .build = categoryCell,
            .build_ex = categoryCellEx,
        },
    })).styled(.{ .scroll_horizontal_bar = .auto });

    const two_cols = [_]model.GridLength{ .{ .star = 1 }, .{ .star = 1 } };
    const one_row = [_]model.GridLength{.{ .star = 1 }};
    const animated_example = ctx.grid(&one_row, &two_cols, &.{ ctx.scrollViewer(ctx.itemsRepeater(.{
        .items = &colors,
        .item_template = .{ .ctx = &ir6_cell_ctx, .build = colorCell },
    })).styled(.{
        .grid_column = 0,
        .width = 250,
        .height = 175,
    }), ctx.rectangle(.{ .radius_x = null, .radius_y = null, .stroke_thickness = 1 }).styled(.{
        .grid_column = 1,
        .width = 150,
        .height = 150,
        .margin = .{ 10, 0, 0, 0 },
        .stroke = .{ .solid = 0xFF000000 },
    }) });

    const recipe_rows = filteredRecipeNames(ctx, st);
    const recipes_example = ctx.grid(&one_row, &two_cols, &.{
        ctx.scrollViewer(ctx.itemsRepeater(.{
            .items = recipe_rows,
            .item_template = .{ .ctx = &ir7_cell_ctx, .build = recipeCell },
        })).styled(.{ .grid_column = 0, .height = 600 }),
        ctx.vstack(0, &.{
            ctx.textBoxFull(.{
                .value = st.ir2_recipe_filter.slice(),
                .header = "Filter by ingredient...",
                .on_text_changed = ctx.textChanged("ir2-recipe-filter", ir2RecipeFilterMsg),
            }).styled(.{ .width = 200, .margin = .{ 0, 0, 0, 20 }, .h_align = .left }),
            ctx.text("Sort by number of ingredients").styled(.{ .margin = .{ 0, 0, 0, 10 } }),
            ctx.button("Least to most", .ir2_recipe_sort_asc).styled(.{ .margin = .{ 0, 0, 0, 5 } }),
            ctx.button("Most to least", .ir2_recipe_sort_desc),
        }).styled(.{ .grid_column = 1, .margin = .{ 10, 0, 0, 0 } }),
    });

    const cards = a.alloc(View, 7) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_basic, "header"),
        .example = basic_example,
        .options = basic_options,
        .source = sample_def.section(source_basic, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[1] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_virtualizing, "header"),
        .example = virtual_example,
        .options = virtual_options,
        .source = sample_def.section(source_virtualizing, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[2] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_flow, "header"),
        .example = flow_example,
        .options = flow_options,
        .source = sample_def.section(source_flow, "xaml"),
        .source_open = s.source_open,
        .is_experimental = true,
    }, wrap);
    cards[3] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_mixed, "header"),
        .example = mixed_example,
        .source = sample_def.section(source_mixed, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[4] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_nested, "header"),
        .example = nested_example,
        .source = sample_def.section(source_nested, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[5] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_animated, "header"),
        .example = animated_example,
        .source = sample_def.section(source_animated, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[6] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_recipes, "header"),
        .example = recipes_example,
        .source = sample_def.section(source_recipes, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    return model.pageAs(Msg, ctx, s, "ItemsRepeater", "", cards, wrap);
}
