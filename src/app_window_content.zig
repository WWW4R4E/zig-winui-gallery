const std = @import("std");

const zw = @import("zig_winui_reactor");
const win = zw.runtime.window;
const gen = zw.generated;
const abi = zw.abi;
const Dispatcher = zw.runtime.dispatcher.Dispatcher;
const log = zw.log;

const a = std.heap.page_allocator;

pub const Kind = enum {
    creating,
    centered,
    presenter,
    minmax,
    modal,
    fullscreen,
    compact,
};

const WinMsg = union(enum) {
    hide,
    hide_show,
    close,
    maximize,
    minimize,
    restore,
    minimize_restore,
};

const ShowCtx = struct {
    app_window: abi.ComPtr(gen.IAppWindow_Vtbl),
    timer: ?zw.runtime.dispatcher.Timer = null,
};

var pending_show: ?*ShowCtx = null;

const RestoreCtx = struct {
    window: *win.Window,
    timer: ?zw.runtime.dispatcher.Timer = null,
};

var pending_restore: ?*RestoreCtx = null;

fn onShowTick(user: *anyopaque) callconv(.c) void {
    const sc: *ShowCtx = @ptrCast(@alignCast(user));
    abi.check(sc.app_window.vtbl.Show(sc.app_window.ptr)) catch {};
    if (sc.timer) |*t| t.stop() catch {};
    if (pending_show == sc) pending_show = null;
}

fn onRestoreTick(user: *anyopaque) callconv(.c) void {
    const rc: *RestoreCtx = @ptrCast(@alignCast(user));
    presenterAction(rc.window, .restore);
    if (rc.timer) |*t| t.stop() catch {};
    if (pending_restore == rc) pending_restore = null;
}

fn presenterAction(window: *win.Window, comptime which: enum { maximize, minimize, restore }) void {
    var aw = window.appWindow() catch return;
    defer aw.deinit();
    var raw: ?*anyopaque = null;
    abi.check(aw.vtbl.get_Presenter(aw.ptr, &raw)) catch return;
    var base = abi.ComPtr(abi.IInspectable_Vtbl).init(raw.?, abi.currentThreadId());
    defer base.deinit();
    var p = base.query(&gen.IID_IOverlappedPresenter, gen.IOverlappedPresenter_Vtbl) catch return;
    defer p.deinit();
    switch (which) {
        .maximize => abi.check(p.vtbl.Maximize(p.ptr)) catch {},
        .minimize => abi.check(p.vtbl.Minimize(p.ptr)) catch {},
        .restore => abi.check(p.vtbl.Restore(p.ptr)) catch {},
    }
}

fn hideWindow(window: *win.Window) void {
    var aw = window.appWindow() catch return;
    defer aw.deinit();
    abi.check(aw.vtbl.Hide(aw.ptr)) catch {};
}

fn closeWindow(window: *win.Window) void {
    abi.check(window.iface.vtbl.Close(window.iface.ptr)) catch {};
}

fn hideAndShow(window: *win.Window) void {
    var aw = window.appWindow() catch return;
    abi.check(aw.vtbl.Hide(aw.ptr)) catch {};
    const sc = a.create(ShowCtx) catch {
        aw.deinit();
        return;
    };
    sc.* = .{ .app_window = aw };
    var dispatcher = Dispatcher.current(a) catch {
        aw.deinit();
        a.destroy(sc);
        return;
    };
    var timer = zw.runtime.dispatcher.Timer.create(a, &dispatcher, 3000, false, sc, onShowTick) catch {
        aw.deinit();
        a.destroy(sc);
        return;
    };
    sc.timer = timer;
    timer.start() catch {};
    pending_show = sc;
}

fn minimizeAndRestore(window: *win.Window) void {
    presenterAction(window, .minimize);
    const rc = a.create(RestoreCtx) catch return;
    rc.* = .{ .window = window };
    var dispatcher = Dispatcher.current(a) catch {
        a.destroy(rc);
        return;
    };
    var timer = zw.runtime.dispatcher.Timer.create(a, &dispatcher, 3000, false, rc, onRestoreTick) catch {
        a.destroy(rc);
        return;
    };
    rc.timer = timer;
    timer.start() catch {};
    pending_restore = rc;
}

