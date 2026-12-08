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

fn makeRun(text: []const u8, brush: *anyopaque) !*anyopaque {
    var run = try activate(gen.class_id_Run, &gen.IID_IRun, gen.IRun_Vtbl);
    var ht = try HString.initUtf8(a, text);
    defer ht.deinit();
    try abi.check(run.vtbl.put_Text(run.ptr, ht.handle));
    var te = try queryInterface(run.ptr, &gen.IID_ITextElement, gen.ITextElement_Vtbl);
    defer te.deinit();
    try abi.check(te.vtbl.put_Foreground(te.ptr, brush));
    return run.ptr;
}

const Palette = struct {
    plain: u32,
    keyword: u32,
    string: u32,
    comment: u32,
    number: u32,
    type_name: u32,
    class_name: u32,
};

const light_palette = Palette{
    .plain = 0xFF000000,
    .keyword = 0xFF0000FF,
    .string = 0xFFA31515,
    .comment = 0xFF008000,
    .number = 0xFF000000,
    .type_name = 0xFF008080,
    .class_name = 0xFF48D1CC,
};

const dark_palette = Palette{
    .plain = 0xFFDADADA,
    .keyword = 0xFF569CD6,
    .string = 0xFFD69D85,
    .comment = 0xFF57A64A,
    .number = 0xFFB5CEA8,
    .type_name = 0xFF008080,
    .class_name = 0xFF4EC9B0,
};

const TokenKind = enum { plain, keyword, string, comment, number, type_name, class_name };
const Token = struct { text: []const u8, kind: TokenKind };

const keywords = [_][]const u8{
    "const",  "var",  "fn",    "if",   "else",  "return", "for",    "while", "switch",
    "struct", "enum", "union", "pub",  "catch", "try",    "orelse", "and",   "or",
    "null",   "true", "false", "self", "ctx",   "s",
};
const type_words = [_][]const u8{
    "ctx",   "View",    "Style", "Theme", "ThemeRef", "VCtx", "GridLength", "Msg",
    "State", "ViewCtx", "Click", "Comp",  "Color",    "i32",  "f64",        "u32",
    "bool",
};

fn isWordChar(c: u8) bool {
    return (c >= 'a' and c <= 'z') or (c >= 'A' and c <= 'Z') or
        (c >= '0' and c <= '9') or c == '_';
}

fn inList(word: []const u8, list: []const []const u8) bool {
    for (list) |w| if (std.mem.eql(u8, word, w)) return true;
    return false;
}

fn classifyWord(word: []const u8) TokenKind {
    if (inList(word, &keywords)) return .keyword;
    if (inList(word, &type_words)) return .type_name;
    if (word.len > 0 and word[0] >= 'A' and word[0] <= 'Z') return .class_name;
    return .plain;
}

fn isDigit(c: u8) bool {
    return c >= '0' and c <= '9';
}

