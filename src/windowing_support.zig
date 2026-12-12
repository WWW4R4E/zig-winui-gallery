const std = @import("std");
const a = std.heap.page_allocator;

const zw = @import("zig_winui_reactor");
const win = zw.runtime.window;
const gen = zw.generated;
const log = zw.log;
const app_window_content = @import("app_window_content.zig");

var live: std.ArrayListUnmanaged(*win.Window) = .empty;

pub const Kind = enum {
    plain,
    configured,
    centered,
    presenter,
    minmax,
    modal,
    fullscreen,
    compact,
    sized,
    backdrop,
};

pub const Options = struct {
    title: []const u8 = "",
    no_title: bool = false,
    body: []const u8 = "",
    width: i32 = 800,
    height: i32 = 500,
    x: i32 = 50,
    y: i32 = 50,
    min_w: ?i32 = null,
    min_h: ?i32 = null,
    max_w: ?i32 = null,
    max_h: ?i32 = null,
    always_on_top: bool = false,
    maximizable: bool = true,
    minimizable: bool = true,
    resizable: bool = true,
    border: bool = true,
    title_bar: bool = true,
    compact: i32 = 0,
    extended: bool = false,
    tall: bool = false,
    backdrop: i32 = 0,
    content_kind: ?app_window_content.Kind = null,
};

fn setBody(window: *win.Window, body: []const u8, kind: ?app_window_content.Kind) void {
    if (kind) |k| {
        app_window_content.mount(window, k);
    } else {
        window.setTextContent(body);
    }
}

fn iconPath() ?[]const u8 {
    const k32 = @import("win32").kernel32;
    var buf: [4096]u16 = undefined;
    const len = k32.GetModuleFileNameW(k32.GetModuleHandleW(null), @ptrCast(&buf), @intCast(buf.len));
    if (len == 0 or len >= buf.len) return null;
    const exe = std.unicode.utf16LeToUtf8Alloc(a, buf[0..len]) catch return null;
    defer a.free(exe);
    const dir = std.fs.path.dirname(exe) orelse return null;
    return std.fmt.allocPrint(a, "{s}/GalleryIcon.ico", .{dir}) catch null;
}

fn dipToPx(window: *win.Window, dip: i32) i32 {
    const dpi = zw.runtime.dpi.readDpiForWindow(window.*);
    return @intFromFloat(@round(@as(f64, @floatFromInt(dip)) * @as(f64, @floatFromInt(dpi)) / 96.0));
}

fn newWindow(title: []const u8, no_title: bool, gallery_chrome: bool) !win.Window {
    var created = try win.create(a);
    errdefer created.deinit();
    if (!no_title) try created.setTitle(a, if (title.len != 0) title else "zigwinrt — child window");
    created.setBackdrop(a, .mica) catch {};
    if (gallery_chrome) {
        created.setTitleBarTheme(.use_default_app_mode);
        if (iconPath()) |path| created.setIcon(a, path) catch {};
    }
    return created;
}

pub fn open(kind: Kind, o: Options) void {
    var created = newWindow(o.title, o.no_title, kind != .sized) catch |e| {
        log.err("gallery-window: create failed: {s}\n", .{@errorName(e)});
        return;
    };
    const slot = a.create(win.Window) catch {
        created.deinit();
        return;
    };
    slot.* = created;
    const window = slot;
    const body = if (o.body.len != 0) o.body else "New child window!";

    switch (kind) {
        .plain => {
            window.setTextContent(body);
            window.resizeClient(500, 500);
        },
        .configured => {
            setBody(window, body, o.content_kind);
            window.applyPresenter(.{
                .always_on_top = o.always_on_top,
                .maximizable = o.maximizable,
                .minimizable = o.minimizable,
                .resizable = o.resizable,
                .border = o.border,
            });
            window.setBorderAndTitleBar(o.border, o.title_bar);
            window.setPosition(o.x, o.y) catch {};
            window.setSize(o.width, o.height) catch {};
        },
        .centered => {
            setBody(window, body, o.content_kind);
            window.centerOnPrimary(o.width, o.height);
        },
        .presenter => {
            setBody(window, body, o.content_kind);
            window.setSize(o.width, o.height) catch {};
            window.applyPresenter(.{
                .always_on_top = o.always_on_top,
                .maximizable = o.maximizable,
                .minimizable = o.minimizable,
                .resizable = o.resizable,
                .border = o.border,
            });
            window.setBorderAndTitleBar(o.border, o.title_bar);
        },
        .minmax => {
            setBody(window, body, o.content_kind);
            window.setMinSize(o.min_w, o.min_h);
            window.setMaxSize(o.max_w, o.max_h);
            window.applyPresenter(.{ .maximizable = false });
            window.setSize(o.width, o.height) catch {};
        },
        .modal => {
            setBody(window, body, o.content_kind);
            window.applyPresenter(.{ .always_on_top = true, .maximizable = false });
        },
        .fullscreen => {
            setBody(window, body, o.content_kind);
            window.setPresenterKind(gen.AppWindowPresenterKind.FullScreen);
        },
        .compact => {
            setBody(window, body, o.content_kind);
            const size: win.CompactOverlaySize = switch (o.compact) {
                1 => .medium,
                2 => .large,
                else => .small,
            };
            window.setCompactOverlayPresenter(size);
        },
        .sized => {
            window.setTextContentTopLeft(body);
            window.setMinSize(o.min_w, o.min_h);
            window.setMaxSize(o.max_w, o.max_h);
            window.applyPresenter(.{ .maximizable = false });
            window.setSize(dipToPx(window, o.width), dipToPx(window, o.height)) catch {};
        },
        .backdrop => {
            window.setTextContent(body);
            const material: win.Window.Backdrop = switch (o.backdrop) {
                1 => .mica_alt,
                2 => .desktop_acrylic,
                else => .mica,
            };
            window.setBackdrop(a, material) catch |e| {
                log.err("gallery-window: setBackdrop failed: {s}\n", .{@errorName(e)});
            };
            window.resizeClient(520, 360);
        },
    }

    if (o.extended) {
        window.setExtendsContentIntoTitleBar(true) catch {};
        window.setTitleBarHeightOption(if (o.tall) .tall else .standard) catch {};
    }

    if (o.content_kind == null) {
        window.activate() catch |e| {
            log.err("gallery-window: activate failed: {s}\n", .{@errorName(e)});
        };
    }
    if (kind == .presenter) {
        window.resizeClient(o.width, o.height);
    }
    live.append(a, window) catch {};
}

