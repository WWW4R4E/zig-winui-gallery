const std = @import("std");
const json_text = @import("build_options").control_info_data;

pub const Item = struct {
    label: []const u8,
    tag: []const u8,
    experimental: bool,
    subtitle: []const u8,
    description: []const u8,
    image: []const u8,
    unique_id: []const u8,
    api_namespace: []const u8,
    base_classes: []const []const u8,
    source_path: []const u8,
    docs: []const DocLink,
};

pub const DocLink = struct {
    title: []const u8,
    uri: []const u8,
};

pub const Group = struct {
    label: []const u8,
    items: []const Item,
    icon_glyph: ?i32,
};

const fundamentals_glyph: i32 = 0xE8F1;
const accessibility_glyph: i32 = 0xE790;

pub const NavData = struct {
    page_tags: []const []const u8,
    special: []const Group,
    normal: []const Group,
};

var cached: ?*const NavData = null;

pub fn data() *const NavData {
    if (cached) |c| return c;
    const a = std.heap.page_allocator;

    const parsed = std.json.parseFromSliceLeaky(NavJson, a, json_text, .{
        .ignore_unknown_fields = true,
    }) catch |e| std.debug.panic("nav_data: parse ControlInfoData.json failed: {s}", .{@errorName(e)});

    var special = std.ArrayListUnmanaged(Group).empty;
    var normal = std.ArrayListUnmanaged(Group).empty;
    for (parsed.Groups) |g| {
        const items = buildItems(a, g.Items);
        const glyph: ?i32 = if (g.IconGlyph) |s| glyphOf(s) else null;
        const group = Group{
            .label = g.Title,
            .items = items,
            .icon_glyph = if (glyph) |v| v else if (std.mem.eql(u8, g.Title, "Fundamentals"))
                fundamentals_glyph
            else if (std.mem.eql(u8, g.Title, "Accessibility"))
                accessibility_glyph
            else
                null,
        };
        if (g.IsSpecialSection) {
            special.append(a, group) catch oom();
        } else {
            normal.append(a, group) catch oom();
        }
    }
    std.mem.sort(Group, normal.items, {}, struct {
        fn less(_: void, x: Group, y: Group) bool {
            return std.mem.order(u8, x.label, y.label) == .lt;
        }
    }.less);

    var tags = std.ArrayListUnmanaged([]const u8).empty;
    tags.append(a, "home") catch oom();
    for (special.items) |g| {
        for (g.items) |it| tags.append(a, it.tag) catch oom();
    }
    tags.append(a, "all") catch oom();
    tags.append(a, "search_results") catch oom();
    for (normal.items) |g| {
        for (g.items) |it| tags.append(a, it.tag) catch oom();
    }
    tags.append(a, "settings") catch oom();
    for (special.items) |g| tags.append(a, groupTag(a, g.label)) catch oom();
    for (normal.items) |g| tags.append(a, groupTag(a, g.label)) catch oom();

    const out = a.create(NavData) catch oom();
    out.* = .{
        .page_tags = tags.items,
        .special = special.items,
        .normal = normal.items,
    };
    cached = out;
    return out;
}

pub fn indexOfTag(tag: []const u8) ?u8 {
    for (data().page_tags, 0..) |t, i| {
        if (std.mem.eql(u8, t, tag)) return @intCast(i);
    }
    return null;
}

fn buildItems(a: std.mem.Allocator, items: []const NavJson.GroupJson.ItemJson) []Item {
    const out = a.alloc(Item, items.len) catch oom();
    for (items, 0..) |ji, i| {
        out[i] = .{
            .label = ji.Title,
            .tag = toSnake(a, ji.UniqueId),
            .experimental = ji.IsExperimental,
            .subtitle = ji.Subtitle orelse "",
            .description = ji.Description orelse "",
            .image = if (ji.ImagePath) |p| std.fs.path.basename(p) else "",
            .unique_id = ji.UniqueId,
            .api_namespace = ji.ApiNamespace orelse "",
            .base_classes = ji.BaseClasses orelse &.{},
            .source_path = ji.SourcePath orelse "",
            .docs = buildDocs(a, ji.Docs),
        };
    }
    return out;
}

