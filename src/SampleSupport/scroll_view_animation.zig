const std = @import("std");

const core = @import("win32").api_ms_win.core_winrt;
const zw = @import("zig_winui_reactor");
const abi = zw.abi;
const gen = zw.generated;
const read = zw.ui.read;
const scroll = zw.ui.adapter.scroll_view_scroll;

pub const Kind = enum { default, accordion, teleportation };

fn queryInterface(obj: *anyopaque, iid: *const abi.Guid, comptime V: type) !abi.ComPtr(V) {
    const base = abi.ComPtr(abi.IInspectable_Vtbl).init(obj, abi.currentThreadId());
    var out: *anyopaque = undefined;
    try abi.check(base.vtbl.base.QueryInterface(base.ptr, iid, &out));
    return abi.ComPtr(V).init(out, abi.currentThreadId());
}

fn release(obj: ?*anyopaque) void {
    if (obj) |o| {
        var b = abi.ComPtr(abi.IInspectable_Vtbl).init(o, abi.currentThreadId());
        b.deinit();
    }
}

fn span(ms: f64) gen.TimeSpan {
    return .{ .Duration = @intFromFloat(ms * 10_000) };
}

pub fn customize(args: ?*anyopaque, ref: *zw.ui.ir.RefSlot, kind: Kind, duration_ms: f64) void {
    const stock = read.scrollAnimationAnimationOf(args) orelse return;
    defer release(stock);

    var stock_vec = queryInterface(stock, &gen.IID_IVector3KeyFrameAnimation, gen.IVector3KeyFrameAnimation_Vtbl) catch return;
    defer stock_vec.deinit();
    var stock_base = queryInterface(stock, &gen.IID_IKeyFrameAnimation, gen.IKeyFrameAnimation_Vtbl) catch return;
    defer stock_base.deinit();

    const duration = span(duration_ms);
    if (kind == .default) {
        abi.check(stock_base.vtbl.put_Duration(stock_base.ptr, duration)) catch {};
        return;
    }

    var comp_obj = queryInterface(stock, &gen.IID_ICompositionObject, gen.ICompositionObject_Vtbl) catch return;
    defer comp_obj.deinit();
    var raw_compositor: ?*anyopaque = null;
    abi.check(comp_obj.vtbl.get_Compositor(comp_obj.ptr, &raw_compositor)) catch return;
    const compositor_obj = raw_compositor orelse return;
    defer release(compositor_obj);
    var compositor = queryInterface(compositor_obj, &gen.IID_ICompositor, gen.ICompositor_Vtbl) catch return;
    defer compositor.deinit();

    var raw_anim: ?*anyopaque = null;
    abi.check(compositor.vtbl.CreateVector3KeyFrameAnimation(compositor.ptr, &raw_anim)) catch return;
    const anim = raw_anim orelse return;
    defer release(anim);
    var kf = queryInterface(anim, &gen.IID_IVector3KeyFrameAnimation, gen.IVector3KeyFrameAnimation_Vtbl) catch return;
    defer kf.deinit();
    var anim_base = queryInterface(anim, &gen.IID_IKeyFrameAnimation, gen.IKeyFrameAnimation_Vtbl) catch return;
    defer anim_base.deinit();

    const h: f32 = @floatCast(read.scrollViewHorizontalOffsetOf(ref.obj));
    const current_offset = scroll.verticalOffset(ref) orelse 0;
    const target_f = scroll.targetVerticalOffset(scroll.scrollableHeight(ref) orelse 0, current_offset);
    const target: f32 = @floatCast(target_f);

    if (kind == .accordion) {
        var delta: f32 = 0.1 * (target - @as(f32, @floatCast(current_offset)));
        for (0..3) |step| {
            const progress: f32 = 1.0 - (0.4 / std.math.pow(f32, 2, @floatFromInt(step)));
            abi.check(kf.vtbl.InsertKeyFrame(kf.ptr, progress, .{ .X = h, .Y = target + delta, .Z = 0 })) catch return;
            delta /= -2.0;
        }
        abi.check(kf.vtbl.InsertKeyFrame(kf.ptr, 1.0, .{ .X = h, .Y = target, .Z = 0 })) catch return;
    } else {
        const delta: f32 = target - @as(f32, @floatCast(current_offset));

        var raw_start: ?*anyopaque = null;
        abi.check(compositor.vtbl.CreateCubicBezierEasingFunction(compositor.ptr, .{ .X = 1, .Y = 0 }, .{ .X = 1, .Y = 0 }, &raw_start)) catch return;
        const start_easing = raw_start orelse return;
        defer release(start_easing);

        var raw_step: *@import("win32").system.win_rt.IInspectable = undefined;
        var cid = zw.hstring.HString.initUtf8(std.heap.page_allocator, gen.class_id_StepEasingFunction) catch return;
        defer cid.deinit();
        abi.check(core.RoActivateInstance(cid.handle, &raw_step)) catch return;
        const step_easing: *anyopaque = @ptrCast(raw_step);
        defer release(step_easing);
        var step_iface = queryInterface(step_easing, &gen.IID_IStepEasingFunction, gen.IStepEasingFunction_Vtbl) catch return;
        defer step_iface.deinit();
        abi.check(step_iface.vtbl.put_StepCount(step_iface.ptr, 1)) catch {};

        var raw_end: ?*anyopaque = null;
        abi.check(compositor.vtbl.CreateCubicBezierEasingFunction(compositor.ptr, .{ .X = 0, .Y = 1 }, .{ .X = 0, .Y = 1 }, &raw_end)) catch return;
        const end_easing = raw_end orelse return;
        defer release(end_easing);

        abi.check(kf.vtbl.InsertKeyFrame_2(kf.ptr, 0.499999, .{ .X = h, .Y = target - 0.9 * delta, .Z = 0 }, start_easing)) catch return;
        abi.check(kf.vtbl.InsertKeyFrame_2(kf.ptr, 0.5, .{ .X = h, .Y = target - 0.1 * delta, .Z = 0 }, step_easing)) catch return;
        abi.check(kf.vtbl.InsertKeyFrame_2(kf.ptr, 1.0, .{ .X = h, .Y = target, .Z = 0 }, end_easing)) catch return;
    }

    abi.check(anim_base.vtbl.put_Duration(anim_base.ptr, duration)) catch return;
    _ = read.setScrollAnimationAnimation(args, anim);
}
