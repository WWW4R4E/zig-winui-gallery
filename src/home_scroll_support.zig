const abi = @import("zig_winui_reactor").abi;
const gen = @import("zig_winui_reactor").generated;

fn queryInterface(obj: *anyopaque, iid: *const abi.Guid, comptime Vtbl: type) !abi.ComPtr(Vtbl) {
    const base = abi.ComPtr(abi.IInspectable_Vtbl).init(obj, abi.currentThreadId());
    var out: *anyopaque = undefined;
    try abi.check(base.vtbl.base.QueryInterface(base.ptr, iid, &out));
    return abi.ComPtr(Vtbl).init(out, abi.currentThreadId());
}

pub const Geometry = struct {
    horizontal_offset: f64 = 0,
    scrollable_width: f64 = 0,
    viewport_width: f64 = 0,
};

pub fn geometryOf(sender: ?*anyopaque) Geometry {
    const obj = sender orelse return .{};
    var sv = queryInterface(obj, &gen.IID_IScrollViewer, gen.IScrollViewer_Vtbl) catch return .{};
    defer sv.deinit();
    var out = Geometry{};
    abi.check(sv.vtbl.get_HorizontalOffset(sv.ptr, &out.horizontal_offset)) catch {};
    abi.check(sv.vtbl.get_ScrollableWidth(sv.ptr, &out.scrollable_width)) catch {};
    abi.check(sv.vtbl.get_ViewportWidth(sv.ptr, &out.viewport_width)) catch {};
    return out;
}

pub fn setButtonVisible(obj: ?*anyopaque, visible: bool) void {
    const target = obj orelse return;
    var el = queryInterface(target, &gen.IID_IUIElement, gen.IUIElement_Vtbl) catch return;
    defer el.deinit();
    abi.check(el.vtbl.put_Visibility(el.ptr, if (visible) 0 else 1)) catch {};
}
