const zw = @import("zig_winui_reactor");
const RefSlot = zw.ui.ir.RefSlot;

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
const Theme = model.Theme;
pub const Props = @import("../../page_components.zig").Props;
const sample_def = @import("../../sample_def.zig");

pub const State = struct {
    send: *const fn (model.Msg) void,
    tsb_checked: bool = false,
    tsb_list_type: i32 = 2,
    tsb_focus_tick: u64 = 0,
    tsb_list_tick: u64 = 0,
};

pub const Msg = union(enum) {
    tsb_checked_set: bool,
    tsb_bullet_pick,
    tsb_roman_pick,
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
        .tsb_checked_set => |v| {
            st.tsb_checked = v;
            st.tsb_list_tick +%= 1;
        },
        .tsb_bullet_pick => {
            st.tsb_checked = true;
            st.tsb_list_type = 2;
            st.tsb_focus_tick +%= 1;
            st.tsb_list_tick +%= 1;
        },
        .tsb_roman_pick => {
            st.tsb_checked = true;
            st.tsb_list_type = 7;
            st.tsb_focus_tick +%= 1;
            st.tsb_list_tick +%= 1;
        },
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

const source = @embedFile("ToggleSplitButtonSource.txt");

fn isCheckedChanged(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .tsb_checked_set = zw.ui.read.tsbIsCheckedOf(sender) orelse false };
}

const FocusCtx = struct {
    slot: *RefSlot,
    flyout_slot: *RefSlot,
    tick: u64,
};

fn focusKeyboard(raw: ?*anyopaque) ?*anyopaque {
    const fc: *FocusCtx = @ptrCast(@alignCast(raw.?));
    if (fc.tick == 0) return null;
    const obj = fc.slot.obj orelse return null;
    const abi = zw.abi;
    const gen = zw.generated;
    const base = abi.ComPtr(abi.IInspectable_Vtbl).init(obj, abi.currentThreadId());
    var out: *anyopaque = undefined;
    abi.check(base.vtbl.base.QueryInterface(base.ptr, &gen.IID_IUIElement, &out)) catch return null;
    var ui = abi.ComPtr(gen.IUIElement_Vtbl).init(out, abi.currentThreadId());
    defer ui.deinit();
    var got: bool = false;
    abi.check(ui.vtbl.Focus(ui.ptr, 2, &got)) catch return null;
    if (fc.flyout_slot.obj) |flyout_obj| {
        const flyout_base = abi.ComPtr(abi.IInspectable_Vtbl).init(flyout_obj, abi.currentThreadId());
        var out_flyout: *anyopaque = undefined;
        abi.check(flyout_base.vtbl.base.QueryInterface(flyout_base.ptr, &gen.IID_IFlyoutBase, &out_flyout)) catch return null;
        var flyout = abi.ComPtr(gen.IFlyoutBase_Vtbl).init(out_flyout, abi.currentThreadId());
        defer flyout.deinit();
        abi.check(flyout.vtbl.Hide(flyout.ptr)) catch |e| {
            zw.log.err("toggle_split_button: Flyout.Hide failed: {s}\n", .{@errorName(e)});
        };
    }
    return null;
}

const ListCtx = struct {
    slot: *RefSlot,
    list_type: i32,
    tick: u64,
};

