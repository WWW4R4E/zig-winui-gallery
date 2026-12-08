const std = @import("std");

const zw = @import("zig_winui_reactor");
const RefSlot = zw.ui.ir.RefSlot;

const model = @import("../model.zig");
pub const View = model.View;
const page = @import("../Samples/SelectorBar/selector_bar.zig");

const IVector_Vtbl = extern struct {
    base: zw.abi.IInspectable_Vtbl,
    GetAt: *const fn (*anyopaque, u32, *?*anyopaque) callconv(.winapi) zw.abi.HRESULT,
    get_Size: *const fn (*anyopaque, *u32) callconv(.winapi) zw.abi.HRESULT,
    GetView: *const fn (*anyopaque, *?*anyopaque) callconv(.winapi) zw.abi.HRESULT,
    IndexOf: *const fn (*anyopaque, ?*anyopaque, *u32, *bool) callconv(.winapi) zw.abi.HRESULT,
    SetAt: *const fn (*anyopaque, u32, ?*anyopaque) callconv(.winapi) zw.abi.HRESULT,
    InsertAt: *const fn (*anyopaque, u32, ?*anyopaque) callconv(.winapi) zw.abi.HRESULT,
    RemoveAt: *const fn (*anyopaque, u32) callconv(.winapi) zw.abi.HRESULT,
    Append: *const fn (*anyopaque, ?*anyopaque) callconv(.winapi) zw.abi.HRESULT,
    RemoveAtEnd: *const fn (*anyopaque) callconv(.winapi) zw.abi.HRESULT,
    Clear: *const fn (*anyopaque) callconv(.winapi) zw.abi.HRESULT,
};

const FirstCtx = struct { slot: *RefSlot };

fn selectFirstItem(raw: ?*anyopaque) ?*anyopaque {
    const c: *const FirstCtx = @ptrCast(@alignCast(raw.?));
    const obj = c.slot.obj orelse return null;
    var sb = zw.abi.ComPtr(zw.generated.ISelectorBar_Vtbl).init(obj, zw.abi.currentThreadId());
    defer sb.deinit();
    var current: ?*anyopaque = null;
    if (zw.abi.check(sb.vtbl.get_SelectedItem(sb.ptr, &current))) |_| {
        if (current != null) return null;
    } else |_| {}
    var items_raw: ?*anyopaque = null;
    zw.abi.check(sb.vtbl.get_Items(sb.ptr, &items_raw)) catch return null;
    var items = zw.abi.ComPtr(IVector_Vtbl).init(items_raw.?, zw.abi.currentThreadId());
    defer items.deinit();
    var size: u32 = 0;
    zw.abi.check(items.vtbl.get_Size(items.ptr, &size)) catch return null;
    if (size == 0) return null;
    var first: ?*anyopaque = null;
    zw.abi.check(items.vtbl.GetAt(items.ptr, 0, &first)) catch return null;
    if (first) |item| zw.abi.check(sb.vtbl.put_SelectedItem(sb.ptr, item)) catch {};
    return null;
}

pub fn selectFirst(ctx: anytype, bar: View, comptime slot_key: []const u8, comptime fx_key: []const u8) View {
    const slot = ctx.useRef(?*RefSlot, slot_key, null);
    if (slot.value == null) slot.value = ctx.elementRef();
    const fx = ctx.useRef(FirstCtx, fx_key, .{ .slot = slot.value.? });
    fx.value.slot = slot.value.?;
    ctx.useEffect(fx_key, 0, @ptrCast(&fx.value), selectFirstItem, null);
    return ctx.ref(bar, slot.value.?);
}

pub fn pageIndexMsg(_: model.PayloadSink, sender: ?*anyopaque) page.Msg {
    var t = model.read.selectorBarTextOf(sender);
    const label = t.slice();
    var i: usize = 0;
    while (i < 5) : (i += 1) {
        if (std.mem.eql(u8, label, page_labels[i])) return .{ .page_changed = i };
    }
    return .{ .page_changed = 0 };
}

pub fn collectionIndexMsg(_: model.PayloadSink, sender: ?*anyopaque) page.Msg {
    var t = model.read.selectorBarTextOf(sender);
    const label = t.slice();
    if (std.mem.eql(u8, label, "Plum")) return .{ .collection_changed = 1 };
    if (std.mem.eql(u8, label, "PowderBlue")) return .{ .collection_changed = 2 };
    return .{ .collection_changed = 0 };
}

pub const page_labels = [_][]const u8{ "Page1", "Page2", "Page3", "Page4", "Page5" };

pub const pink_items = [_][]const u8{ "Pink|0", "Pink|1", "Pink|2", "Pink|3", "Pink|4" };
pub const plum_items = [_][]const u8{ "Plum|0", "Plum|1", "Plum|2", "Plum|3", "Plum|4", "Plum|5", "Plum|6" };
pub const powder_items = [_][]const u8{ "PowderBlue|0", "PowderBlue|1", "PowderBlue|2", "PowderBlue|3" };

const SwatchCtx = struct { unused: u8 = 0 };
var swatch_ctx = SwatchCtx{};

fn swatchCell(_: *anyopaque, _: i32, text: []const u8, arena: std.mem.Allocator) anyerror!View {
    const bar = std.mem.indexOfScalar(u8, text, '|') orelse text.len;
    const name = text[0..bar];
    const color: u32 = if (std.mem.eql(u8, name, "Pink"))
        0xFFFFC0CB
    else if (std.mem.eql(u8, name, "Plum"))
        0xFFDDA0DD
    else
        0xFFB0E0E6;
    const no_props = try arena.create([0]zw.ui.view.GeneratedProp);
    const no_kids = try arena.create([0]zw.ui.view.GeneratedChild);
    const rect = zw.ui.factories.generatedWithChildren(
        0,
        0,
        zw.ui.generated_controls.Desc.rectangle,
        no_props,
        no_kids,
    );
    return rect.styled(.{
        .fill = .{ .solid = color },
        .width = 112,
        .height = 82,
        .margin = .{ 4, 4, 4, 4 },
    });
}

pub const swatch_builder = zw.ui.view.CellBuilder{
    .ctx = &swatch_ctx,
    .build = swatchCell,
};