pub const TitleBarColors = win.Window.TitleBarColors;

var color_window: ?*win.Window = null;
var extend_window: ?*win.Window = null;
var theme_window: ?*win.Window = null;

fn colorWindowClosed(_: *anyopaque) callconv(.c) void {
    color_window = null;
}
fn extendWindowClosed(_: *anyopaque) callconv(.c) void {
    extend_window = null;
}
fn themeWindowClosed(_: *anyopaque) callconv(.c) void {
    theme_window = null;
}

fn heightOption(index: i32) win.Window.TitleBarHeight {
    return switch (index) {
        1 => .tall,
        2 => .collapsed,
        else => .standard,
    };
}

fn titleBarTheme(index: i32) win.Window.TitleBarTheme {
    return switch (index) {
        0 => .legacy,
        1 => .use_default_app_mode,
        2 => .light,
        3 => .dark,
        else => .use_default_app_mode,
    };
}

fn newTitleBarWindow(title: []const u8, body: []const u8) ?*win.Window {
    const window = a.create(win.Window) catch return null;
    const created = newWindow(title, false, true) catch return null;
    window.* = created;
    window.setTextContent(body);
    window.applyPresenter(.{ .always_on_top = true, .resizable = false });
    window.setSize(600, 400) catch {};
    window.activate() catch |e| {
        log.err("gallery-window: title bar window activate failed: {s}\n", .{@errorName(e)});
    };
    live.append(a, window) catch {};
    return window;
}

pub fn openColorTitleBar(colors: TitleBarColors) void {
    const window = newTitleBarWindow(
        "AppWindowTitleBarWindow",
        "This is a sample window to demonstrate AppWindowTitleBar color customization.",
    ) orelse return;
    window.setTitleBarColors(colors);
    window.addClosed(a, undefined, colorWindowClosed) catch {};
    color_window = window;
}

pub fn openTitleBarExtend(extend: bool, height_index: i32) void {
    const window = newTitleBarWindow(
        "AppWindowTitleBarExtendWindow",
        "This is a sample window to demonstrate content extending into the title bar area and title bar height options.",
    ) orelse return;
    window.setTitleBarButtonBackgroundColor(.{ .A = 0, .R = 0, .G = 0, .B = 0 });
    if (extend) {
        window.setExtendsContentIntoTitleBar(true) catch {};
        window.setTitleBarHeightOption(heightOption(height_index)) catch {};
    }
    window.addClosed(a, undefined, extendWindowClosed) catch {};
    extend_window = window;
}

pub fn openTitleBarTheme(theme_index: i32) void {
    const window = newTitleBarWindow(
        "AppWindowTitleBarThemeHeightWindow",
        "This is a sample window to demonstrate AppWindowTitleBar theme customization.",
    ) orelse return;
    window.setTitleBarTheme(titleBarTheme(theme_index));
    window.addClosed(a, undefined, themeWindowClosed) catch {};
    theme_window = window;
}

pub fn setColorTitleBarColors(colors: TitleBarColors) void {
    if (color_window) |w| w.setTitleBarColors(colors);
}

pub fn setTitleBarExtend(extend: bool) void {
    if (extend_window) |w| w.setExtendsContentIntoTitleBar(extend) catch {};
}

pub fn setTitleBarHeight(index: i32) void {
    if (extend_window) |w| {
        if ((w.isExtendsContentIntoTitleBar() catch false)) {
            w.setTitleBarHeightOption(heightOption(index)) catch {};
        }
    }
}

pub fn setTitleBarTheme(index: i32) void {
    if (theme_window) |w| w.setTitleBarTheme(titleBarTheme(index));
}