const Spec = struct {
    pub const Input = struct {
        window: *win.Window,
        kind: Kind,
    };
    pub const State = struct {
        window: *win.Window,
        kind: Kind,
    };
    pub const Msg = WinMsg;

    pub fn create(input: Input, _: *anyopaque) !State {
        return .{ .window = input.window, .kind = input.kind };
    }

    pub fn update(st: *State, m: Msg, _: *anyopaque) void {
        switch (m) {
            .hide => hideWindow(st.window),
            .hide_show => hideAndShow(st.window),
            .close => closeWindow(st.window),
            .maximize => presenterAction(st.window, .maximize),
            .minimize => presenterAction(st.window, .minimize),
            .restore => presenterAction(st.window, .restore),
            .minimize_restore => minimizeAndRestore(st.window),
        }
    }

    fn tipButton(ctx: anytype, label: []const u8, m: Msg, tip: []const u8) zw.ui.view.View {
        return ctx.toolTipAttach(ctx.button(label, m).styled(.{ .width = 200 }), .{ .content = tip });
    }

    fn closeButton(ctx: anytype, m: Msg, tip: []const u8) zw.ui.view.View {
        const critical = zw.ui.view.Theme.system_critical;
        const content = ctx.hstack(4, &.{
            ctx.symbolIcon(.{ .symbol = .cancel }).styled(.{
                .foreground = .{ .theme = critical },
                .margin = .{ 0, 0, 4, 0 },
            }),
            ctx.text("Close").styled(.{ .foreground = .{ .theme = critical } }),
        }).styled(.{ .v_align = .center });
        return ctx.toolTipAttach(
            ctx.buttonWith(content, m).styled(.{ .width = 200, .margin = .{ 0, 16, 0, 0 }, .automation_name = "Close" }),
            .{ .content = tip },
        );
    }

    pub fn view(st: *const State, _: Input, ctx: *zw.ui.component.ViewCtx(Msg)) zw.ui.view.View {
        const arena = ctx.arena.allocator();
        var items = std.ArrayListUnmanaged(zw.ui.view.View).empty;
        var spacing: f64 = 8;
        switch (st.kind) {
            .creating => {
                items.append(arena, tipButton(ctx, "Hide", .hide, "Hides the window from all UX representations in the system but keeps the object alive.")) catch {};
                items.append(arena, ctx.toolTipAttach(
                    ctx.buttonWith(ctx.text("Hide and show the window after 3 seconds").styled(.{
                        .text_wrapping = .wrap_whole_words,
                        .h_align = .center,
                    }), .hide_show).styled(.{ .width = 200 }),
                    .{ .content = "Hides and then shows the window and activates it after 3 seconds." },
                )) catch {};
                items.append(arena, closeButton(ctx, .close, "Closes the window and releases all resources.")) catch {};
            },
            .centered => {
                items.append(arena, ctx.text("This is a centred sample window").styled(.{
                    .apply_style = "TitleTextBlockStyle",
                    .h_align = .center,
                })) catch {};
            },
            .presenter, .minmax => {
                spacing = 10;
                items.append(arena, tipButton(ctx, "Maximize", .maximize, "Maximizes the window.")) catch {};
                items.append(arena, tipButton(ctx, "Minimize", .minimize, "Minimizes the window.")) catch {};
                items.append(arena, ctx.buttonWith(ctx.text("Minimize and restore the window after 3 seconds").styled(.{
                    .text_wrapping = .wrap_whole_words,
                    .h_align = .center,
                }), .minimize_restore).styled(.{ .width = 200 })) catch {};
                items.append(arena, closeButton(ctx, .close, "Closes the window and releases all resources.")) catch {};
            },
            .modal => {
                items.append(arena, ctx.text("Modal Window").styled(.{ .apply_style = "TitleTextBlockStyle", .h_align = .center })) catch {};
                items.append(arena, ctx.text("This is a modal window created using AppWindow with OverlappedPresenter.").styled(.{
                    .text_wrapping = .wrap_whole_words,
                    .h_align = .center,
                })) catch {};
                items.append(arena, ctx.button("OK", .close).styled(.{ .width = 200 })) catch {};
                items.append(arena, ctx.button("Cancel", .close).styled(.{ .width = 200 })) catch {};
            },
            .fullscreen => {
                items.append(arena, ctx.text("This window is running in Fullscreen mode").styled(.{
                    .apply_style = "TitleTextBlockStyle",
                    .h_align = .center,
                })) catch {};
                items.append(arena, closeButton(ctx, .close, "Closes the window and releases all resources.")) catch {};
            },
            .compact => {
                items.append(arena, ctx.text("This window is set to CompactOverlay (Picture-in-Picture) mode.").styled(.{
                    .h_align = .center,
                    .text_wrapping = .wrap,
                })) catch {};
            },
        }
        return ctx.vstack(spacing, items.items).styled(.{ .h_align = .center, .v_align = .center });
    }
};

pub const Host = zw.runtime.window_component.WindowComponent(Spec);

var hosts: [7]?*Host = .{ null, null, null, null, null, null, null };

const CloseCtx = struct {
    index: usize,
    window: *win.Window,
    host: *Host,
};

fn destroyLater(raw: *anyopaque) callconv(.c) void {
    const c: *CloseCtx = @ptrCast(@alignCast(raw));
    c.host.destroy();
    c.window.deinit();
    a.destroy(c.window);
    a.destroy(c);
}

fn onClosed(raw: *anyopaque) callconv(.c) void {
    const c: *CloseCtx = @ptrCast(@alignCast(raw));
    // Free the slot immediately so a reopen can mount a fresh host, but defer
    // the actual teardown: an in-app Close fires Closed from inside the
    // component's message drain, which would otherwise be freed mid-unwind.
    if (c.index < hosts.len) hosts[c.index] = null;
    const dispatcher = Dispatcher.current(a) catch return;
    _ = dispatcher.enqueue(raw, destroyLater);
}

/// Mounts the declarative content and activates the window.
pub fn mount(window: *win.Window, kind: Kind) void {
    const index: usize = @intFromEnum(kind);
    if (hosts[index] != null) return;
    const dispatcher = Dispatcher.current(a) catch return;
    const host = Host.mount(a, window, .{ .window = window, .kind = kind }, .{
        .dispatcher = dispatcher,
        .install_environment_bridges = true,
    }) catch |e| {
        log.err("app-window-content: mount failed: {s}\n", .{@errorName(e)});
        return;
    };
    const close_ctx = a.create(CloseCtx) catch {
        host.destroy();
        return;
    };
    close_ctx.* = .{ .index = index, .window = window, .host = host };
    window.addClosed(a, close_ctx, onClosed) catch {
        a.destroy(close_ctx);
    };
    hosts[index] = host;
}
