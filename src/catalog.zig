const std = @import("std");

const zw = @import("zig_winui_reactor");
const Symbol = zw.generated.Symbol;
const CellPayload = zw.ui.view.CellPayload;

const model = @import("model.zig");
const View = model.View;
const NavItem = View.NavItem;
const nav_data = @import("nav_data.zig");

pub const Page = struct {
    tag: []const u8,
    label: []const u8,
};

fn labelOf(tag: []const u8) []const u8 {
    if (std.mem.startsWith(u8, tag, "grp-")) {
        if (nav_data.groupByTag(std.heap.page_allocator, tag)) |g| return g.label;
        return tag;
    }
    if (std.mem.eql(u8, tag, "home")) return "Home";
    if (std.mem.eql(u8, tag, "all")) return "All";
    if (std.mem.eql(u8, tag, "settings")) return "Settings";
    const d = nav_data.data();
    for (d.special) |g| {
        for (g.items) |it| {
            if (std.mem.eql(u8, it.tag, tag)) return it.label;
        }
    }
    for (d.normal) |g| {
        for (g.items) |it| {
            if (std.mem.eql(u8, it.tag, tag)) return it.label;
        }
    }
    return tag;
}

var cached_pages: ?[]const Page = null;
pub fn pages() []const Page {
    if (cached_pages) |p| return p;
    const a = std.heap.page_allocator;
    const tags = nav_data.data().page_tags;
    const out = a.alloc(Page, tags.len) catch oom();
    for (tags, 0..) |tag, i| {
        out[i] = .{ .tag = tag, .label = labelOf(tag) };
    }
    cached_pages = out;
    return out;
}

pub fn pageIndex(tag: []const u8) u8 {
    const all = pages();
    for (all, 0..) |p, i| {
        if (std.mem.eql(u8, p.tag, tag)) return @intCast(i);
    }
    return pageIndex("all");
}

fn oom() noreturn {
    std.debug.panic("catalog: out of memory", .{});
}

const NavCellCtx = struct {
    experimental: bool,
};

fn navItemCellPlain(_: *anyopaque, _: i32, text: []const u8, arena: std.mem.Allocator) anyerror!View {
    return zw.ui.factories.text(try arena.dupe(u8, text));
}

fn navItemCell(
    app: *anyopaque,
    _: i32,
    text: []const u8,
    arena: std.mem.Allocator,
    vctx: *anyopaque,
    _: CellPayload,
) anyerror!View {
    const c: *const NavCellCtx = @ptrCast(@alignCast(app));
    const ctx: *zw.ui.component.ViewCtx(void) = @ptrCast(@alignCast(vctx));
    const label = ctx.text(text).styled(.{
        .font_size = 14,
        .v_align = .center,
        .text_trimming = .character_ellipsis,
    });
    var kids = std.array_list.Managed(View).init(arena);
    kids.append(label.at(0, 0)) catch {};
    if (c.experimental) {
        kids.append(ctx.border(ctx.text("Experimental").styled(.{
            .apply_style = "CaptionTextBlockStyle",
            .foreground = .{ .theme = model.Theme.ref("SystemFillColorCautionBrush") },
        }), .{}).styled(.{
            .padding = .{ 6, 2, 6, 2 },
            .background = .{ .theme = model.Theme.ref("SystemFillColorCautionBackgroundBrush") },
            .corner_radius = .{ 4, 4, 4, 4 },
            .v_align = .center,
        }).at(0, 1)) catch {};
    }
    var grid = ctx.gridTemplate("*", "* auto", kids.items);
    grid.grid.column_spacing = 8;
    return grid.styled(.{ .h_align = .stretch, .v_align = .center });
}

fn navContent(a: std.mem.Allocator, experimental: bool) zw.ui.ir.CellBuildRef {
    const c = a.create(NavCellCtx) catch oom();
    c.* = .{ .experimental = experimental };
    return .{ .build = navItemCellPlain, .build_ex = navItemCell, .ctx = c, .ex = true };
}

fn specialGroupGlyph(label: []const u8) ?zw.ui.ir.NavIcon {
    if (std.mem.eql(u8, label, "Fundamentals")) return 0xE8F1;
    if (std.mem.eql(u8, label, "Design")) return 0xEB3C;
    if (std.mem.eql(u8, label, "Accessibility")) return 0xE776;
    return null;
}

