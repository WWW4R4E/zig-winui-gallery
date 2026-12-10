const std = @import("std");

const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;

pub const State = struct {
    send: *const fn (model.Msg) void,
    gv1_click_output: []const u8 = "",
    gv3_click_output: []const u8 = "",
    gv3_selection_output: []const u8 = "",
    gv3_item_click_enabled: bool = false,
    gv3_flow_rtl: bool = false,
    gv3_selection_mode: i32 = 1,
    gv3_can_drag: bool = false,
    gv3_can_reorder: bool = false,
    gv3_allow_drop: bool = false,
    gv3_template: i32 = 0,
    gv2_col_space: f64 = 5,
    gv2_row_space: f64 = 5,
    gv2_wrap: i32 = 3,
};

pub const Msg = union(enum) {
    gv_item_click: struct { card: u8, title: []const u8 },
    gv3_selection_changed: ?u32,
    gv3_item_click_enabled: bool,
    gv3_flow_toggle,
    gv3_selection_mode: i32,
    gv3_can_drag: bool,
    gv3_can_reorder: bool,
    gv3_allow_drop: bool,
    gv3_template: i32,
    gv2_col_space: f64,
    gv2_row_space: f64,
    gv2_wrap: i32,
    gv2_nb_invalid,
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
        .gv2_col_space => |v| st.gv2_col_space = v,
        .gv2_row_space => |v| st.gv2_row_space = v,
        .gv2_wrap => |v| st.gv2_wrap = v,
        .gv2_nb_invalid => {},
        .gv_item_click => |r| {
            const text = std.fmt.allocPrint(std.heap.page_allocator, "You clicked {s}.", .{r.title}) catch "You clicked .";
            if (r.card == 1) st.gv1_click_output = text else st.gv3_click_output = text;
        },
        .gv3_selection_changed => |count| st.gv3_selection_output = if (count) |n|
            (std.fmt.allocPrint(std.heap.page_allocator, "You have selected {d} item(s).", .{n}) catch "")
        else
            "",
        .gv3_item_click_enabled => |v| {
            st.gv3_item_click_enabled = v;
            st.gv3_click_output = "";
        },
        .gv3_flow_toggle => st.gv3_flow_rtl = !st.gv3_flow_rtl,
        .gv3_selection_mode => |v| {
            st.gv3_selection_mode = v;
            if (v == 0) st.gv3_selection_output = "";
        },
        .gv3_can_drag => |v| st.gv3_can_drag = v,
        .gv3_can_reorder => |v| st.gv3_can_reorder = v,
        .gv3_allow_drop => |v| st.gv3_allow_drop = v,
        .gv3_template => |v| st.gv3_template = v,
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

fn imageCellView(ctx: anytype, arena: std.mem.Allocator, base: []const u8, title: []const u8) View {
    const n = std.fmt.parseUnsigned(u32, if (std.mem.startsWith(u8, title, "Item ")) title[5..] else "1", 10) catch 1;
    const uri = std.fmt.allocPrint(arena, "{s}SampleMedia/LandscapeImage{d}.jpg", .{ base, n }) catch "";
    return ctx.image(uri).styled(.{
        .width = 190,
        .height = 130,
        .image_stretch = .uniform_to_fill,
        .automation_name = title,
    });
}

fn overlayCell(ctx: anytype, arena: std.mem.Allocator, base: []const u8, title: []const u8, likes: u32) View {
    const n = std.fmt.parseUnsigned(u32, if (std.mem.startsWith(u8, title, "Item ")) title[5..] else "1", 10) catch 1;
    const img_uri = std.fmt.allocPrint(arena, "{s}SampleMedia/LandscapeImage{d}.jpg", .{ base, n }) catch "";
    const img = ctx.image(img_uri).styled(.{ .image_stretch = .uniform_to_fill });

    const alt_high = model.Theme.ref("SystemControlForegroundAltHighBrush");
    const base_medium = model.Theme.ref("SystemControlBackgroundBaseMediumBrush");
    const title_text = ctx.text(title).styled(.{ .foreground = .{ .theme = alt_high } });
    const likes_text = ctx.text(std.fmt.allocPrint(arena, "{d}", .{likes}) catch "").styled(.{
        .apply_style = "CaptionTextBlockStyle",
        .foreground = .{ .theme = alt_high },
    });
    const likes_suffix = ctx.text(" Likes").styled(.{
        .apply_style = "CaptionTextBlockStyle",
        .foreground = .{ .theme = alt_high },
    });
    const likes_row = ctx.hstack(0, &.{ likes_text, likes_suffix });
    const overlay = ctx.vstack(0, &.{ title_text, likes_row }).styled(.{
        .height = 40,
        .padding = .{ 5, 1, 5, 1 },
        .v_align = .bottom,
        .background = .{ .theme = base_medium },
        .opacity = 0.75,
    });
    const rows = [_]model.GridLength{.{ .star = 1 }};
    const cols = [_]model.GridLength{.{ .star = 1 }};
    return ctx.grid(&rows, &cols, &.{ img, overlay }).styled(.{
        .width = 100,
        .corner_radius = .{ 4, 4, 4, 4 },
        .automation_name = title,
    });
}

const tiles = [_][]const u8{
    "Item 1", "Item 2", "Item 3", "Item 4",
    "Item 5", "Item 6", "Item 7", "Item 8",
};

const descriptions = [_][]const u8{
    "Lorem ipsum dolor sit amet, consectetur adipiscing elit. Integer id facilisis lectus. Cras nec convallis ante, quis pulvinar tellus. Integer dictum accumsan pulvinar. Pellentesque eget enim sodales sapien vestibulum consequat.",
    "Nullam eget mattis metus. Donec pharetra, tellus in mattis tincidunt, magna ipsum gravida nibh, vitae lobortis ante odio vel quam.",
    "Quisque accumsan pretium ligula in faucibus. Mauris sollicitudin augue vitae lorem cursus condimentum quis ac mauris. Pellentesque quis turpis non nunc pretium sagittis. Nulla facilisi. Maecenas eu lectus ante. Proin eleifend vel lectus non tincidunt. Fusce condimentum luctus nisi, in elementum ante tincidunt nec.",
    "Aenean in nisl at elit venenatis blandit ut vitae lectus. Praesent in sollicitudin nunc. Pellentesque justo augue, pretium at sem lacinia, scelerisque semper erat. Ut cursus tortor at metus lacinia dapibus.",
    "Ut consequat magna luctus justo egestas vehicula. Integer pharetra risus libero, et posuere justo mattis et.",
    "Proin malesuada, libero vitae aliquam venenatis, diam est faucibus felis, vitae efficitur erat nunc non mauris. Suspendisse at sodales erat.",
    "Aenean vulputate, turpis non tincidunt ornare, metus est sagittis erat, id lobortis orci odio eget quam. Suspendisse ex purus, lobortis quis suscipit a, volutpat vitae turpis.",
    "Duis facilisis, quam ut laoreet commodo, elit ex aliquet massa, non varius tellus lectus et nunc. Donec vitae risus ut ante pretium semper. Phasellus consectetur volutpat orci, eu dapibus turpis. Fusce varius sapien eu mattis pharetra.",
};

fn ownedTitle(text: anytype) []const u8 {
    return std.heap.page_allocator.dupe(u8, text.slice()) catch "";
}
fn gv1ItemClick(_: model.PayloadSink, _: ?*anyopaque, args: ?*anyopaque) Msg {
    return .{ .gv_item_click = .{ .card = 1, .title = ownedTitle(model.read.itemClickTextOf(args)) } };
}
fn gv3ItemClick(_: model.PayloadSink, _: ?*anyopaque, args: ?*anyopaque) Msg {
    return .{ .gv_item_click = .{ .card = 3, .title = ownedTitle(model.read.itemClickTextOf(args)) } };
}
fn gv3Selection(count: ?u32) Msg {
    return .{ .gv3_selection_changed = count };
}
fn gv3TemplatePayload(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    const idx = model.read.radioButtonsSelectedIndexOf(sender) orelse 0;
    return .{ .gv3_template = std.math.clamp(idx, 0, 3) };
}

const TemplateCtx = struct { state: *const model.State };
var tpl_ctx_0: TemplateCtx = undefined;
var tpl_ctx_1: TemplateCtx = undefined;
var tpl_ctx_2: TemplateCtx = undefined;
var tpl_ctx_3: TemplateCtx = undefined;
fn gv3ModeChanged(i: i32) Msg {
    return .{ .gv3_selection_mode = i };
}
fn gv2NbValue(sender: ?*anyopaque, min: f64, max: f64) ?f64 {
    const v = model.read.numberBoxValueOf(sender);
    if (!std.math.isFinite(v)) return null;
    return std.math.clamp(v, min, max);
}
fn gv2ColPayload(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .gv2_col_space = gv2NbValue(sender, 0, 100) orelse return .gv2_nb_invalid };
}
fn gv2RowPayload(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .gv2_row_space = gv2NbValue(sender, 0, 100) orelse return .gv2_nb_invalid };
}
fn gv2WrapPayload(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    const v = gv2NbValue(sender, 1, 8) orelse return .gv2_nb_invalid;
    return .{ .gv2_wrap = @intFromFloat(v) };
}
fn gv3FlowClick(_: model.PayloadSink) Msg {
    return .gv3_flow_toggle;
}
fn gv3ClickOn(_: model.PayloadSink) Msg {
    return .{ .gv3_item_click_enabled = true };
}
fn gv3ClickOff(_: model.PayloadSink) Msg {
    return .{ .gv3_item_click_enabled = false };
}
fn gv3DragOn(_: model.PayloadSink) Msg {
    return .{ .gv3_can_drag = true };
}
fn gv3DragOff(_: model.PayloadSink) Msg {
    return .{ .gv3_can_drag = false };
}
fn gv3ReorderOn(_: model.PayloadSink) Msg {
    return .{ .gv3_can_reorder = true };
}
fn gv3ReorderOff(_: model.PayloadSink) Msg {
    return .{ .gv3_can_reorder = false };
}
fn gv3DropOn(_: model.PayloadSink) Msg {
    return .{ .gv3_allow_drop = true };
}
fn gv3DropOff(_: model.PayloadSink) Msg {
    return .{ .gv3_allow_drop = false };
}

