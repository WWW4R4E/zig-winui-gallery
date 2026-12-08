const std = @import("std");

const zw = @import("zig_winui_reactor");
const RefSlot = zw.ui.ir.RefSlot;

const model = @import("../model.zig");
const View = model.View;
const Style = model.Style;
const Theme = model.Theme;
const nav_data = @import("../nav_data.zig");
pub const Props = @import("../page_components.zig").Props;
const rich_inline = @import("../rich_inline.zig");
const rich = @import("../SampleSupport/gallery_1to1_rich.zig");
const home = @import("home.zig");

pub const State = struct {
    send: *const fn (model.Msg) void,
    filter: model.read.Text = .{},
};

pub const Msg = union(enum) {
    filter_changed: model.read.Text,
    root: model.Msg,
};

fn wrap(m: model.Msg) Msg {
    return .{ .root = m };
}

pub fn create(p: Props, _: *anyopaque) !State {
    return .{ .send = p.send };
}

pub fn update(st: *State, m: Msg, _: *anyopaque) void {
    switch (m) {
        .filter_changed => |f| st.filter = f,
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

fn filterChanged(snap: model.read.NavSelectionSnapshot) Msg {
    return .{ .filter_changed = snap.selected_tag };
}

const Filter = struct {
    name: []const u8,
    count: usize,
    items: []const nav_data.Item,
};

const tips_paragraphs = [_]rich_inline.ParagraphSpec{
    .{ .runs = &.{.{ .text = "• Search by sample name, for example, Button." }} },
    .{ .runs = &.{.{ .text = "• Search by concept, for example, Data binding." }} },
    .{ .runs = &.{.{ .text = "• Search by keyword, for example, Animation." }} },
};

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

fn matchesQuery(it: nav_data.Item, query: []const u8) bool {
    var tokens = std.mem.tokenizeAny(u8, query, " ");
    while (tokens.next()) |token| {
        if (!containsIgnoreCase(it.label, token) and !containsIgnoreCase(it.subtitle, token))
            return false;
    }
    return true;
}

fn buildFilters(ctx: anytype, query: []const u8) []const Filter {
    const a = ctx.arena.allocator();
    var filters = std.ArrayListUnmanaged(Filter).empty;
    var all = std.ArrayListUnmanaged(nav_data.Item).empty;
    const d = nav_data.data();
    const groups = [_]struct { list: []const nav_data.Group }{ .{ .list = d.special }, .{ .list = d.normal } };
    for (groups) |g| {
        for (g.list) |group| {
            var matching = std.ArrayListUnmanaged(nav_data.Item).empty;
            for (group.items) |it| {
                if (matchesQuery(it, query)) matching.append(a, it) catch {};
            }
            if (matching.items.len != 0) {
                all.appendSlice(a, matching.items) catch {};
                filters.append(a, .{
                    .name = group.label,
                    .count = matching.items.len,
                    .items = matching.items,
                }) catch {};
            }
        }
    }
    if (filters.items.len == 0) return &.{};
    var out = a.alloc(Filter, filters.items.len + 1) catch return &.{};
    out[0] = .{ .name = "All", .count = all.items.len, .items = all.items };
    @memcpy(out[1..], filters.items);
    return out;
}

fn searchTipsInfoBar(ctx: anytype) View {
    const tips_slot = ctx.useRef(?*RefSlot, "sr-tips-text-slot", null);
    if (tips_slot.value == null) tips_slot.value = ctx.elementRef();
    const tips = rich.blockWithRef(ctx, "sr-tips-text", &tips_paragraphs, 14, tips_slot.value.?, .{
        .foreground = .{ .theme = Theme.primary_text },
        .margin = .{ 0, -16, 16, -16 },
    });
    return ctx.infoBarWith("Search tips", "", .{
        .is_open = true,
        .is_closable = false,
        .content = tips,
        .icon_source = ctx.fontIconSource(.{ .glyph = "\u{EA80}" }),
    }).styled(.{
        .max_width = 500,
        .foreground = .{ .theme = Theme.accent_text },
    });
}

fn noResultsPanel(ctx: anytype, query: []const u8) View {
    const image = ctx.image("").styled(.{
        .image_source_ref = Theme.ref("NoResultsImage"),
        .height = 160,
        .h_align = .center,
    });
    const title = ctx.text(ctx.fmt("No results found for \"{s}\"", .{query})).styled(.{
        .apply_style = "TitleTextBlockStyle",
        .font_size = 28,
        .h_align = .center,
    });
    const hint = ctx.text("Try a different search term or browse the samples below.").styled(.{
        .apply_style = "BodyTextBlockStyle",
        .h_align = .center,
        .text_wrapping = .wrap,
        .max_width = 500,
    });
    const label = ctx.hstack(8, &.{
        ctx.fontIcon(.{ .glyph = "\u{F0E2}", .font_size = 14 }).styled(.{ .v_align = .center }),
        ctx.text("View all samples").styled(.{ .v_align = .center }),
    });
    const all_route = nav_data.indexOfTag("all") orelse 0;
    const button = ctx.buttonWith(label, wrap(.{ .navigate = all_route })).styled(.{
        .apply_style = "AccentButtonStyle",
        .h_align = .center,
        .margin = .{ 0, 12, 0, 0 },
        .padding = .{ 15, 9, 15, 10 },
        .corner_radius = .{ 20, 20, 20, 20 },
    });
    return ctx.vstack(12, &.{ image, title, hint, searchTipsInfoBar(ctx), button }).styled(.{
        .v_align = .center,
    });
}

fn resultsView(ctx: anytype, s: *const model.State, st: *const State, filters: []const Filter) View {
    const a = ctx.arena.allocator();
    var items = a.alloc(View.NavItem, filters.len) catch return ctx.vstack(0, &.{});
    var selected: usize = 0;
    for (filters, 0..) |f, i| {
        const desc = ctx.fmt("{s} ({d})", .{ f.name, f.count });
        items[i] = .{ .label = desc, .tag = f.name };
        if (std.mem.eql(u8, f.name, st.filter.slice())) selected = i;
    }

    const src = filters[selected].items;
    const tags = a.alloc([]const u8, src.len) catch return ctx.text("");
    for (src, 0..) |it, i| tags[i] = it.tag;
    const grid = home.sampleGridViewAs(Msg, ctx, s, tags, "search-results-grid").styled(.{
        .padding = .{ 36, 24, 36, 36 },
    });

    return ctx.navigationView("sr-results-nav", .{
        .items = items,
        .selected = @intCast(selected),
        .is_back_button_visible = .collapsed,
        .is_settings_visible = false,
        .is_tab_stop = false,
        .pane_display_mode = .top,
        .content = grid,
        .on_selection_changed = ctx.navSelectionChanged("sr-filter", filterChanged),
    }).styled(.{});
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const s = p.g;
    const query = s.search_query.slice();
    const filters = buildFilters(ctx, query);
    const body: View = if (filters.len == 0)
        noResultsPanel(ctx, query)
    else
        resultsView(ctx, s, st, filters);
    return ctx.gridTemplate("*", "*", &.{
        body.at(0, null),
    }).styled(.{
        .background = .{ .theme = Theme.ref("HomePageBackgroundBrush") },
        .h_align = .stretch,
        .v_align = .stretch,
    });
}