fn leafIcon(tag: []const u8) zw.ui.ir.NavIcon {
    const known = [_]struct { t: []const u8, i: zw.ui.ir.NavIcon }{
        .{ .t = "home", .i = Symbol.Home },
        .{ .t = "all", .i = 0xE8A9 },
        .{ .t = "settings", .i = Symbol.Setting },
        .{ .t = "color", .i = 0xE790 },
        .{ .t = "geometry", .i = 0xE743 },
        .{ .t = "iconography", .i = 0xED58 },
        .{ .t = "spacing", .i = 0xE8B3 },
        .{ .t = "typography", .i = 0xE8D2 },
    };
    for (&known) |k| {
        if (std.mem.eql(u8, k.t, tag)) return k.i;
    }
    return 0;
}
fn navTagForGroup(a: std.mem.Allocator, label: []const u8) []const u8 {
    return nav_data.groupTag(a, label);
}

var cached_nav: ?[]const NavItem = null;
fn buildTree() []const NavItem {
    const a = std.heap.page_allocator;
    const d = nav_data.data();

    const leaf = struct {
        fn f(alloc: std.mem.Allocator, tag: []const u8, label: []const u8) NavItem {
            _ = alloc;
            return .{
                .label = label,
                .tag = tag,
                .icon = leafIcon(tag),
                .children = &.{},
            };
        }
    }.f;

    const mkGroup = struct {
        fn f(alloc: std.mem.Allocator, g: nav_data.Group, selects: bool, with_content: bool) NavItem {
            const items = alloc.alloc(NavItem, g.items.len) catch oom();
            for (g.items, 0..) |it, i| {
                items[i] = .{
                    .label = it.label,
                    .tag = it.tag,
                    .icon = leafIcon(it.tag),
                    .automation_name = if (it.experimental) std.fmt.allocPrint(alloc, "{s}, Experimental", .{it.label}) catch it.label else "",
                    .content = if (with_content) navContent(alloc, it.experimental) else null,
                    .children = &.{},
                };
            }
            var children = items;
            if (std.mem.eql(u8, g.label, "Accessibility")) {
                const official = [_]struct { tag: []const u8, label: []const u8 }{
                    .{ .tag = "accessibility_screen_reader", .label = "Screen reader support" },
                    .{ .tag = "accessibility_keyboard", .label = "Keyboard support" },
                    .{ .tag = "accessibility_color_contrast", .label = "Color contrast" },
                };
                const reordered = alloc.alloc(NavItem, items.len) catch oom();

                for (items, 0..) |it, i| reordered[i] = it;
                for (official, 0..) |o, k| {
                    for (reordered) |*it| {
                        if (std.mem.eql(u8, it.tag, o.tag)) {
                            it.label = o.label;
                            if (it != &reordered[k]) {
                                const tmp = reordered[k];
                                reordered[k] = it.*;
                                it.* = tmp;
                            }
                            break;
                        }
                    }
                }
                children = reordered;
            }
            return .{
                .label = g.label,
                .tag = navTagForGroup(alloc, g.label),
                .icon = specialGroupGlyph(g.label) orelse g.icon_glyph orelse 0,
                .selects_on_invoked = selects,
                .children = children,
            };
        }
    }.f;

    var out = std.ArrayListUnmanaged(NavItem).empty;
    out.append(a, leaf(a, "home", "Home")) catch oom();
    for (d.special) |g| out.append(a, mkGroup(a, g, false, false)) catch oom();
    out.append(a, .{
        .label = "Controls",
        .tag = "hdr-controls",
        .is_header = true,
    }) catch oom();
    out.append(a, leaf(a, "all", "All")) catch oom();
    for (d.normal) |g| out.append(a, mkGroup(a, g, true, true)) catch oom();

    const frozen = a.dupe(NavItem, out.items) catch oom();
    cached_nav = frozen;
    return frozen;
}
pub fn navItems(_: *model.VCtx) []const NavItem {
    return cached_nav orelse buildTree();
}
pub fn selectedIndex(nav_page: u8) i32 {
    const all = pages();
    if (nav_page >= all.len) return 0;
    if (std.mem.eql(u8, all[nav_page].tag, "settings"))
        return zw.ui.ir.nav_settings_selected_ordinal;
    const tree = cached_nav orelse buildTree();
    var counter: i32 = 0;
    return dfsOf(tree, all[nav_page].tag, &counter) orelse 0;
}

fn dfsOf(items: []const NavItem, tag: []const u8, counter: *i32) ?i32 {
    for (items) |it| {
        const here = counter.*;
        counter.* += 1;
        if (std.mem.eql(u8, it.tag, tag)) return here;
        if (it.children.len != 0) {
            if (dfsOf(it.children, tag, counter)) |found| return found;
        }
    }
    return null;
}
pub fn makeNav(_: model.PayloadSink, sender: ?*anyopaque) model.Msg {
    const tag = model.read.navTagOf(sender);
    return .{ .navigate = pageIndex(tag.slice()) };
}
