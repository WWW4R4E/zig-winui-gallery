const std = @import("std");

const catalog = @import("catalog.zig");
const model = @import("model.zig");
const View = model.View;

fn containsIgnoreCase(haystack: []const u8, needle: []const u8) bool {
    if (needle.len == 0) return true;
    if (needle.len > haystack.len) return false;
    var i: usize = 0;
    while (i + needle.len <= haystack.len) : (i += 1) {
        var match = true;
        for (needle, 0..) |c, j| {
            if (std.ascii.toLower(haystack[i + j]) != std.ascii.toLower(c)) {
                match = false;
                break;
            }
        }
        if (match) return true;
    }
    return false;
}

fn startsWithIgnoreCase(haystack: []const u8, needle: []const u8) bool {
    if (needle.len > haystack.len) return false;
    for (needle, 0..) |c, i| {
        if (std.ascii.toLower(haystack[i]) != std.ascii.toLower(c)) return false;
    }
    return true;
}

fn suggestionLessThan(query: []const u8, a: []const u8, b: []const u8) bool {
    const a_starts = startsWithIgnoreCase(a, query);
    const b_starts = startsWithIgnoreCase(b, query);
    if (a_starts != b_starts) return a_starts;
    return std.ascii.lessThanIgnoreCase(a, b);
}

fn matchesEveryToken(label: []const u8, tag: []const u8, query: []const u8) bool {
    var it = std.mem.tokenizeAny(u8, query, " ");
    while (it.next()) |token| {
        if (!containsIgnoreCase(label, token) and !containsIgnoreCase(tag, token)) return false;
    }
    return true;
}

fn titleSearchSubmitted(_: model.PayloadSink, _: ?*anyopaque, args: ?*anyopaque) model.Msg {
    const q = model.read.queryTextOf(args);
    const text = q.slice();
    for (catalog.pages()) |p| {
        if (text.len != 0 and std.ascii.eqlIgnoreCase(p.label, text))
            return .{ .navigate = catalog.pageIndex(p.tag) };
    }
    if (text.len != 0) return .{ .search_results = q };
    return .{ .title_search_changed = q };
}

fn onCtrlF(snap: model.read.AcceleratorSnapshot) model.Msg {
    return .{ .title_search_focus = snap };
}

fn navItemInvoked(_: model.PayloadSink, _: ?*anyopaque, args: ?*anyopaque) model.Msg {
    const tag = model.read.navInvokedTagOf(args).slice();
    if (model.routeFromTag(tag)) |route| return .{ .navigate = route };
    return .nav_noop;
}

pub fn render(s: *const model.State, ctx: *model.VCtx, page_view: View) View {
    const content = page_view;
    const search_ref = ctx.useRef(?*model.RefSlot, "shell-search-ref", null);
    if (search_ref.value == null) search_ref.value = ctx.elementRef();
    const focus_seen = ctx.useRef(u64, "shell-search-focus-gen", 0);
    if (focus_seen.value != s.title_search_focus_gen) {
        focus_seen.value = s.title_search_focus_gen;
        ctx.focus(search_ref.value.?, .programmatic);
    }
    const nav = ctx.navigationView("shell-nav", .{
        .items = catalog.navItems(ctx),
        .is_settings_visible = true,
        .content = content,
        .selected = catalog.selectedIndex(s.nav.current()),
        .on_item_invoked = ctx.payloadArgsClick("nav-item-invoked", navItemInvoked),
        .is_back_button_visible = .collapsed,
        .navigation = s.nav.chrome(),
        .is_pane_toggle_button_visible = false,
    }).styled(.{});

    const all_pages = catalog.pages();
    const query = s.title_search.slice();
    var matches = std.ArrayListUnmanaged([]const u8).empty;
    for (all_pages) |p| {
        if (std.mem.eql(u8, p.tag, "search_results")) continue;
        if (matchesEveryToken(p.label, p.tag, query)) {
            matches.append(ctx.arena.allocator(), p.label) catch {};
        }
    }
    std.mem.sort([]const u8, matches.items, query, suggestionLessThan);
    const suggestions: []const []const u8 = if (matches.items.len == 0)
        &.{"No results found"}
    else
        matches.items;
    var search_view = ctx.autoSuggestBox(.{
        .text = query,
        .placeholder_text = "Search controls and samples...",
        .query_icon_glyph = "\u{E721}",
        .keyboard_accelerator_placement_mode = .hidden,
        .suggestions = ctx.listStr(suggestions),
        .on_text_changed = ctx.textChanged("title-search", model.makeTitleSearch),
        .on_query_submitted = ctx.payloadArgsClick("title-search-submit", titleSearchSubmitted),
    }).styled(.{ .max_width = 580, .h_align = .stretch, .v_align = .center });
    search_view = ctx.withKeyboardAccelerators(search_view, &.{model.VCtx.accelerator(70, 1)});
    const ctrl_f_invoked = ctx.keyboardAcceleratorInvokedPayload("ctrl-f", onCtrlF);
    var search_events = std.ArrayListUnmanaged(model.View.GeneratedEvent).empty;
    switch (search_view) {
        .generated => |g| search_events.appendSlice(ctx.arena.allocator(), g.events) catch {},
        else => {},
    }
    search_events.appendSlice(ctx.arena.allocator(), &ctrl_f_invoked) catch {};
    search_view = ctx.withEvents(search_view, search_events.items);
    const search = ctx.ref(search_view, search_ref.value.?);
    const title_bar = ctx.titleBar("shell-titlebar", .{
        .title = "WinUI Gallery",
        .subtitle = "zig",
        .navigation = s.nav.chrome(),
        .height_option = .tall,
        .pane_toggle_visible = true,
        .icon_uri = s.icon_uri,
        .content = search,
    });
    const root = ctx.gridTemplate("auto *", "*", &.{
        title_bar.at(0, null),
        nav.at(1, null),
    }).styled(.{ .min_width = 640, .min_height = 500 });
    return root;
}
