const std = @import("std");
const a = std.heap.page_allocator;

const win32 = @import("win32");
const core = win32.api_ms_win.core_winrt;
const zw = @import("zig_winui_reactor");
const gen = zw.generated;
const abi = zw.abi;
const log = zw.log;
const piid = zw.piid;
const ui = zw.ui.ir;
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

const IID_IUriRuntimeClassFactory = abi.Guid.initString("44a9796f-723e-4fdf-a218-033e75b0c084");
const IUriRuntimeClassFactory_Vtbl = extern struct {
    base: abi.IInspectable_Vtbl,
    CreateUri: *const fn (*anyopaque, ?abi.HSTRING, *?*anyopaque) callconv(.winapi) abi.HRESULT,
};

fn createUri(uri: []const u8) !*anyopaque {
    var cid = try HString.initUtf8(a, "Windows.Foundation.Uri");
    defer cid.deinit();
    var raw: *anyopaque = undefined;
    try abi.check(core.RoGetActivationFactory(cid.handle, &IID_IUriRuntimeClassFactory, &raw));
    var f = abi.ComPtr(IUriRuntimeClassFactory_Vtbl).init(raw, abi.currentThreadId());
    defer f.deinit();
    var hs = try HString.initUtf8(a, uri);
    defer hs.deinit();
    var out: ?*anyopaque = null;
    try abi.check(f.vtbl.CreateUri(f.ptr, hs.handle, &out));
    return out.?;
}

const IID_IInlineUIContainer = abi.Guid.initString("d529bef6-c05a-5bad-85e8-640127cf86f5");
const IInlineUIContainer_Vtbl = extern struct {
    base: abi.IInspectable_Vtbl,
    get_Child: *const fn (*anyopaque, *?*anyopaque) callconv(.winapi) abi.HRESULT,
    put_Child: *const fn (*anyopaque, ?*anyopaque) callconv(.winapi) abi.HRESULT,
};
const IID_IImageSource = abi.Guid.initString("6c2038f6-d6d5-55e9-9b9e-082f12dbff60");

pub const InlineImageSpec = struct {
    uri: []const u8,
    width: f64 = 0,
    height: f64 = 0,
};

fn makeInlineImage(spec: InlineImageSpec) !*anyopaque {
    var bitmap = try activate(gen.class_id_BitmapImage, &gen.IID_IBitmapImage, gen.IBitmapImage_Vtbl);
    const uri_obj = try createUri(spec.uri);
    defer releaseObj(uri_obj);
    try abi.check(bitmap.vtbl.put_UriSource(bitmap.ptr, uri_obj));

    var image_src = try queryInterface(bitmap.ptr, &IID_IImageSource, abi.IInspectable_Vtbl);
    defer image_src.deinit();
    var image = try activate(gen.class_id_Image, &gen.IID_IImage, gen.IImage_Vtbl);
    try abi.check(image.vtbl.put_Source(image.ptr, image_src.ptr));
    if (spec.width != 0 or spec.height != 0) {
        var fe = try queryInterface(image.ptr, &gen.IID_IFrameworkElement, gen.IFrameworkElement_Vtbl);
        defer fe.deinit();
        if (spec.width != 0) try abi.check(fe.vtbl.put_Width(fe.ptr, spec.width));
        if (spec.height != 0) try abi.check(fe.vtbl.put_Height(fe.ptr, spec.height));
    }

    var container = try activate("Microsoft.UI.Xaml.Documents.InlineUIContainer", &IID_IInlineUIContainer, IInlineUIContainer_Vtbl);
    var ui_el = try queryInterface(image.ptr, &gen.IID_IUIElement, gen.IUIElement_Vtbl);
    defer ui_el.deinit();
    try abi.check(container.vtbl.put_Child(container.ptr, ui_el.ptr));
    return container.ptr;
}