fn nextToken(src: []const u8, pos: *usize) Token {
    const start = pos.*;
    const n = src.len;
    if (start >= n) return .{ .text = "", .kind = .plain };

    const c = src[start];

    if (c == '/' and start + 1 < n and src[start + 1] == '/') {
        var i = start + 2;
        while (i < n and src[i] != '\n') : (i += 1) {}
        pos.* = i;
        return .{ .text = src[start..i], .kind = .comment };
    }

    if (c == '\\' and start + 1 < n and src[start + 1] == '\\') {
        var i = start + 2;
        while (i < n and src[i] != '\n') : (i += 1) {}
        pos.* = i;
        return .{ .text = src[start..i], .kind = .string };
    }

    if (c == '"') {
        var i = start + 1;
        while (i < n) {
            if (src[i] == '\\' and i + 1 < n) {
                i += 2;
                continue;
            }
            if (src[i] == '"') {
                i += 1;
                break;
            }
            i += 1;
        }
        pos.* = i;
        return .{ .text = src[start..i], .kind = .string };
    }

    if (isDigit(c)) {
        var i = start + 1;
        if (c == '0' and i < n and (src[i] == 'x' or src[i] == 'X')) {
            i += 1;
            while (i < n and ((src[i] >= '0' and src[i] <= '9') or
                (src[i] >= 'a' and src[i] <= 'f') or (src[i] >= 'A' and src[i] <= 'F'))) : (i += 1)
            {}
        } else {
            while (i < n and (isDigit(src[i]) or src[i] == '.')) : (i += 1) {}
        }
        pos.* = i;
        return .{ .text = src[start..i], .kind = .number };
    }

    if (isWordChar(c)) {
        var i = start + 1;
        while (i < n and isWordChar(src[i])) : (i += 1) {}
        pos.* = i;
        return .{ .text = src[start..i], .kind = classifyWord(src[start..i]) };
    }

    if (c == '.' and start + 1 < n and isWordChar(src[start + 1])) {
        var i = start + 2;
        while (i < n and isWordChar(src[i])) : (i += 1) {}
        pos.* = i;
        return .{ .text = src[start..i], .kind = .plain };
    }

    var width: usize = 1;
    if (c >= 0xF0) {
        width = 4;
    } else if (c >= 0xE0) {
        width = 3;
    } else if (c >= 0xC0) {
        width = 2;
    }
    if (start + width > n) width = 1;
    pos.* = start + width;
    return .{ .text = src[start .. start + width], .kind = .plain };
}

fn colorFor(kind: TokenKind, p: Palette) u32 {
    return switch (kind) {
        .plain => p.plain,
        .keyword => p.keyword,
        .string => p.string,
        .comment => p.comment,
        .number => p.number,
        .type_name => p.type_name,
        .class_name => p.class_name,
    };
}

pub fn isDark(textblock: *anyopaque) bool {
    var fe = queryInterface(textblock, &gen.IID_IFrameworkElement, gen.IFrameworkElement_Vtbl) catch return false;
    defer fe.deinit();
    var theme: i32 = 0;
    if (abi.check(fe.vtbl.get_ActualTheme(fe.ptr, &theme))) |_| {
        return theme == 2;
    } else |_| {
        return false;
    }
}

pub fn fill(textblock: *anyopaque, code: []const u8, dark: bool) void {
    var tb = queryInterface(textblock, &gen.IID_ITextBlock, gen.ITextBlock_Vtbl) catch |e| {
        log.err("source-highlight: QI ITextBlock failed: {s}\n", .{@errorName(e)});
        return;
    };
    defer tb.deinit();

    var inlines_raw: ?*anyopaque = null;
    abi.check(tb.vtbl.get_Inlines(tb.ptr, &inlines_raw)) catch |e| {
        log.err("source-highlight: get_Inlines failed: {s} hr=0x{X:0>8}\n", .{ @errorName(e), abi.lastHresult() });
        return;
    };
    var vec = abi.ComPtr(IVector_Vtbl).init(inlines_raw.?, abi.currentThreadId());
    defer vec.deinit();
    _ = vec.vtbl.Clear(vec.ptr);

    const p = if (dark) dark_palette else light_palette;
    var pos: usize = 0;
    var count: usize = 0;
    while (pos < code.len) {
        const tok = nextToken(code, &pos);
        if (tok.text.len == 0) break;
        const brush = solidBrush(colorFor(tok.kind, p)) catch |e| {
            log.err("source-highlight: brush failed at token {d}: {s}\n", .{ count, @errorName(e) });
            return;
        };
        const run = makeRun(tok.text, brush) catch |e| {
            log.err("source-highlight: makeRun failed at token {d}: {s}\n", .{ count, @errorName(e) });
            return;
        };
        abi.check(vec.vtbl.Append(vec.ptr, run)) catch |e| {
            log.err("source-highlight: Append failed at token {d}: {s} hr=0x{X:0>8}\n", .{ count, @errorName(e), abi.lastHresult() });
            return;
        };
        count += 1;
    }
    log.trace("source-highlight: {d} runs (dark={})\n", .{ count, dark });
}
