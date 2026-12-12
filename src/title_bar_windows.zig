const std = @import("std");

const zw = @import("zig_winui_reactor");
const win = zw.runtime.window;
const gen = zw.generated;
const abi = zw.abi;
const Dispatcher = zw.runtime.dispatcher.Dispatcher;
const View = zw.ui.view.View;
const DragRegion = zw.ui.view.DragRegion;
const GridLength = zw.ui.view.GridLength;

const log = zw.log;

fn iconPath(allocator: std.mem.Allocator) ?[]const u8 {
    const k32 = @import("win32").kernel32;
    var buf: [4096]u16 = undefined;
    const len = k32.GetModuleFileNameW(k32.GetModuleHandleW(null), @ptrCast(&buf), @intCast(buf.len));
    if (len == 0 or len >= buf.len) return null;
    const exe = std.unicode.utf16LeToUtf8Alloc(allocator, buf[0..len]) catch return null;
    defer allocator.free(exe);
    const dir = std.fs.path.dirname(exe) orelse return null;
    return std.fmt.allocPrint(allocator, "{s}/GalleryIcon.ico", .{dir}) catch null;
}

fn configureWindow(w: *win.Window, title_bar_slot: ?*zw.ui.ir.RefSlot) void {
    if (title_bar_slot) |slot| {
        if (slot.obj) |element| {
            w.setExtendsContentIntoTitleBar(true) catch |e| {
                log.err("title-bar-window: extend failed: {s}\n", .{@errorName(e)});
            };
            w.setTitleBar(element) catch |e| {
                log.err("title-bar-window: setTitleBar failed: {s}\n", .{@errorName(e)});
            };
            w.setTitleBarHeightOption(.tall) catch |e| {
                log.err("title-bar-window: height failed: {s}\n", .{@errorName(e)});
            };
        }
    }
}

// ---- End-to-end TitleBar window ----

const E2EMsg = union(enum) {
    pane_toggle,
};

const E2ESpec = struct {
    pub const Input = []const u8;
    pub const State = struct {
        pane_open: bool = true,
    };
    pub const Msg = E2EMsg;

    pub fn create(_: Input, _: *anyopaque) !State {
        return .{};
    }

    pub fn update(st: *State, m: Msg, _: *anyopaque) void {
        switch (m) {
            .pane_toggle => st.pane_open = !st.pane_open,
        }
    }

    pub fn view(st: *const State, icon_uri: Input, ctx: *zw.ui.component.ViewCtx(Msg)) View {
        const symbol = zw.ui.ir.NavItem;
        _ = symbol;
        const menu = [_]zw.ui.ir.NavItem{
            .{ .label = "Menu Item1", .tag = "SamplePage1", .icon = 0xE768 },
            .{ .label = "Menu Item2", .tag = "SamplePage2", .icon = 0xE74E },
            .{ .label = "Menu Item3", .tag = "SamplePage3", .icon = 0xE72C },
            .{ .label = "Menu Item4", .tag = "SamplePage4", .icon = 0xE896 },
        };
        const titlebar = ctx.titleBar("e2e-titlebar", .{
            .title = "WinUI Gallery",
            .subtitle = "TitleBar sample",
            .back_button_visible = true,
            .pane_toggle_visible = true,
            .pane_toggle_action = ctx.click(.pane_toggle).action,
            .height_option = .tall,
            .content = ctx.autoSuggestBox(.{
                .placeholder_text = "Search...",
                .query_icon_glyph = "\u{E721}",
            }).styled(.{ .max_width = 580, .h_align = .stretch, .v_align = .center }),
            .right_header = ctx.personPicture(.{ .initials = "JD" }).styled(.{ .width = 30, .height = 30 }),
            .icon_uri = icon_uri,
        });
        const nav = ctx.navigationView("e2e-nav", .{
            .items = &menu,
            .is_back_button_visible = .collapsed,
            .is_pane_toggle_button_visible = false,
            .is_settings_visible = false,
            .is_pane_open = st.pane_open,
            .content = ctx.frame(.empty, .{}).styled(.{ .h_align = .stretch, .v_align = .stretch }),
        });
        const rows = [_]GridLength{ .{ .auto = {} }, .{ .star = 1 } };
        const cols = [_]GridLength{.{ .star = 1 }};
        return ctx.grid(&rows, &cols, &.{
            titlebar.styled(.{ .grid_row = 0 }),
            nav.styled(.{ .grid_row = 1, .h_align = .stretch, .v_align = .stretch }),
        });
    }
};

// ---- Drag-regions TitleBar window ----

const DragMsg = union(enum) {
    badge_mode: i32,
    toggle_extra,
    recompute,
    badge_click,
};

