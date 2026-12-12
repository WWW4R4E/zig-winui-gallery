const std = @import("std");

const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
const read = model.read;
pub const Props = @import("../../page_components.zig").Props;

pub const State = struct {
    send: *const fn (model.Msg) void,
    iv_swappable_layout: i32 = 0,
    iv2_line_spacing: f64 = 5,
    iv2_min_item_spacing: f64 = 5,
    iv2_line_height_small: bool = false,
    iv2_stack_spacing: f64 = 5,
    iv2_min_col: f64 = 5,
    iv2_min_row: f64 = 5,
    iv2_max_rows: f64 = 3,
    iv3_selection_count: u32 = 0,
    iv3_invoked_index: i32 = -1,
    iv3_selection_mode: i32 = 2,
    iv3_invoked_enabled: bool = false,
};

pub const Msg = union(enum) {
    iv_layout_changed: i32,
    iv2_line_spacing: f64,
    iv2_min_item_spacing: f64,
    iv2_line_height: i32,
    iv2_stack_spacing: f64,
    iv2_min_col: f64,
    iv2_min_row: f64,
    iv2_max_rows: f64,
    iv2_nb_invalid,
    iv3_selection_changed: u32,
    iv3_item_invoked: i32,
    iv3_selection_mode: i32,
    iv3_invoked_enabled: bool,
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
        .iv_layout_changed => |v| st.iv_swappable_layout = v,
        .iv2_line_spacing => |v| st.iv2_line_spacing = v,
        .iv2_min_item_spacing => |v| st.iv2_min_item_spacing = v,
        .iv2_line_height => |v| st.iv2_line_height_small = (v == 0),
        .iv2_stack_spacing => |v| st.iv2_stack_spacing = v,
        .iv2_min_col => |v| st.iv2_min_col = v,
        .iv2_min_row => |v| st.iv2_min_row = v,
        .iv2_max_rows => |v| st.iv2_max_rows = v,
        .iv2_nb_invalid => {},
        .iv3_selection_changed => |v| st.iv3_selection_count = v,
        .iv3_item_invoked => |v| st.iv3_invoked_index = v,
        .iv3_selection_mode => |v| st.iv3_selection_mode = v,
        .iv3_invoked_enabled => |v| {
            st.iv3_invoked_enabled = v;
            st.iv3_invoked_index = -1;
        },
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

fn relativePanel(arena: std.mem.Allocator, kids: []const View) !View {
    const no_props = try arena.create([0]zw.ui.view.GeneratedProp);
    const child = try arena.create([1]zw.ui.view.GeneratedChild);
    child.* = .{.{ .slot = 0, .views = kids }};
    return zw.ui.factories.generatedWithChildren(0, 1, zw.ui.generated_controls.Desc.relative_panel, no_props, child);
}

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

const CellCtx = struct { state: *const model.State };
var ctx_image: CellCtx = undefined;
var ctx_lined: CellCtx = undefined;
var ctx_uniform: CellCtx = undefined;
var ctx_stack: CellCtx = undefined;

fn stateOf(app: *anyopaque) *const model.State {
    return (@as(*const CellCtx, @ptrCast(@alignCast(app)))).state;
}

fn ivLayoutChanged(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .iv_layout_changed = read.radioButtonsSelectedIndexOf(sender) orelse 0 };
}
fn iv2LineHeightChanged(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .iv2_line_height = read.radioButtonsSelectedIndexOf(sender) orelse 1 };
}
fn iv3SelectionChanged(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .iv3_selection_changed = read.itemsViewSelectedItemsCountOf(sender) orelse 0 };
}
fn iv3ItemInvoked(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .iv3_item_invoked = read.itemsViewCurrentIndexOf(sender) orelse -1 };
}
fn iv3SelectionModeChanged(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .iv3_selection_mode = read.indexOf(sender) };
}
fn iv3InvokedEnabledChanged(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .iv3_invoked_enabled = read.isCheckedOf(sender) orelse false };
}
fn nbValue(sender: ?*anyopaque, min: f64, max: f64) ?f64 {
    const v = read.numberBoxValueOf(sender);
    if (!std.math.isFinite(v)) return null;
    return std.math.clamp(v, min, max);
}
fn iv2LineSpacingChanged(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .iv2_line_spacing = nbValue(sender, 0, 100) orelse return .iv2_nb_invalid };
}
fn iv2MinItemSpacingChanged(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .iv2_min_item_spacing = nbValue(sender, 0, 100) orelse return .iv2_nb_invalid };
}
fn iv2StackSpacingChanged(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .iv2_stack_spacing = nbValue(sender, 0, 100) orelse return .iv2_nb_invalid };
}
fn iv2MinColChanged(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .iv2_min_col = nbValue(sender, 0, 100) orelse return .iv2_nb_invalid };
}
fn iv2MinRowChanged(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .iv2_min_row = nbValue(sender, 0, 100) orelse return .iv2_nb_invalid };
}
fn iv2MaxRowsChanged(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .iv2_max_rows = nbValue(sender, 1, 8) orelse return .iv2_nb_invalid };
}