fn imageIndex(title: []const u8) u32 {
    return std.fmt.parseUnsigned(u32, if (std.mem.startsWith(u8, title, "Item ")) title[5..] else "1", 10) catch 1;
}

fn panel(arena: std.mem.Allocator, kids: []const View, horizontal: bool) !View {
    const props = try arena.create([2]zw.ui.view.GeneratedProp);
    props.* = .{
        .{ .slot = 0, .value = .{ .number = 0 } },
        .{ .slot = 1, .value = .{ .flag = if (horizontal) 1 else 0 } },
    };
    const child = try arena.create([1]zw.ui.view.GeneratedChild);
    child.* = .{.{ .slot = 0, .views = kids }};
    return zw.ui.factories.generatedWithChildren(2, 1, zw.ui.generated_controls.Desc.stack_panel, props, child);
}

fn relativePanel(arena: std.mem.Allocator, kids: []const View) !View {
    const no_props = try arena.create([0]zw.ui.view.GeneratedProp);
    const child = try arena.create([1]zw.ui.view.GeneratedChild);
    child.* = .{.{ .slot = 0, .views = kids }};
    return zw.ui.factories.generatedWithChildren(0, 1, zw.ui.generated_controls.Desc.relative_panel, no_props, child);
}

fn withItemContainerMargin(ctx: anytype, v: View, margin: [4]f32) View {
    if (v != .generated) return v;
    const old = v.generated.props;
    const props = ctx.aa().alloc(zw.ui.view.GeneratedProp, old.len + 1) catch return v;
    @memcpy(props[0..old.len], old);
    props[old.len] = .{ .slot = 6, .value = .{ .container_margin = margin } };
    var out = v;
    out.generated.props = props;
    return out;
}

