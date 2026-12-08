const std = @import("std");
const a = std.heap.page_allocator;

const win32 = @import("win32");
const core = win32.api_ms_win.core_winrt;
const zw = @import("zig_winui_reactor");
const gen = zw.generated;
const abi = zw.abi;
const log = zw.log;
const HString = zw.hstring.HString;

const IVector_Vtbl = extern struct {
    base: abi.IInspectable_Vtbl,
    GetAt: *const fn (*anyopaque, u32, *?*anyopaque) callconv(.winapi) abi.HRESULT,
    get_Size: *const fn (*anyopaque, *u32) callconv(.winapi) abi.HRESULT,
    GetView: *const fn (*anyopaque, *?*anyopaque) callconv(.winapi) abi.HRESULT,
    IndexOf: *const fn (*anyopaque, ?*anyopaque, *u32, *bool) callconv(.winapi) abi.HRESULT,
    SetAt: *const fn (*anyopaque, u32, ?*anyopaque) callconv(.winapi) abi.HRESULT,
    InsertAt: *const fn (*anyopaque, u32, ?*anyopaque) callconv(.winapi) abi.HRESULT,
    RemoveAt: *const fn (*anyopaque, u32) callconv(.winapi) abi.HRESULT,
    Append: *const fn (*anyopaque, ?*anyopaque) callconv(.winapi) abi.HRESULT,
    RemoveAtEnd: *const fn (*anyopaque) callconv(.winapi) abi.HRESULT,
    Clear: *const fn (*anyopaque) callconv(.winapi) abi.HRESULT,
};

fn queryInterface(obj: *anyopaque, iid: *const abi.Guid, comptime Vtbl: type) !abi.ComPtr(Vtbl) {
    const base = abi.ComPtr(abi.IInspectable_Vtbl).init(obj, abi.currentThreadId());
    var out: *anyopaque = undefined;
    try abi.check(base.vtbl.base.QueryInterface(base.ptr, iid, &out));
    return abi.ComPtr(Vtbl).init(out, abi.currentThreadId());
}

fn releaseObj(obj: ?*anyopaque) void {
    if (obj) |o| {
        var b = abi.ComPtr(abi.IInspectable_Vtbl).init(o, abi.currentThreadId());
        b.deinit();
    }
}

fn activate(class_id: []const u8, iid: *const abi.Guid, comptime Vtbl: type) !abi.ComPtr(Vtbl) {
    var hs = try HString.initUtf8(a, class_id);
    defer hs.deinit();
    var raw: *win32.system.win_rt.IInspectable = undefined;
    try abi.check(core.RoActivateInstance(hs.handle, &raw));
    const raw_ptr: *anyopaque = @ptrCast(raw);
    const result = try queryInterface(raw_ptr, iid, Vtbl);
    releaseObj(raw_ptr);
    return result;
}

fn solidBrush(argb: u32) !*anyopaque {
    var brush = try activate(gen.class_id_SolidColorBrush, &gen.IID_ISolidColorBrush, gen.ISolidColorBrush_Vtbl);
    const color = gen.Color{
        .A = @intCast(argb >> 24),
        .R = @intCast((argb >> 16) & 0xFF),
        .G = @intCast((argb >> 8) & 0xFF),
        .B = @intCast(argb & 0xFF),
    };
    try abi.check(brush.vtbl.put_Color(brush.ptr, color));
    return brush.ptr;
}

fn makeFontFamily(name: []const u8) !*anyopaque {
    var cid = try HString.initUtf8(a, gen.class_id_FontFamily);
    defer cid.deinit();
    var factory_raw: *anyopaque = undefined;
    try abi.check(core.RoGetActivationFactory(cid.handle, &gen.IID_IFontFamilyFactory, &factory_raw));
    var factory = abi.ComPtr(gen.IFontFamilyFactory_Vtbl).init(factory_raw, abi.currentThreadId());
    defer factory.deinit();
    var hs = try HString.initUtf8(a, name);
    defer hs.deinit();
    var inner: ?*anyopaque = null;
    var instance: ?*anyopaque = null;
    try abi.check(factory.vtbl.CreateInstanceWithName(factory.ptr, hs.handle, null, @ptrCast(&inner), &instance));
    return instance.?;
}

pub const RunSpec = struct {
    text: []const u8,
    bold: bool = false,
    italic: bool = false,
    underline: bool = false,
    font_family: ?[]const u8 = null,
    foreground: ?u32 = null,
};

const bold_weight = gen.FontWeight{ .Weight = 700 };
const font_style_italic: i32 = 1;
const text_deco_underline: i32 = 1;

fn makeRun(spec: RunSpec) !*anyopaque {
    var run = try activate(gen.class_id_Run, &gen.IID_IRun, gen.IRun_Vtbl);
    var ht = try HString.initUtf8(a, spec.text);
    defer ht.deinit();
    try abi.check(run.vtbl.put_Text(run.ptr, ht.handle));
    var te = try queryInterface(run.ptr, &gen.IID_ITextElement, gen.ITextElement_Vtbl);
    defer te.deinit();
    if (spec.bold) try abi.check(te.vtbl.put_FontWeight(te.ptr, bold_weight));
    if (spec.italic) try abi.check(te.vtbl.put_FontStyle(te.ptr, font_style_italic));
    if (spec.underline) try abi.check(te.vtbl.put_TextDecorations(te.ptr, text_deco_underline));
    if (spec.font_family) |ff| {
        const fam = try makeFontFamily(ff);
        defer releaseObj(fam);
        try abi.check(te.vtbl.put_FontFamily(te.ptr, fam));
    }
    if (spec.foreground) |argb| {
        const brush = try solidBrush(argb);
        try abi.check(te.vtbl.put_Foreground(te.ptr, brush));
    }
    return run.ptr;
}

pub fn fill(textblock: *anyopaque, specs: []const RunSpec) void {
    var tb = queryInterface(textblock, &gen.IID_ITextBlock, gen.ITextBlock_Vtbl) catch |e| {
        log.err("text-inline: QI ITextBlock failed: {s}\n", .{@errorName(e)});
        return;
    };
    defer tb.deinit();
    var raw: ?*anyopaque = null;
    abi.check(tb.vtbl.get_Inlines(tb.ptr, &raw)) catch |e| {
        log.err("text-inline: get_Inlines failed: {s} hr=0x{X:0>8}\n", .{ @errorName(e), abi.lastHresult() });
        return;
    };
    var inlines = abi.ComPtr(IVector_Vtbl).init(raw.?, abi.currentThreadId());
    defer inlines.deinit();
    abi.check(inlines.vtbl.Clear(inlines.ptr)) catch {};
    for (specs) |spec| {
        const run = makeRun(spec) catch |e| {
            log.err("text-inline: makeRun failed: {s}\n", .{@errorName(e)});
            continue;
        };
        abi.check(inlines.vtbl.Append(inlines.ptr, run)) catch |e| {
            log.err("text-inline: Append failed: {s}\n", .{@errorName(e)});
            releaseObj(run);
        };
    }
}