const items = [_][]const u8{
    "Item 1", "Item 2", "Item 3",  "Item 4",  "Item 5",  "Item 6",  "Item 7",
    "Item 8", "Item 9", "Item 10", "Item 11", "Item 12", "Item 13",
};

fn itemIndex(title: []const u8) u32 {
    return std.fmt.parseUnsigned(u32, if (std.mem.startsWith(u8, title, "Item ")) title[5..] else "1", 10) catch 1;
}

const alt_high = model.Theme.ref("SystemControlForegroundAltHighBrush");
const base_medium = model.Theme.ref("SystemControlBackgroundBaseMediumBrush");

fn imageCell(app: *anyopaque, _: i32, title: []const u8, arena: std.mem.Allocator) anyerror!View {
    const s = stateOf(app);
    const uri = try std.fmt.allocPrint(arena, "{s}SampleMedia/LandscapeImage{d}.jpg", .{ s.assets_base, itemIndex(title) });
    const img = zw.ui.factories.image(uri).styled(.{
        .margin = .{ 4, 4, 4, 4 },
        .h_align = .center,
        .v_align = .center,
        .image_stretch = .uniform_to_fill,
    });
    const root = try arena.alloc(View, 1);
    root[0] = img;
    return zw.ui.factories.gridTemplate("*", "*", root).styled(.{
        .width = 200,
        .height = 140,
        .h_align = .left,
        .automation_name = try arena.dupe(u8, title),
    });
}

fn overlay(arena: std.mem.Allocator, title: []const u8, likes_num: u32) !View {
    const gp = zw.ui.factories;
    const name = gp.text(try arena.dupe(u8, title)).styled(.{ .foreground = .{ .theme = alt_high } });
    const likes = gp.text(try std.fmt.allocPrint(arena, "{d}", .{likes_num})).styled(.{
        .apply_style = "CaptionTextBlockStyle",
        .foreground = .{ .theme = alt_high },
    });
    const suffix = gp.text(" Likes").styled(.{
        .apply_style = "CaptionTextBlockStyle",
        .foreground = .{ .theme = alt_high },
    });
    const likes_kids = try arena.alloc(View, 2);
    likes_kids[0] = likes;
    likes_kids[1] = suffix;
    const likes_row = try panel(arena, likes_kids, true, 0);
    const stack_kids = try arena.alloc(View, 2);
    stack_kids[0] = name;
    stack_kids[1] = likes_row;
    const stack = try panel(arena, stack_kids, false, 0);
    return stack.styled(.{
        .height = 40,
        .padding = .{ 5, 1, 5, 1 },
        .v_align = .bottom,
        .background = .{ .theme = base_medium },
        .opacity = 0.75,
    });
}

fn linedFlowCell(app: *anyopaque, _: i32, title: []const u8, arena: std.mem.Allocator) anyerror!View {
    const s = stateOf(app);
    const uri = try std.fmt.allocPrint(arena, "{s}SampleMedia/LandscapeImage{d}.jpg", .{ s.assets_base, itemIndex(title) });
    const img = zw.ui.factories.image(uri).styled(.{
        .min_width = 70,
        .h_align = .center,
        .v_align = .center,
        .image_stretch = .uniform_to_fill,
    });
    const ov = try overlay(arena, title, itemIndex(title) * 7 + 11);
    const kids = try arena.alloc(View, 2);
    kids[0] = img;
    kids[1] = ov;
    return zw.ui.factories.gridTemplate("*", "*", kids).styled(.{ .automation_name = try arena.dupe(u8, title) });
}