fn imageTemplateCell(app: *anyopaque, _: i32, row: []const u8, arena: std.mem.Allocator) anyerror!View {
    const s: *const model.State = (@as(*const TemplateCtx, @ptrCast(@alignCast(app)))).state;
    const uri = try std.fmt.allocPrint(arena, "{s}SampleMedia/LandscapeImage{d}.jpg", .{ s.assets_base, imageIndex(row) });
    return zw.ui.factories.image(uri).styled(.{
        .width = 190,
        .height = 130,
        .image_stretch = .uniform_to_fill,
        .automation_name = try arena.dupe(u8, row),
    });
}

fn iconTextTemplateCell(app: *anyopaque, _: i32, row: []const u8, arena: std.mem.Allocator) anyerror!View {
    const s: *const model.State = (@as(*const TemplateCtx, @ptrCast(@alignCast(app)))).state;
    const gp = zw.ui.factories;
    const n = imageIndex(row);
    const uri = try std.fmt.allocPrint(arena, "{s}SampleMedia/LandscapeImage{d}.jpg", .{ s.assets_base, n });
    const idx: usize = if (n >= 1 and n <= descriptions.len) @intCast(n - 1) else 0;

    const img = gp.image(uri).styled(.{
        .width = 18,
        .height = 18,
        .margin = .{ 0, 4, 0, 0 },
        .image_stretch = .uniform,
    }).named("image").alignLeftWithPanel(true).alignTopWithPanel(true);
    const title = gp.text(try arena.dupe(u8, row)).styled(.{
        .apply_style = "BaseTextBlockStyle",
        .margin = .{ 8, 0, 0, 0 },
    }).named("title").alignTopWithPanel(true).rightOf("image");
    const desc = gp.text(descriptions[idx]).styled(.{
        .apply_style = "CaptionTextBlockStyle",
        .margin = .{ 0, 4, 8, 0 },
        .text_trimming = .word_ellipsis,
        .text_wrapping = .wrap,
    }).below("title");
    const kids = try arena.alloc(View, 3);
    kids[0] = img;
    kids[1] = title;
    kids[2] = desc;
    return (try relativePanel(arena, kids)).styled(.{
        .width = 280,
        .min_height = 160,
        .automation_name = try arena.dupe(u8, row),
    });
}