fn buildDocs(a: std.mem.Allocator, docs: ?[]const NavJson.GroupJson.ItemJson.DocJson) []const DocLink {
    const src = docs orelse return &.{};
    const out = a.alloc(DocLink, src.len) catch oom();
    for (src, 0..) |d, i| out[i] = .{ .title = d.Title, .uri = d.Uri };
    return out;
}

pub fn itemByTag(tag: []const u8) ?Item {
    const d = data();
    for (d.special) |g| for (g.items) |it| if (std.mem.eql(u8, it.tag, tag)) return it;
    for (d.normal) |g| for (g.items) |it| if (std.mem.eql(u8, it.tag, tag)) return it;
    return null;
}

pub fn groupTag(a: std.mem.Allocator, label: []const u8) []const u8 {
    var buf = std.ArrayListUnmanaged(u8).empty;
    for (label) |c| {
        if (std.ascii.isAlphanumeric(c)) {
            buf.append(a, std.ascii.toLower(c)) catch oom();
        } else if (c == ' ' and buf.items.len != 0) {
            buf.append(a, '-') catch oom();
        }
    }
    while (buf.items.len != 0 and buf.items[buf.items.len - 1] == '-') {
        buf.items.len -= 1;
    }
    const prefix = "grp-";
    const out = a.alloc(u8, prefix.len + buf.items.len) catch oom();
    @memcpy(out[0..prefix.len], prefix);
    @memcpy(out[prefix.len..], buf.items);
    return out;
}

pub fn groupByTag(a: std.mem.Allocator, tag: []const u8) ?Group {
    const d = data();
    for (d.special) |g| {
        if (std.mem.eql(u8, groupTag(a, g.label), tag)) return g;
    }
    for (d.normal) |g| {
        if (std.mem.eql(u8, groupTag(a, g.label), tag)) return g;
    }
    return null;
}

fn glyphOf(s: []const u8) ?i32 {
    const cps = std.unicode.utf8CountCodepoints(s) catch return null;
    if (cps != 1 or s.len == 0) return null;
    const cp = std.unicode.utf8Decode(s) catch return null;
    if (cp > std.math.maxInt(i32)) return null;
    return @intCast(cp);
}

fn toSnake(a: std.mem.Allocator, pascal: []const u8) []const u8 {
    var buf = std.ArrayListUnmanaged(u8).empty;
    for (pascal, 0..) |c, i| {
        if (std.ascii.isUpper(c)) {
            if (i != 0 and !std.ascii.isUpper(pascal[i - 1])) buf.append(a, '_') catch oom();
            buf.append(a, std.ascii.toLower(c)) catch oom();
        } else if (std.ascii.isDigit(c)) {
            if (i != 0 and std.ascii.isAlphabetic(pascal[i - 1])) buf.append(a, '_') catch oom();
            buf.append(a, c) catch oom();
        } else {
            buf.append(a, c) catch oom();
        }
    }
    return buf.items;
}

fn oom() noreturn {
    std.debug.panic("nav_data: out of memory", .{});
}

const NavJson = struct {
    Groups: []const GroupJson,
    const GroupJson = struct {
        UniqueId: []const u8,
        Title: []const u8,
        IsSpecialSection: bool = false,
        IconGlyph: ?[]const u8 = null,
        Items: []const ItemJson,
        const ItemJson = struct {
            UniqueId: []const u8,
            Title: []const u8,
            IsExperimental: bool = false,
            Subtitle: ?[]const u8 = null,
            Description: ?[]const u8 = null,
            ImagePath: ?[]const u8 = null,
            ApiNamespace: ?[]const u8 = null,
            BaseClasses: ?[]const []const u8 = null,
            SourcePath: ?[]const u8 = null,
            Docs: ?[]const DocJson = null,
            const DocJson = struct { Title: []const u8, Uri: []const u8 };
        };
    };
};