fn uniformGridCell(app: *anyopaque, _: i32, title: []const u8, arena: std.mem.Allocator) anyerror!View {
    const s = stateOf(app);
    const uri = try std.fmt.allocPrint(arena, "{s}SampleMedia/LandscapeImage{d}.jpg", .{ s.assets_base, itemIndex(title) });
    const img = zw.ui.factories.image(uri).styled(.{
        .h_align = .center,
        .v_align = .center,
        .image_stretch = .uniform_to_fill,
    });
    const ov = try overlay(arena, title, itemIndex(title) * 7 + 11);
    const kids = try arena.alloc(View, 2);
    kids[0] = img;
    kids[1] = ov;
    return zw.ui.factories.gridTemplate("*", "*", kids).styled(.{
        .width = 150,
        .automation_name = try arena.dupe(u8, title),
    });
}

fn stackLayoutCell(app: *anyopaque, _: i32, title: []const u8, arena: std.mem.Allocator) anyerror!View {
    const s = stateOf(app);
    const gp = zw.ui.factories;
    const n = itemIndex(title);
    const uri = try std.fmt.allocPrint(arena, "{s}SampleMedia/LandscapeImage{d}.jpg", .{ s.assets_base, n });
    const img = gp.image(uri).styled(.{
        .width = 24,
        .height = 16,
        .margin = .{ 0, 4, 0, 0 },
        .h_align = .center,
        .v_align = .center,
        .image_stretch = .uniform_to_fill,
    }).named("image").alignLeftWithPanel(true).alignTopWithPanel(true);
    const name = gp.text(try arena.dupe(u8, title)).styled(.{
        .apply_style = "BaseTextBlockStyle",
        .margin = .{ 8, 0, 0, 0 },
    }).named("title").alignTopWithPanel(true).rightOf("image");
    const desc = gp.text("Lorem ipsum dolor sit amet, consectetur adipiscing elit. Integer id facilisis lectus. Cras nec convallis ante, quis pulvinar tellus.")
        .styled(.{
            .apply_style = "CaptionTextBlockStyle",
            .margin = .{ 0, 4, 8, 4 },
            .text_trimming = .word_ellipsis,
            .text_wrapping = .wrap,
        }).below("title");
    const kids = try arena.alloc(View, 3);
    kids[0] = img;
    kids[1] = name;
    kids[2] = desc;
    return (try relativePanel(arena, kids)).styled(.{
        .width = 480,
        .min_height = 80,
        .max_height = 100,
        .automation_name = try arena.dupe(u8, title),
    });
}

const source_basic = @embedFile("ItemsViewBasic.txt");

const source_swappable = @embedFile("ItemsViewSwappable.txt");

const source_selection = @embedFile("ItemsViewSelection.txt");