const DragSpec = struct {
    pub const Input = []const u8;
    pub const State = struct {
        badge_mode: i32 = 0,
        show_extra: bool = false,
        status: []const u8 = "",
    };
    pub const Msg = DragMsg;

    pub fn create(_: Input, _: *anyopaque) !State {
        return .{};
    }

    pub fn update(st: *State, m: Msg, _: *anyopaque) void {
        switch (m) {
            .badge_mode => |i| {
                if (i >= 0) st.badge_mode = i;
            },
            .toggle_extra => {
                st.show_extra = !st.show_extra;
                st.status = if (st.show_extra)
                    "Added a Button to TitleBar.Content. Call RecomputeDragRegions() to refresh drag regions."
                else
                    "Removed the Button. Call RecomputeDragRegions() to refresh drag regions.";
            },
            .recompute => {
                st.status = "RecomputeDragRegions() called.";
                recomputeDragRegionsForDrag();
            },
            .badge_click => st.status = "Status badge clicked",
        }
    }

    fn badgeDragRegion(st: *const State) DragRegion {
        return switch (st.badge_mode) {
            1 => .on,
            2 => .off,
            else => .auto,
        };
    }

    pub fn view(st: *const State, icon_uri: Input, ctx: *zw.ui.component.ViewCtx(Msg)) View {
        const badge = ctx.button("Status", .badge_click).styled(.{
            .apply_style = "AccentButtonStyle",
            .v_align = .center,
            .drag_region = badgeDragRegion(st),
        });
        var right: [2]View = undefined;
        right[0] = if (st.show_extra)
            ctx.button("Extra", null).styled(.{ .v_align = .center })
        else
            .empty;
        right[1] = badge;
        var content = ctx.grid(&.{}, &.{ .{ .star = 1 }, .{ .auto = {} } }, &.{
            ctx.autoSuggestBox(.{
                .placeholder_text = "Search...",
                .query_icon_glyph = "\u{E721}",
            }).styled(.{ .max_width = 580, .h_align = .stretch, .v_align = .center }).cell(.{ .column = 0 }),
            ctx.hstack(8, &right).styled(.{ .v_align = .center }).cell(.{ .column = 1 }),
        });
        content.grid.column_spacing = 8;

        const titlebar = ctx.titleBar("drag-titlebar", .{
            .title = "Drag regions",
            .subtitle = "Try dragging the window",
            .height_option = .tall,
            .auto_refresh_drag_regions = true,
            .content = content.styled(.{ .h_align = .stretch }),
            .icon_uri = icon_uri,
        });

        const secondary = zw.ui.view.Theme.secondary_text;
        const body = ctx.vstack(16, &.{
            ctx.text("Custom drag regions").styled(.{ .apply_style = "SubtitleTextBlockStyle" }),
            ctx.text("Try dragging the window from different parts of the title bar. Interactive controls (like the search box) are automatically excluded from the drag region by the new default behavior in Windows App SDK 2.1.").styled(.{ .text_wrapping = .wrap_whole_words }),
            ctx.text("Status badge: TitleBar.IsDragRegion").styled(.{ .apply_style = "BodyStrongTextBlockStyle" }),
            ctx.text("Pick a value for the badge in the title bar.").styled(.{ .foreground = .{ .theme = secondary }, .text_wrapping = .wrap_whole_words }),
            ctx.radioButtons(.{
                .items = &.{
                    "Unset (framework decides — clickable, since Button is interactive)",
                    "True (always draggable — overrides the framework default)",
                    "False (always clickable)",
                },
                .selected_index = st.badge_mode,
                .on_change = ctx.payload("drag-badge-mode", badgeModeFromSender),
            }),
            ctx.text("Dynamic content").styled(.{ .apply_style = "BodyStrongTextBlockStyle" }),
            ctx.text("When you add or remove elements in TitleBar.Content at runtime, call RecomputeDragRegions() to refresh.").styled(.{ .foreground = .{ .theme = secondary }, .text_wrapping = .wrap_whole_words }),
            ctx.hstack(8, &.{
                ctx.button("Toggle extra title bar button", .toggle_extra),
                ctx.button("RecomputeDragRegions()", .recompute),
            }),
            ctx.text(st.status).styled(.{ .foreground = .{ .theme = secondary }, .text_wrapping = .wrap_whole_words }),
        }).styled(.{ .max_width = 640, .margin = .{ 32, 24, 32, 24 } });

        const rows = [_]GridLength{ .{ .auto = {} }, .{ .star = 1 } };
        const cols = [_]GridLength{.{ .star = 1 }};
        return ctx.grid(&rows, &cols, &.{
            titlebar.styled(.{ .grid_row = 0 }),
            ctx.scrollViewer(body).styled(.{ .grid_row = 1, .h_align = .stretch, .v_align = .stretch }),
        });
    }
};