fn imageTextTemplateCell(app: *anyopaque, _: i32, row: []const u8, arena: std.mem.Allocator) anyerror!View {
    const s: *const model.State = (@as(*const TemplateCtx, @ptrCast(@alignCast(app)))).state;
    const gp = zw.ui.factories;
    const n = imageIndex(row);
    const uri = try std.fmt.allocPrint(arena, "{s}SampleMedia/LandscapeImage{d}.jpg", .{ s.assets_base, n });
    const img = gp.image(uri).styled(.{ .height = 100, .image_stretch = .fill, .v_align = .top });
    const title = gp.text(try arena.dupe(u8, row)).styled(.{ .apply_style = "SubtitleTextBlockStyle", .margin = .{ 0, 0, 0, 8 } });
    const views = gp.text(try std.fmt.allocPrint(arena, "{d}", .{n * 13})).styled(.{ .apply_style = "CaptionTextBlockStyle" });
    const views_label = gp.text(" Views ").styled(.{ .apply_style = "CaptionTextBlockStyle" });
    const likes = gp.text(try std.fmt.allocPrint(arena, "{d}", .{n * 7})).styled(.{ .apply_style = "CaptionTextBlockStyle" });
    const likes_label = gp.text(" Likes").styled(.{ .apply_style = "CaptionTextBlockStyle" });
    const views_kids = try arena.alloc(View, 2);
    views_kids[0] = views;
    views_kids[1] = views_label;
    const likes_kids = try arena.alloc(View, 2);
    likes_kids[0] = likes;
    likes_kids[1] = likes_label;
    const views_row = try panel(arena, views_kids, true);
    const likes_row = try panel(arena, likes_kids, true);
    const stack_kids = try arena.alloc(View, 3);
    stack_kids[0] = title;
    stack_kids[1] = views_row;
    stack_kids[2] = likes_row;
    const stack = try panel(arena, stack_kids, false);
    const main_kids = try arena.alloc(View, 2);
    main_kids[0] = img;
    main_kids[1] = stack.styled(.{ .grid_column = 1, .margin = .{ 8, 0, 0, 8 } });
    return gp.gridTemplate("*", "auto *", main_kids).styled(.{ .width = 280 });
}

fn textTemplateCell(_: *anyopaque, _: i32, row: []const u8, arena: std.mem.Allocator) anyerror!View {
    const kids = try arena.alloc(View, 1);
    kids[0] = zw.ui.factories.text(try arena.dupe(u8, row)).styled(.{
        .apply_style = "TitleTextBlockStyle",
        .margin = .{ 8, 0, 0, 0 },
    });
    return (try panel(arena, kids, true)).styled(.{ .width = 240 });
}

const source_basic = @embedFile("GridViewBasic.txt");

const source_layout = @embedFile("GridViewLayout.txt");