const ScopedItemsView = struct {
    layout: []const u8,
    builder: zw.ui.view.CellBuilder,

    fn build(ctx: *zw.ui.component.ViewCtx(Msg), c: *ScopedItemsView) View {
        return ctx.itemsView(.{
            .items = &items,
            .selection_mode = .single,
            .is_item_invoked_enabled = false,
            .layout = c.layout,
            .item_template = c.builder,
        }).styled(.{ .height = 400, .h_align = .stretch, .max_width = 500 });
    }
};

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();
    const s = p.g;

    ctx_image = .{ .state = s };
    ctx_lined = .{ .state = s };
    ctx_uniform = .{ .state = s };
    ctx_stack = .{ .state = s };

    const basic_example = ctx.vstack(0, &.{
        ctx.text("This is a basic ItemsView which uses its default StackLayout layout and a simple ItemTemplate."),
        ctx.text("Hit the Enter key, double-click or double-tap an item to invoke it.")
            .styled(.{ .margin = .{ 0, 0, 0, 15 } }),
        ctx.itemsView(.{
            .items = &items,
            .selection_mode = .single,
            .is_item_invoked_enabled = true,
            .item_template = .{ .ctx = &ctx_image, .build = imageCell },
        }).styled(.{ .width = 220, .height = 400, .h_align = .left }),
    });

    const iv2_layout: []const u8 = switch (st.iv_swappable_layout) {
        1 => std.fmt.allocPrint(a, "uniform_grid:{d}:0:{d}:{d}", .{
            st.iv2_min_col, st.iv2_min_row, @as(i32, @intFromFloat(std.math.clamp(st.iv2_max_rows, 1, 8))),
        }) catch "uniform_grid:5:0:5:3",
        2 => std.fmt.allocPrint(a, "stack:v:{d}", .{st.iv2_stack_spacing}) catch "stack:v:5",
        else => std.fmt.allocPrint(a, "lined_flow:{d}:{d}:{d}:1", .{
            st.iv2_line_spacing,
            st.iv2_min_item_spacing,
            if (st.iv2_line_height_small) @as(f64, 80) else @as(f64, 160),
        }) catch "lined_flow:5:5:160:1",
    };
    const iv2_builder: zw.ui.view.CellBuilder = switch (st.iv_swappable_layout) {
        1 => .{ .ctx = &ctx_uniform, .build = uniformGridCell },
        2 => .{ .ctx = &ctx_stack, .build = stackLayoutCell },
        else => .{ .ctx = &ctx_lined, .build = linedFlowCell },
    };
    var scoped_iv2 = ScopedItemsView{ .layout = iv2_layout, .builder = iv2_builder };
    const swappable_example = ctx.vstack(0, &.{
        ctx.text("Use the options on the right to control different layout customizations to the ItemsView below.")
            .styled(.{ .margin = .{ 0, 0, 0, 15 }, .text_wrapping = .wrap }),

        ctx.scopedAuto(ScopedItemsView, ScopedItemsView.build, &scoped_iv2),
    });

    const active_options: View = switch (st.iv_swappable_layout) {
        0 => ctx.vstack(0, &.{
            ctx.text("LinedFlowLayout settings").styled(.{ .font_weight = 600, .margin = .{ 0, 15, 0, 10 } }),
            ctx.numberBox(.{ .header = "Space between lines", .value = st.iv2_line_spacing, .minimum = 0, .maximum = 100, .small_change = 1, .spin_button_placement = .@"inline", .max_width = 250, .on_value_changed = ctx.payloadClick("iv2-ls", iv2LineSpacingChanged) }),
            ctx.numberBox(.{ .header = "Minimum space between items on a line", .value = st.iv2_min_item_spacing, .minimum = 0, .maximum = 100, .small_change = 1, .spin_button_placement = .@"inline", .max_width = 250, .on_value_changed = ctx.payloadClick("iv2-mis", iv2MinItemSpacingChanged) }),
            ctx.radioButtons(.{
                .items = &.{ "Small", "Large" },
                .selected_index = if (st.iv2_line_height_small) 0 else 1,
                .max_columns = null,
                .header = "Line height",
                .on_change = ctx.payload("iv2-lh", iv2LineHeightChanged),
            }),
        }),
        1 => ctx.vstack(0, &.{
            ctx.text("UniformGridLayout settings").styled(.{ .font_weight = 600, .margin = .{ 0, 15, 0, 10 } }),
            ctx.numberBox(.{ .header = "Minimum space between columns", .value = st.iv2_min_col, .minimum = 0, .maximum = 100, .small_change = 1, .spin_button_placement = .@"inline", .max_width = 250, .on_value_changed = ctx.payloadClick("iv2-mc", iv2MinColChanged) }),
            ctx.numberBox(.{ .header = "Minimum space between rows", .value = st.iv2_min_row, .minimum = 0, .maximum = 100, .small_change = 1, .spin_button_placement = .@"inline", .max_width = 250, .on_value_changed = ctx.payloadClick("iv2-mr", iv2MinRowChanged) }),
            ctx.numberBox(.{ .header = "Maximum number of items per row before wrapping", .value = st.iv2_max_rows, .minimum = 1, .maximum = 8, .small_change = 1, .spin_button_placement = .@"inline", .max_width = 250, .on_value_changed = ctx.payloadClick("iv2-mr2", iv2MaxRowsChanged) }),
        }),
        else => ctx.vstack(0, &.{
            ctx.text("StackLayout settings").styled(.{ .font_weight = 600, .margin = .{ 0, 15, 0, 10 } }),
            ctx.numberBox(.{ .header = "Space between rows", .value = st.iv2_stack_spacing, .minimum = 0, .maximum = 100, .small_change = 1, .spin_button_placement = .@"inline", .max_width = 250, .on_value_changed = ctx.payloadClick("iv2-ss", iv2StackSpacingChanged) }),
        }),
    };
    const swappable_options = ctx.vstack(0, &.{
        ctx.radioButtons(.{
            .items = &.{ "LinedFlowLayout", "UniformGridLayout", "StackLayout" },
            .selected_index = @intCast(st.iv_swappable_layout),
            .max_columns = null,
            .header = "Layout",
            .on_change = ctx.payload("iv-layout", ivLayoutChanged),
        }).styled(.{ .font_weight = 600 }),
        active_options,
    }).styled(.{ .min_width = 300 });

    const invocation_output = if (st.iv3_invoked_index >= 0 and st.iv3_invoked_index < items.len)
        std.fmt.allocPrint(a, "You invoked {s}.", .{items[@intCast(st.iv3_invoked_index)]}) catch ""
    else
        "";
    const selection_output = std.fmt.allocPrint(a, "You have selected {d} item(s).", .{st.iv3_selection_count}) catch "";

    const selection_example = ctx.vstack(0, &.{
        ctx.text("You can enable four different selection modes on the right."),
        ctx.text("None disables selection all together."),
        ctx.text("Single allows for only one item to be selected in the collection."),
        ctx.text("Multiple causes checkboxes to appear within the items, so that multiple items can be chosen from the collection."),
        ctx.text("Extended allows the user to select multiple items by using Ctrl+Click to select the individual items they want, or Shift+Click to select a range of contiguous items.")
            .styled(.{ .margin = .{ 0, 0, 0, 15 } }),
        ctx.itemsView(.{
            .items = &items,
            .selection_mode = @as(zw.ui.generated_controls.ItemsViewSelectionMode, @enumFromInt(st.iv3_selection_mode)),
            .is_item_invoked_enabled = st.iv3_invoked_enabled,
            .layout = "uniform_grid:5:0:5:3",
            .item_template = .{ .ctx = &ctx_uniform, .build = uniformGridCell },
            .on_change = ctx.payload("iv3-selection", iv3SelectionChanged),
            .on_item_invoked = ctx.payload("iv3-invoked", iv3ItemInvoked),
        }).styled(.{ .height = 400, .h_align = .stretch, .max_width = 500 }),
        ctx.text(invocation_output),
        ctx.text(selection_output),
    });

    var invoke_check = ctx.checkBox("", null, null);
    invoke_check.check_box.on_checked = ctx.payload("iv3-enabled", iv3InvokedEnabledChanged);
    invoke_check.check_box.on_unchecked = ctx.payload("iv3-disabled", iv3InvokedEnabledChanged);
    invoke_check = invoke_check.styled(.{
        .is_checked = if (st.iv3_invoked_enabled) .checked else .unchecked,
        .automation_name = "is item invocation enabled?",
    });

    const selection_options = ctx.vstack(0, &.{
        ctx.text("SelectionMode"),
        ctx.comboBoxWithPayload(&.{ "None", "Single", "Multiple", "Extended" }, .{
            .action = ctx.payload("iv3-mode", iv3SelectionModeChanged),
        }, .{}).styled(.{
            .selected_index = st.iv3_selection_mode,
            .automation_name = "selection mode",
        }),
        ctx.text("IsItemInvokedEnabled"),
        invoke_check,
    }).styled(.{ .min_width = 200 });

    const cards = a.alloc(View, 3) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_basic, "header"),
        .example = basic_example,
        .source = sample_def.section(source_basic, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[1] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_swappable, "header"),
        .example = swappable_example,
        .options = swappable_options,
        .source = sample_def.section(source_swappable, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[2] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_selection, "header"),
        .example = selection_example,
        .options = selection_options,
        .source = sample_def.section(source_selection, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    return model.pageAs(Msg, ctx, s, "ItemsView", "The ItemsView lets you show a collection of items using scrollable & swappable layouts.", cards, wrap);
}