fn badgeModeFromSender(_: zw.ui.component.PayloadSink, sender: ?*anyopaque) DragMsg {
    return .{ .badge_mode = zw.ui.read.radioButtonsSelectedIndexOf(sender) orelse -1 };
}

fn recomputeDragRegionsForDrag() void {
    const host = drag_host orelse return;
    const comp = host.component() orelse return;
    const slot = comp.hooks.title_bar_slot orelse return;
    const element = slot.obj orelse return;
    const base = abi.ComPtr(abi.IInspectable_Vtbl).init(element, abi.currentThreadId());
    var out: *anyopaque = undefined;
    abi.check(base.vtbl.base.QueryInterface(base.ptr, &gen.IID_ITitleBar2, &out)) catch return;
    var tb = abi.ComPtr(gen.ITitleBar2_Vtbl).init(out, abi.currentThreadId());
    defer tb.deinit();
    _ = tb.vtbl.RecomputeDragRegions(tb.ptr);
}

const E2EHost = zw.runtime.window_component.WindowComponent(E2ESpec);
const DragHost = zw.runtime.window_component.WindowComponent(DragSpec);

fn beforeActivateE2E(_: *anyopaque, w: *win.Window, comp: *E2EHost.ComponentHost) void {
    configureWindow(w, comp.hooks.title_bar_slot);
}

fn beforeActivateDrag(_: *anyopaque, w: *win.Window, comp: *DragHost.ComponentHost) void {
    configureWindow(w, comp.hooks.title_bar_slot);
}

var e2e_host: ?*E2EHost = null;
var drag_host: ?*DragHost = null;

const CloseWhich = enum { e2e, drag };
const CloseCtx = struct {
    which: CloseWhich,
    window: *win.Window,
};

fn onClosed(raw: *anyopaque) callconv(.c) void {
    const ctx: *CloseCtx = @ptrCast(@alignCast(raw));
    const allocator = std.heap.page_allocator;
    switch (ctx.which) {
        .e2e => {
            if (e2e_host) |h| h.destroy();
            e2e_host = null;
        },
        .drag => {
            if (drag_host) |h| h.destroy();
            drag_host = null;
        },
    }
    ctx.window.deinit();
    allocator.destroy(ctx.window);
    allocator.destroy(ctx);
}

fn registerClose(allocator: std.mem.Allocator, w: *win.Window, which: CloseWhich) void {
    const ctx = allocator.create(CloseCtx) catch return;
    ctx.* = .{ .which = which, .window = w };
    w.addClosed(allocator, ctx, onClosed) catch allocator.destroy(ctx);
}

fn openE2EInner(allocator: std.mem.Allocator) void {
    if (e2e_host != null) return;
    const icon_path = iconPath(allocator) orelse "";
    const w = allocator.create(win.Window) catch return;
    const created = win.create(allocator) catch {
        allocator.destroy(w);
        return;
    };
    w.* = created;
    w.setTitle(allocator, "TitleBarWindow") catch {};
    w.setBackdrop(allocator, .mica) catch {};
    if (icon_path.len != 0) w.setIcon(allocator, icon_path) catch {};

    const dispatcher = Dispatcher.current(allocator) catch null;
    const host = E2EHost.mount(allocator, w, icon_path, .{
        .dispatcher = dispatcher orelse return,
        .install_environment_bridges = true,
        .before_activate = beforeActivateE2E,
    }) catch |e| {
        log.err("title-bar-window: e2e mount failed: {s}\n", .{@errorName(e)});
        return;
    };
    registerClose(allocator, w, .e2e);
    e2e_host = host;
}

fn openDragInner(allocator: std.mem.Allocator) void {
    if (drag_host != null) return;
    const icon_path = iconPath(allocator) orelse "";
    const w = allocator.create(win.Window) catch return;
    const created = win.create(allocator) catch {
        allocator.destroy(w);
        return;
    };
    w.* = created;
    w.setTitle(allocator, "TitleBar drag regions sample") catch {};
    w.setBackdrop(allocator, .mica) catch {};
    if (icon_path.len != 0) w.setIcon(allocator, icon_path) catch {};

    const dispatcher = Dispatcher.current(allocator) catch null;
    const host = DragHost.mount(allocator, w, icon_path, .{
        .dispatcher = dispatcher orelse return,
        .install_environment_bridges = true,
        .before_activate = beforeActivateDrag,
    }) catch |e| {
        log.err("title-bar-window: drag mount failed: {s}\n", .{@errorName(e)});
        return;
    };
    registerClose(allocator, w, .drag);
    drag_host = host;
}

pub fn openE2E() void {
    openE2EInner(std.heap.page_allocator);
}

pub fn openDragRegions() void {
    openDragInner(std.heap.page_allocator);
}