const source_content = @embedFile("GridViewContent.txt");

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();

    const s = p.g;

    const intro1 = ctx.text("This is a basic GridView that has the full source code below.\nOther samples on this page display only the additional markup needed to customize the specific GridView.")
        .styled(.{ .margin = .{ 0, 0, 0, 15 }, .text_wrapping = .wrap });
    const basic_views = a.alloc(View, tiles.len) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    for (basic_views, tiles) |*slot, title| slot.* = imageCellView(ctx, a, s.assets_base, title);
    const grid1 = ctx.gridViewPanel(basic_views, .{
        .selection_mode = .single,
        .is_item_click_enabled = true,
        .on_item_click = ctx.payloadArgs("gv1-click", gv1ItemClick),
    }).styled(.{ .h_align = .stretch });
    const card1_example = ctx.vstack(0, &.{
        intro1,
        grid1,
        ctx.text(st.gv1_click_output).styled(.{ .apply_style = "OutputTextBlockStyle" }).named("ClickOutput0"),
    });

    const intro2 = ctx.text("Use the options on the right to control different layout customizations to the GridView below.")
        .styled(.{ .margin = .{ 0, 0, 0, 15 }, .text_wrapping = .wrap });
    const likes = [_]u32{ 54, 62, 97, 22, 32, 12, 41, 75 };
    const views = a.alloc(View, tiles.len) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    for (views, tiles, likes) |*slot, title, like| {
        slot.* = overlayCell(ctx, a, s.assets_base, title, like);
    }
    const grid2_panel = ctx.gridViewPanel(views, .{
        .maximum_rows_or_columns = st.gv2_wrap,
    });
    const grid2 = withItemContainerMargin(ctx, grid2_panel, .{
        @floatCast(st.gv2_col_space),
        @floatCast(st.gv2_row_space),
        @floatCast(st.gv2_col_space),
        @floatCast(st.gv2_row_space),
    }).styled(.{ .h_align = .stretch });
    const card2_example = ctx.vstack(0, &.{ intro2, grid2 });

    const nb_col = ctx.numberBox(.{
        .value = st.gv2_col_space,
        .header = "Space between columns",
        .minimum = 0,
        .maximum = 100,
        .small_change = 1,
        .spin_button_placement = .@"inline",
        .on_value_changed = ctx.payloadClick("gv2-col", gv2ColPayload),
    }).styled(.{ .width = 250, .margin = .{ 0, 0, 0, 16 }, .automation_name = "Space between columns" });
    const nb_row = ctx.numberBox(.{
        .value = st.gv2_row_space,
        .header = "Space between rows",
        .minimum = 0,
        .maximum = 100,
        .small_change = 1,
        .spin_button_placement = .@"inline",
        .on_value_changed = ctx.payloadClick("gv2-row", gv2RowPayload),
    }).styled(.{ .width = 250, .margin = .{ 0, 0, 0, 16 }, .automation_name = "Space between rows" });
    const nb_wrap = ctx.numberBox(.{
        .value = @floatFromInt(st.gv2_wrap),
        .header = "Maximum number of items before wrapping",
        .minimum = 1,
        .maximum = 8,
        .small_change = 1,
        .spin_button_placement = .@"inline",
        .on_value_changed = ctx.payloadClick("gv2-wrap", gv2WrapPayload),
    }).styled(.{ .width = 250, .margin = .{ 0, 0, 0, 16 }, .automation_name = "Maximum number of items before wrapping" });
    const card2_options = ctx.vstack(0, &.{ nb_col, nb_row, nb_wrap });

    tpl_ctx_0 = .{ .state = s };
    tpl_ctx_1 = .{ .state = s };
    tpl_ctx_2 = .{ .state = s };
    tpl_ctx_3 = .{ .state = s };
    const builder: zw.ui.view.CellBuilder = switch (st.gv3_template) {
        0 => .{ .ctx = @ptrCast(&tpl_ctx_0), .build = imageTemplateCell },
        1 => .{ .ctx = @ptrCast(&tpl_ctx_1), .build = iconTextTemplateCell },
        2 => .{ .ctx = @ptrCast(&tpl_ctx_2), .build = imageTextTemplateCell },
        else => .{ .ctx = @ptrCast(&tpl_ctx_3), .build = textTemplateCell },
    };
    const grid3 = ctx.gridView(.{
        .items = &tiles,
        .item_template = builder,
        .selection_mode = @fromBackingInt(@intCast(@as(u8, @intCast(st.gv3_selection_mode)))),
        .is_item_click_enabled = st.gv3_item_click_enabled,
        .can_drag_items = st.gv3_can_drag,
        .can_reorder_items = st.gv3_can_reorder,
        .on_item_click = ctx.payloadArgs("gv3-click", gv3ItemClick),
        .on_selection_changed = ctx.gridViewSelectionChanged("gv3-sel", gv3Selection).action,
    }).styled(.{
        .h_align = .stretch,
        .allow_drop = st.gv3_allow_drop,
        .flow_direction = if (st.gv3_flow_rtl) .right_to_left else .left_to_right,
    });

    const templates = ctx.radioButtons(.{
        .items = &.{ "Image", "Icon/Text", "Image/Text", "Text" },
        .selected_index = @intCast(st.gv3_template),
        .max_columns = null,
        .header = "ItemTemplate",
        .on_change = ctx.payload("gv3-tpl", gv3TemplatePayload),
    });
    const reverse_flow = ctx.toggleButton(ctx.text("Reverse FlowDirection"), .{
        .is_checked = st.gv3_flow_rtl,
        .is_three_state = false,
        .on_click = ctx.bindAuto(.gv3_flow_toggle),
    }).styled(.{ .margin = .{ 0, 8, 0, 0 } });
    const props_header = ctx.text("GridView Properties")
        .styled(.{ .margin = .{ 0, 18, 0, 10 } });
    const instr1 = ctx.text("In order to drag, drop, and reorder items within the GridView, make sure the last three boxes are checked below.")
        .styled(.{ .max_width = 150, .font_size = 13, .text_wrapping = .wrap });
    const instr2 = ctx.text("Turning on IsItemClickEnabled will allow the user to click on an item (and print output below the GridView), regardless of selection mode.")
        .styled(.{ .max_width = 150, .font_size = 13, .text_wrapping = .wrap });
    const cb_click = ctx.checkBox(
        "IsItemClickEnabled",
        .{ .gv3_item_click_enabled = true },
        .{ .gv3_item_click_enabled = false },
    ).styled(.{ .is_checked = if (st.gv3_item_click_enabled) .checked else .unchecked });
    const cb_drag = ctx.checkBox(
        "CanDragItems",
        .{ .gv3_can_drag = true },
        .{ .gv3_can_drag = false },
    ).styled(.{ .is_checked = if (st.gv3_can_drag) .checked else .unchecked });
    const cb_reorder = ctx.checkBox(
        "CanReorderItems",
        .{ .gv3_can_reorder = true },
        .{ .gv3_can_reorder = false },
    ).styled(.{ .is_checked = if (st.gv3_can_reorder) .checked else .unchecked });
    const cb_drop = ctx.checkBox(
        "AllowDrop",
        .{ .gv3_allow_drop = true },
        .{ .gv3_allow_drop = false },
    ).styled(.{ .is_checked = if (st.gv3_allow_drop) .checked else .unchecked });
    const selection_combo = ctx.comboBoxWithPayload(
        &.{ "None", "Single", "Multiple", "Extended" },
        ctx.selectionChanged("gv3-mode", gv3ModeChanged),
        .{ .header = "SelectionMode" },
    ).styled(.{ .margin = .{ 0, 12, 0, 0 }, .selected_index = st.gv3_selection_mode });
    const card3_options = ctx.vstack(0, &.{
        templates,
        reverse_flow,
        props_header,
        instr1,
        instr2,
        cb_click,
        cb_drag,
        cb_reorder,
        cb_drop,
        selection_combo,
    });

    const cards = a.alloc(View, 3) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_basic, "header"),
        .example = card1_example,
        .source = sample_def.section(source_basic, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[1] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_layout, "header"),
        .example = card2_example,
        .options = card2_options,
        .source = sample_def.section(source_layout, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    const card3_outputs = ctx.vstack(0, &.{
        ctx.text(st.gv3_click_output).styled(.{ .apply_style = "OutputTextBlockStyle" }).named("ClickOutput"),
        ctx.text(st.gv3_selection_output).styled(.{ .apply_style = "OutputTextBlockStyle" }).named("SelectionOutput"),
    }).styled(.{ .grid_row = 1 });
    const card3_rows = [_]model.GridLength{ .{ .star = 1 }, .{ .auto = {} } };
    const card3_cols = [_]model.GridLength{.{ .star = 1 }};
    const card3_example = ctx.grid(&card3_rows, &card3_cols, &.{ grid3, card3_outputs });
    cards[2] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_content, "header"),
        .example = card3_example,
        .options = card3_options,
        .source = sample_def.section(source_content, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    return model.pageAs(Msg, ctx, s, "GridView", "The GridView lets you show a collection of items arranged in rows and columns that scroll horizontally.", cards, wrap);
}
