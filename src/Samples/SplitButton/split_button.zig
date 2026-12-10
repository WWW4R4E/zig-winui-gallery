const std = @import("std");

const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");
const RefSlot = zw.ui.ir.RefSlot;

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
const Theme = model.Theme;
pub const Props = @import("../../page_components.zig").Props;

pub const State = struct {
    send: *const fn (model.Msg) void,
    split_color: u32 = 0xFF008000,
    split_clicks: u32 = 0,
    split_pick_tick: u64 = 0,
    split_reapply_tick: u64 = 0,
    split_text_tick: u64 = 0,
};

pub const Msg = union(enum) {
    split_click,
    split_reapply,
    split_text_changed,
    split_color_set: u32,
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
        .split_click => st.split_clicks += 1,
        .split_reapply => st.split_reapply_tick += 1,
        .split_text_changed => st.split_text_tick += 1,
        .split_color_set => |v| {
            st.split_color = v;
            st.split_pick_tick += 1;
        },
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

const lorem = "Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. Tempor commodo ullamcorper a lacus.";

const source_color = @embedFile("SplitButtonColor.txt");
const source_text = @embedFile("SplitButtonText.txt");

const swatch_names = [_][]const u8{
    "Red",    "Orange", "Yellow", "Green", "Blue",
    "Indigo", "Violet", "Gray",   "Black",
};

fn rect(ctx: anytype, color: u32, name: ?[]const u8) View {
    return ctx.rectangle(.{ .radius_x = 4, .radius_y = 4, .stroke_thickness = null }).styled(.{
        .fill = .{ .solid = color },
        .width = 32,
        .height = 32,
        .automation_name = name,
    });
}

fn swatch(ctx: anytype, color: u32) View {
    return ctx.border(.{ .empty = {} }, .{}).styled(.{
        .width = 32,
        .height = 32,
        .margin = .{ 0, 0, 0, 0 },
        .background = .{ .solid = color },
        .corner_radius = .{ 4, 0, 0, 4 },
    });
}

const EditorCtx = struct {
    slot: *RefSlot,
    flyout_slot: *RefSlot,
    color: u32,
    color_tick: u64,
    reapply_tick: u64,
    text_tick: u64,
};

fn focusKeyboard(obj: *anyopaque) void {
    const abi = zw.abi;
    const gen = zw.generated;
    const base = abi.ComPtr(abi.IInspectable_Vtbl).init(obj, abi.currentThreadId());
    var out: *anyopaque = undefined;
    abi.check(base.vtbl.base.QueryInterface(base.ptr, &gen.IID_IUIElement, &out)) catch return;
    var ui = abi.ComPtr(gen.IUIElement_Vtbl).init(out, abi.currentThreadId());
    defer ui.deinit();
    var got: bool = false;
    abi.check(ui.vtbl.Focus(ui.ptr, 2, &got)) catch return;
}

fn hideFlyout(slot: *RefSlot) void {
    const obj = slot.obj orelse return;
    const abi = zw.abi;
    const gen = zw.generated;
    const base = abi.ComPtr(abi.IInspectable_Vtbl).init(obj, abi.currentThreadId());
    var out: *anyopaque = undefined;
    abi.check(base.vtbl.base.QueryInterface(base.ptr, &gen.IID_IFlyoutBase, &out)) catch return;
    var flyout = abi.ComPtr(gen.IFlyoutBase_Vtbl).init(out, abi.currentThreadId());
    defer flyout.deinit();
    abi.check(flyout.vtbl.Hide(flyout.ptr)) catch |e| {
        zw.log.err("split_button: Flyout.Hide failed: {s}\n", .{@errorName(e)});
    };
}

fn runColor(raw: ?*anyopaque) ?*anyopaque {
    const ec: *EditorCtx = @ptrCast(@alignCast(raw.?));
    const obj = ec.slot.obj orelse return null;
    if (ec.color_tick == 0) {
        zw.ui.adapter.rich_edit_text.fillDocumentText(obj, lorem, ec.color);
        return null;
    }
    zw.ui.adapter.rich_edit_text.setSelectionColor(obj, ec.color, @intCast(lorem.len));
    focusKeyboard(obj);
    hideFlyout(ec.flyout_slot);
    return null;
}

fn runReapply(raw: ?*anyopaque) ?*anyopaque {
    const ec: *EditorCtx = @ptrCast(@alignCast(raw.?));
    if (ec.reapply_tick == 0) return null;
    const obj = ec.slot.obj orelse return null;
    zw.ui.adapter.rich_edit_text.setSelectionColor(obj, ec.color, @intCast(lorem.len));
    return null;
}

fn runTextGuard(raw: ?*anyopaque) ?*anyopaque {
    const ec: *EditorCtx = @ptrCast(@alignCast(raw.?));
    if (ec.text_tick == 0) return null;
    const obj = ec.slot.obj orelse return null;
    zw.ui.adapter.rich_edit_text.reapplyColorIfNeeded(obj, ec.color, @intCast(lorem.len));
    return null;
}

const RevealCtx = struct { slot: *RefSlot, flyout_slot: *RefSlot, tick: u32 };

fn runRevealFocus(raw: ?*anyopaque) ?*anyopaque {
    const rc: *RevealCtx = @ptrCast(@alignCast(raw.?));
    if (rc.tick == 0) return null;
    hideFlyout(rc.flyout_slot);
    return null;
}

fn textChanged(_: model.PayloadSink, _: ?*anyopaque) Msg {
    return .split_text_changed;
}

fn clickedColor(args: ?*anyopaque) u32 {
    const abi = zw.abi;
    const gen = zw.generated;
    const fallback = model.swatch_colors[0];
    const a = args orelse return fallback;

    const q = struct {
        fn cast(obj: *anyopaque, iid: *const abi.Guid, comptime V: type) ?abi.ComPtr(V) {
            const base = abi.ComPtr(abi.IInspectable_Vtbl).init(obj, abi.currentThreadId());
            var out: *anyopaque = undefined;
            abi.check(base.vtbl.base.QueryInterface(base.ptr, iid, &out)) catch return null;
            return abi.ComPtr(V).init(out, abi.currentThreadId());
        }
    }.cast;

    var ev = q(a, &gen.IID_IItemClickEventArgs, gen.IItemClickEventArgs_Vtbl) orelse return fallback;
    defer ev.deinit();
    var raw_item: ?*anyopaque = null;
    abi.check(ev.vtbl.get_ClickedItem(ev.ptr, &raw_item)) catch return fallback;
    const item = raw_item orelse return fallback;

    var shape = q(item, &gen.IID_IShape, gen.IShape_Vtbl) orelse return fallback;
    defer shape.deinit();
    var raw_brush: ?*anyopaque = null;
    abi.check(shape.vtbl.get_Fill(shape.ptr, &raw_brush)) catch return fallback;
    const brush = raw_brush orelse return fallback;

    var solid = q(brush, &gen.IID_ISolidColorBrush, gen.ISolidColorBrush_Vtbl) orelse return fallback;
    defer solid.deinit();
    var c: gen.Color = undefined;
    abi.check(solid.vtbl.get_Color(solid.ptr, &c)) catch return fallback;
    return (@as(u32, c.A) << 24) | (@as(u32, c.R) << 16) | (@as(u32, c.G) << 8) | @as(u32, c.B);
}

fn paletteItemClick(_: model.PayloadSink, _: ?*anyopaque, args: ?*anyopaque) Msg {
    return .{ .split_color_set = clickedColor(args) };
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();
    const s = p.g;
    const cards = a.alloc(View, 2) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);

    var cells: [model.swatch_colors.len]View = undefined;
    for (model.swatch_colors, 0..) |c, i| cells[i] = rect(ctx, c, swatch_names[i]);
    const palette_flyout_slot = ctx.useRef(?*RefSlot, "sb-palette-flyout-slot", null);
    if (palette_flyout_slot.value == null) palette_flyout_slot.value = ctx.elementRef();
    const palette = ctx.gridViewPanel(&cells, .{
        .maximum_rows_or_columns = 3,
        .is_item_click_enabled = true,
        .on_item_click = ctx.payloadArgs("sb-palette", paletteItemClick),
    });
    var color_button = ctx.splitButton(
        swatch(ctx, st.split_color),
        ctx.ref(ctx.flyout(palette, .{ .placement = .bottom }), palette_flyout_slot.value.?),
        .{},
    ).styled(.{
        .min_width = 0,
        .min_height = 0,
        .padding = .{ 0, 0, 0, 0 },
        .v_align = .top,
        .automation_name = "Font color",
    });
    color_button = ctx.withEvents(color_button, &.{
        .{ .event = .click, .action = ctx.bindAuto(.split_reapply) },
    });
    const example1 = ctx.gridTemplate("*", "*", &.{color_button}).styled(.{});

    const editor_slot = ctx.useRef(?*RefSlot, "sb-editor-slot", null);
    if (editor_slot.value == null) editor_slot.value = ctx.elementRef();
    const ec = ctx.useRef(EditorCtx, "sb-editor-ctx", .{
        .slot = editor_slot.value.?,
        .flyout_slot = palette_flyout_slot.value.?,
        .color = st.split_color,
        .color_tick = 0,
        .reapply_tick = 0,
        .text_tick = 0,
    });
    ec.value.slot = editor_slot.value.?;
    ec.value.flyout_slot = palette_flyout_slot.value.?;
    ec.value.color = st.split_color;
    ec.value.color_tick = st.split_pick_tick;
    ec.value.reapply_tick = st.split_reapply_tick;
    ec.value.text_tick = st.split_text_tick;
    ctx.useEffect("sb-editor-color", st.split_pick_tick, @ptrCast(&ec.value), runColor, null);
    ctx.useEffect("sb-editor-reapply", st.split_reapply_tick, @ptrCast(&ec.value), runReapply, null);
    ctx.useEffect("sb-editor-text", st.split_text_tick, @ptrCast(&ec.value), runTextGuard, null);

    const editor = ctx.ref(ctx.richEditBox(.{
        .placeholder_text = "Type something here",
        .on_text_changed = ctx.payloadClick("sb-editor-text", textChanged),
    }).styled(.{ .width = 240, .min_height = 96 }), editor_slot.value.?);

    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_color, "header"),
        .example = example1,
        .options = editor,
        .source = sample_def.section(source_color, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    var nine: [9]View = undefined;
    const nine_colors = [_]u32{
        0xFFFF0000, 0xFFFFA500, 0xFFFFFF00, 0xFF008000, 0xFF0000FF,
        0xFF4B0082, 0xFFEE82EE, 0xFF808080, 0xFF000000,
    };
    for (nine_colors, 0..) |c, i| {
        nine[i] = ctx.buttonWith(rect(ctx, c, null), .split_click).styled(.{
            .padding = .{ 0, 0, 0, 0 },
            .min_width = 0,
            .min_height = 0,
            .margin = .{ 6, 6, 6, 6 },
            .corner_radius_ref = Theme.ref("ControlCornerRadius"),
            .automation_name = swatch_names[i],
        });
    }
    const wrap_grid = ctx.variableSizedWrapGrid(&nine, .{
        .maximum_rows_or_columns = 3,
        .orientation = .horizontal,
    });
    const text_button_slot = ctx.useRef(?*RefSlot, "sb-text-button-slot", null);
    if (text_button_slot.value == null) text_button_slot.value = ctx.elementRef();
    const reveal_flyout_slot = ctx.useRef(?*RefSlot, "sb-reveal-flyout-slot", null);
    if (reveal_flyout_slot.value == null) reveal_flyout_slot.value = ctx.elementRef();
    const rc = ctx.useRef(RevealCtx, "sb-reveal-ctx", .{
        .slot = text_button_slot.value.?,
        .flyout_slot = reveal_flyout_slot.value.?,
        .tick = 0,
    });
    rc.value.slot = text_button_slot.value.?;
    rc.value.flyout_slot = reveal_flyout_slot.value.?;
    rc.value.tick = st.split_clicks;
    ctx.useEffect("sb-reveal-focus", st.split_clicks, @ptrCast(&rc.value), runRevealFocus, null);

    const text_button = ctx.ref(ctx.splitButton(
        ctx.text("Choose color"),
        ctx.ref(ctx.flyout(wrap_grid, .{ .placement = .bottom }), reveal_flyout_slot.value.?),
        .{},
    ).styled(.{
        .min_width = 0,
        .min_height = 0,
        .padding = .{ 5, 5, 5, 5 },
        .v_align = .top,
        .automation_name = "Font color with text",
    }), text_button_slot.value.?);

    cards[1] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_text, "header"),
        .example = text_button,
        .source = sample_def.section(source_text, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    return model.pageAs(Msg, ctx, s, "SplitButton", "The SplitButton is a dropdown button, but with an addition execution hit target.", cards, wrap);
}