fn applyList(raw: ?*anyopaque) ?*anyopaque {
    const lc: *const ListCtx = @ptrCast(@alignCast(raw.?));
    if (lc.tick == 0) return null;
    const obj = lc.slot.obj orelse return null;
    const abi = zw.abi;
    const gen = zw.generated;
    const base = abi.ComPtr(abi.IInspectable_Vtbl).init(obj, abi.currentThreadId());
    var out: *anyopaque = undefined;
    abi.check(base.vtbl.base.QueryInterface(base.ptr, &gen.IID_IRichEditBox, &out)) catch return null;
    var reb = abi.ComPtr(gen.IRichEditBox_Vtbl).init(out, abi.currentThreadId());
    defer reb.deinit();
    var raw_doc: ?*anyopaque = null;
    abi.check(reb.vtbl.get_Document(reb.ptr, &raw_doc)) catch return null;
    var doc = abi.ComPtr(gen.ITextDocument_Vtbl).init(raw_doc.?, abi.currentThreadId());
    defer doc.deinit();
    var raw_range: ?*anyopaque = null;
    abi.check(doc.vtbl.GetRange(doc.ptr, 0, 0, &raw_range)) catch return null;
    var range = abi.ComPtr(gen.ITextRange_Vtbl).init(raw_range.?, abi.currentThreadId());
    defer range.deinit();
    var raw_fmt: ?*anyopaque = null;
    abi.check(range.vtbl.get_ParagraphFormat(range.ptr, &raw_fmt)) catch return null;
    var fmt = abi.ComPtr(gen.ITextParagraphFormat_Vtbl).init(raw_fmt.?, abi.currentThreadId());
    defer fmt.deinit();
    abi.check(fmt.vtbl.put_ListType(fmt.ptr, lc.list_type)) catch return null;
    return null;
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const s = p.g;
    const cards = ctx.arena.allocator().alloc(View, 1) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);

    const symbol: model.gen_enums.Symbol = if (st.tsb_list_type == 2) .list else .bullets;
    const label: []const u8 = if (st.tsb_list_type == 2) "Bullets" else "Roman Numerals";

    const bullet_buttons = ctx.hstack(0, &.{
        ctx.buttonWith(ctx.symbolIcon(.{ .symbol = .list }), .tsb_bullet_pick).styled(.{
            .padding = .{ 4, 4, 4, 4 },
            .min_width = 0,
            .min_height = 0,
            .margin = .{ 6, 6, 6, 6 },
            .corner_radius_ref = Theme.ref("ControlCornerRadius"),
            .automation_name = "Bulleted list",
        }),
        ctx.buttonWith(ctx.symbolIcon(.{ .symbol = .bullets }), .tsb_roman_pick).styled(.{
            .padding = .{ 4, 4, 4, 4 },
            .min_width = 0,
            .min_height = 0,
            .margin = .{ 6, 6, 6, 6 },
            .corner_radius_ref = Theme.ref("ControlCornerRadius"),
            .automation_name = "Roman numerals list",
        }),
    });
    const flyout_slot = ctx.useRef(?*RefSlot, "tsb-flyout-slot", null);
    if (flyout_slot.value == null) flyout_slot.value = ctx.elementRef();
    const flyout = ctx.ref(ctx.flyout(bullet_buttons, .{ .placement = .bottom }), flyout_slot.value.?);

    const props = [_]zw.ui.ir.GeneratedProp{
        .{ .slot = 0, .value = .{ .flag = if (st.tsb_checked) 1 else 0 } },
    };
    const kids = [_]zw.ui.view.GeneratedChild{
        .{ .slot = 0, .view = ctx.child(ctx.symbolIcon(.{ .symbol = symbol })) },
        .{ .slot = 1, .view = ctx.child(flyout) },
    };
    var toggle = ctx.generatedWithChildren(zw.ui.generated_controls.Desc.toggle_split_button, &props, &kids);
    toggle = ctx.withEvents(toggle, &.{
        .{ .event = .tsb_is_checked_changed, .action = ctx.payload("tsb-changed", isCheckedChanged) },
    });

    const slot = ctx.useRef(?*RefSlot, "tsb-editor-slot", null);
    if (slot.value == null) slot.value = ctx.elementRef();
    const fc = ctx.useRef(FocusCtx, "tsb-editor-focus", .{
        .slot = slot.value.?,
        .flyout_slot = flyout_slot.value.?,
        .tick = 0,
    });
    fc.value.slot = slot.value.?;
    fc.value.flyout_slot = flyout_slot.value.?;
    fc.value.tick = st.tsb_focus_tick;
    ctx.useEffect("tsb-editor-focus", st.tsb_focus_tick, @ptrCast(&fc.value), focusKeyboard, null);

    const lc = ctx.useRef(ListCtx, "tsb-editor-list", .{
        .slot = slot.value.?,
        .list_type = 1,
        .tick = 0,
    });
    lc.value.slot = slot.value.?;
    lc.value.list_type = if (st.tsb_checked) st.tsb_list_type else 1;
    lc.value.tick = st.tsb_list_tick;
    ctx.useEffect("tsb-editor-list", st.tsb_list_tick, @ptrCast(&lc.value), applyList, null);

    const editor = ctx.richEditBox(.{}).styled(.{
        .width = 240,
        .min_height = 96,
        .automation_name = "Text entry",
    });

    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source, "header"),
        .example = toggle.styled(.{ .v_align = .top, .automation_name = label }),
        .options = ctx.ref(editor, slot.value.?),
        .source = sample_def.section(source, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    return model.pageAs(Msg, ctx, s, "ToggleSplitButton", "", cards, wrap);
}