pub const LinkSpec = struct {
    uri: []const u8,
    underline_style: i32 = gen.UnderlineStyle.Single,
    click: ?ui.HandlerRef = null,
};

pub const RunSpec = struct {
    text: []const u8,
    bold: bool = false,
    semi_bold: bool = false,
    italic: bool = false,
    underline: bool = false,
    font_family: ?[]const u8 = null,
    link: ?LinkSpec = null,
    image: ?InlineImageSpec = null,
};

const normal_weight = gen.FontWeight{ .Weight = 400 };
const semi_bold_weight = gen.FontWeight{ .Weight = 600 };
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
    if (spec.semi_bold) try abi.check(te.vtbl.put_FontWeight(te.ptr, semi_bold_weight));
    if (spec.italic) try abi.check(te.vtbl.put_FontStyle(te.ptr, font_style_italic));
    if (spec.underline) try abi.check(te.vtbl.put_TextDecorations(te.ptr, text_deco_underline));
    if (spec.font_family) |name| {
        const ff = try makeFontFamily(name);
        defer releaseObj(ff);
        try abi.check(te.vtbl.put_FontFamily(te.ptr, ff));
    }
    return run.ptr;
}

var click_handlers: std.ArrayListUnmanaged(*ClickHandler) = .empty;

fn wrapRunInHyperlink(run: *anyopaque, link: LinkSpec) !*anyopaque {
    var hl = try activate(gen.class_id_Hyperlink, &gen.IID_IHyperlink, gen.IHyperlink_Vtbl);
    errdefer hl.deinit();

    const uri_obj = try createUri(link.uri);
    defer releaseObj(uri_obj);
    try abi.check(hl.vtbl.put_NavigateUri(hl.ptr, uri_obj));
    try abi.check(hl.vtbl.put_UnderlineStyle(hl.ptr, link.underline_style));

    var span = try queryInterface(hl.ptr, &gen.IID_ISpan, gen.ISpan_Vtbl);
    defer span.deinit();
    var inlines_raw: ?*anyopaque = null;
    try abi.check(span.vtbl.get_Inlines(span.ptr, &inlines_raw));
    var inlines = abi.ComPtr(IVector_Vtbl).init(inlines_raw.?, abi.currentThreadId());
    defer inlines.deinit();
    try abi.check(inlines.vtbl.Append(inlines.ptr, run));

    if (link.click) |handler| {
        const ch = try ClickHandler.create(handler);
        var token: gen.EventRegistrationToken = undefined;
        try abi.check(hl.vtbl.add_Click(hl.ptr, @ptrCast(ch), &token));
        try click_handlers.append(a, ch);
    }
    return hl.ptr;
}

const click_iid_pinterface = piid.fromSignature(
    "pinterface({9de1c534-6ae1-11e0-84e1-18a905bcc53f};rc(Microsoft.UI.Xaml.Documents.Hyperlink;{ac09bd16-cdfa-54c2-8d03-a474181545b1});rc(Microsoft.UI.Xaml.Documents.HyperlinkClickEventArgs;{f8f89552-873d-5ef5-82bf-c79a9509b07c}))",
);
const click_iid_rc = piid.fromSignature(
    "rc(Windows.Foundation.TypedEventHandler`2;rc(Microsoft.UI.Xaml.Documents.Hyperlink);rc(Microsoft.UI.Xaml.Documents.HyperlinkClickEventArgs))",
);
const iid_iunknown = abi.Guid.initString("00000000-0000-0000-c000-000000000046");
const iid_iagile = abi.Guid.initString("94ea2b94-e9cc-49e0-c0ff-ee64ca8f5b90");

