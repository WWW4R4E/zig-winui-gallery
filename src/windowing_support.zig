const std = @import("std");
const a = std.heap.page_allocator;

const zw = @import("zig_winui_reactor");
const win = zw.runtime.window;
const gen = zw.generated;
const log = zw.log;

var live: std.ArrayListUnmanaged(win.Window) = .empty;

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
};

fn newWindow(title: []const u8) !win.Window {
    var created = try win.create(a);
    errdefer created.deinit();
    try created.setTitle(a, if (title.len != 0) title else "zigwinrt — child window");
    created.setBackdrop(a, .mica) catch {};
    return created;
}

pub fn open(kind: Kind, o: Options) void {
    var window = newWindow(o.title) catch |e| {
        log.err("gallery-window: create failed: {s}\n", .{@errorName(e)});
        return;
    };
    const body = if (o.body.len != 0) o.body else "New child window!";

    switch (kind) {
        .plain => {
            window.setTextContent(body);
            window.resizeClient(500, 500);
        },
        .configured => {
            window.setTextContent(body);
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
            window.setTextContent(body);
            window.centerOnPrimary(o.width, o.height);
        },
        .presenter => {
            window.setTextContent(body);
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
            window.setTextContent(body);
            window.setMinSize(o.min_w, o.min_h);
            window.setMaxSize(o.max_w, o.max_h);
            window.applyPresenter(.{ .maximizable = false });
        },
        .modal => {
            window.setTextContent(body);
            window.applyPresenter(.{ .always_on_top = true, .maximizable = false });
        },
        .fullscreen => {
            window.setTextContent(body);
            window.setPresenterKind(gen.AppWindowPresenterKind.FullScreen);
        },
        .compact => {
            window.setTextContent(body);
            window.setPresenterKind(gen.AppWindowPresenterKind.CompactOverlay);
            const sizes = [_]struct { w: i32, h: i32 }{
                .{ .w = 320, .h = 220 },
                .{ .w = 480, .h = 320 },
                .{ .w = 640, .h = 440 },
            };
            const idx: usize = if (o.compact >= 0 and o.compact < 3) @intCast(o.compact) else 0;
            window.resizeClient(sizes[idx].w, sizes[idx].h);
        },
        .sized => {
            window.setTextContent(body);
            window.setMinSize(o.min_w, o.min_h);
            window.setMaxSize(o.max_w, o.max_h);
            window.applyPresenter(.{ .maximizable = false });
            window.setSize(o.width, o.height) catch {};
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

    window.activate() catch |e| {
        log.err("gallery-window: activate failed: {s}\n", .{@errorName(e)});
    };
    live.append(a, window) catch {};
}