const ClickHandler = struct {
    const Self = @This();
    vtbl: *const Vtbl = &static_vtbl,
    refcount: u32 = 1,
    handler: ui.HandlerRef,

    pub const Vtbl = extern struct {
        base: abi.IUnknown_Vtbl,
        Invoke: *const fn (*anyopaque, ?*anyopaque, ?*anyopaque) callconv(.winapi) abi.HRESULT,
    };
    const static_vtbl: Vtbl = .{
        .base = .{ .QueryInterface = qi, .AddRef = addRef, .Release = release },
        .Invoke = invokeThunk,
    };

    fn create(handler: ui.HandlerRef) !*Self {
        const p = try a.create(Self);
        p.* = .{ .handler = handler };
        return p;
    }
    fn guidEq(x: *const abi.Guid, y: *const abi.Guid) bool {
        return std.mem.eql(u8, std.mem.asBytes(x), std.mem.asBytes(y));
    }
    fn qi(self: *anyopaque, riid: *const abi.Guid, out: **anyopaque) callconv(.winapi) abi.HRESULT {
        const s: *Self = @ptrCast(@alignCast(self));
        if (guidEq(riid, &click_iid_pinterface) or guidEq(riid, &click_iid_rc) or
            guidEq(riid, &iid_iunknown) or guidEq(riid, &iid_iagile))
        {
            _ = s.vtbl.base.AddRef(self);
            out.* = self;
            return abi.hrFromBits(abi.S_OK);
        }
        @as(*?*anyopaque, @ptrCast(out)).* = null;
        return abi.hrFromBits(abi.E_NOINTERFACE);
    }
    fn addRef(self: *anyopaque) callconv(.winapi) u32 {
        const s: *Self = @ptrCast(@alignCast(self));
        s.refcount += 1;
        return s.refcount;
    }
    fn release(self: *anyopaque) callconv(.winapi) u32 {
        const s: *Self = @ptrCast(@alignCast(self));
        s.refcount -= 1;
        const n = s.refcount;
        if (n == 0) a.destroy(s);
        return n;
    }
    fn invokeThunk(self: *anyopaque, sender: ?*anyopaque, args: ?*anyopaque) callconv(.winapi) abi.HRESULT {
        const s: *Self = @ptrCast(@alignCast(self));
        _ = s.handler.invoke(s.handler.ctx, sender, args);
        return abi.hrFromBits(abi.S_OK);
    }
};

pub fn isDark(element: *anyopaque) bool {
    var fe = queryInterface(element, &gen.IID_IFrameworkElement, gen.IFrameworkElement_Vtbl) catch return false;
    defer fe.deinit();
    var theme: i32 = 0;
    if (abi.check(fe.vtbl.get_ActualTheme(fe.ptr, &theme))) |_| {
        return theme == 2;
    } else |_| {
        return false;
    }
}

pub fn setTextSelectionEnabled(richtextblock: *anyopaque, enabled: bool) bool {
    var rtb = queryInterface(richtextblock, &gen.IID_IRichTextBlock, gen.IRichTextBlock_Vtbl) catch |e| {
        log.err("rich-inline: QI IRichTextBlock for IsTextSelectionEnabled failed: {s} (host limitation)\n", .{@errorName(e)});
        return false;
    };
    defer rtb.deinit();
    if (abi.check(rtb.vtbl.put_IsTextSelectionEnabled(rtb.ptr, enabled))) |_| {
        return true;
    } else |e| {
        log.err("rich-inline: put_IsTextSelectionEnabled failed: {s} hr=0x{X:0>8} (host limitation)\n", .{ @errorName(e), abi.lastHresult() });
        return false;
    }
}

pub const ParagraphSpec = struct {
    runs: []const RunSpec,
    margin: ?[4]f32 = null,
};

fn appendParagraph(blocks: *abi.ComPtr(IVector_Vtbl), spec: ParagraphSpec) void {
    var para = activate(gen.class_id_Paragraph, &gen.IID_IParagraph, gen.IParagraph_Vtbl) catch |e| {
        log.err("rich-inline: activate Paragraph failed: {s}\n", .{@errorName(e)});
        return;
    };
    if (spec.margin) |m| {
        if (queryInterface(para.ptr, &gen.IID_IBlock, gen.IBlock_Vtbl)) |block_unwrapped| {
            var block = block_unwrapped;
            defer block.deinit();
            abi.check(block.vtbl.put_Margin(block.ptr, gen.Thickness{
                .Left = m[0],
                .Top = m[1],
                .Right = m[2],
                .Bottom = m[3],
            })) catch |e| {
                log.err("rich-inline: put_Margin failed: {s}\n", .{@errorName(e)});
            };
        } else |e| {
            log.err("rich-inline: Paragraph QI IBlock failed: {s}\n", .{@errorName(e)});
        }
    }
    var inlines_raw: ?*anyopaque = null;
    abi.check(para.vtbl.get_Inlines(para.ptr, &inlines_raw)) catch |e| {
        log.err("rich-inline: Paragraph.get_Inlines failed: {s}\n", .{@errorName(e)});
        para.deinit();
        return;
    };
    var inlines = abi.ComPtr(IVector_Vtbl).init(inlines_raw.?, abi.currentThreadId());
    defer inlines.deinit();

    var count: usize = 0;
    for (spec.runs) |run_spec| {
        const element: *anyopaque = if (run_spec.image) |img_spec| blk: {
            break :blk makeInlineImage(img_spec) catch |e| {
                log.err("rich-inline: makeInlineImage at {d} failed: {s} hr=0x{X:0>8}\n", .{ count, @errorName(e), abi.lastHresult() });
                break;
            };
        } else blk: {
            var run = makeRun(run_spec) catch |e| {
                log.err("rich-inline: makeRun at {d} failed: {s}\n", .{ count, @errorName(e) });
                break;
            };
            if (run_spec.link) |link| {
                run = wrapRunInHyperlink(run, link) catch |e| {
                    log.err("rich-inline: wrapRunInHyperlink at {d} failed: {s} hr=0x{X:0>8}\n", .{ count, @errorName(e), abi.lastHresult() });
                    break;
                };
            }
            break :blk run;
        };
        abi.check(inlines.vtbl.Append(inlines.ptr, element)) catch |e| {
            log.err("rich-inline: Append at {d} failed: {s} hr=0x{X:0>8}\n", .{ count, @errorName(e), abi.lastHresult() });
            break;
        };
        count += 1;
    }
    abi.check(blocks.vtbl.Append(blocks.ptr, para.ptr)) catch |e| {
        log.err("rich-inline: Blocks.Append failed: {s} hr=0x{X:0>8}\n", .{ @errorName(e), abi.lastHresult() });
        para.deinit();
        return;
    };
    log.trace("rich-inline: {d} runs in a paragraph\n", .{count});
}

pub fn fillParagraphs(richtextblock: *anyopaque, paragraphs: []const ParagraphSpec) void {
    var rtb = queryInterface(richtextblock, &gen.IID_IRichTextBlock, gen.IRichTextBlock_Vtbl) catch |e| {
        log.err("rich-inline: QI IRichTextBlock failed: {s}\n", .{@errorName(e)});
        return;
    };
    defer rtb.deinit();

    var blocks_raw: ?*anyopaque = null;
    abi.check(rtb.vtbl.get_Blocks(rtb.ptr, &blocks_raw)) catch |e| {
        log.err("rich-inline: get_Blocks failed: {s} hr=0x{X:0>8}\n", .{ @errorName(e), abi.lastHresult() });
        return;
    };
    var blocks = abi.ComPtr(IVector_Vtbl).init(blocks_raw.?, abi.currentThreadId());
    defer blocks.deinit();
    _ = blocks.vtbl.Clear(blocks.ptr);

    for (paragraphs) |spec| appendParagraph(&blocks, spec);
}

pub fn fill(richtextblock: *anyopaque, runs: []const RunSpec) void {
    const one = [_]ParagraphSpec{.{ .runs = runs }};
    fillParagraphs(richtextblock, &one);
}
