const std = @import("std");

const zw = @import("zig_winui_reactor");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
const read = model.read;
const nav_data = @import("../../nav_data.zig");
pub const Props = @import("../../page_components.zig").Props;

pub const State = struct {
    send: *const fn (model.Msg) void,
    query: read.Text = .{},
    search_query: read.Text = .{},
    suggestion: []const u8 = "",
    selected_control: []const u8 = "",
};

pub const Msg = union(enum) {
    query_changed: read.Text,
    search_query_changed: read.Text,
    suggestion_chosen: read.Text,
    control_selected: read.Text,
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
        .query_changed => |t| st.query = t,
        .search_query_changed => |t| st.search_query = t,
        .suggestion_chosen => |t| {
            st.suggestion = std.heap.page_allocator.dupe(u8, t.slice()) catch "";
        },
        .control_selected => |t| {
            const sel = t.slice();
            st.selected_control = std.heap.page_allocator.dupe(u8, sel) catch "";
            st.search_query = t;
        },
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

const cats = [_][]const u8{
    "Abyssinian",            "Aegean",               "American Bobtail",  "American Curl",      "American Shorthair",
    "Bengal",                "Birman",               "Bombay",            "British Shorthair",  "Burmese",
    "Cornish Rex",           "Devon Rex",            "Doberman Pinscher", "Exotic Shorthair",   "Himalayan",
    "Maine Coon",            "Norwegian Forest Cat", "Ocicat",            "Oriental Shorthair", "Persian (modern)",
    "Persian (traditional)", "Ragdoll",              "Russian Blue",      "Siamese",            "Siberian",
    "Sphynx",                "Tonkinese",            "York Chocolate",
};
const controls = [_][]const u8{
    "AutoSuggestBox", "Button",    "CalendarView", "CheckBox",    "ComboBox",     "DatePicker",
    "GridView",       "ListView",  "NumberBox",    "PasswordBox", "RichEditBox",  "RichTextBlock",
    "Slider",         "TextBlock", "TextBox",      "TimePicker",  "ToggleSwitch", "TreeView",
};

const source_basic = @embedFile("AutoSuggestBoxBasic.txt");
const source_search = @embedFile("AutoSuggestBoxSearch.txt");

fn containsIgnoreCase(haystack: []const u8, needle: []const u8) bool {
    return std.ascii.findIgnoreCasePos(haystack, 0, needle) != null;
}
fn filterCats(a: std.mem.Allocator, query: []const u8) []const []const u8 {
    var out = std.array_list.Managed([]const u8).init(a);
    if (query.len == 0) return &.{};
    for (cats) |c| {
        if (containsIgnoreCase(c, query)) out.append(c) catch {};
    }
    return out.items;
}
fn filterControls(a: std.mem.Allocator, query: []const u8) []const []const u8 {
    var out = std.array_list.Managed([]const u8).init(a);
    if (query.len == 0) return &.{};
    for (controls) |c| {
        if (containsIgnoreCase(c, query)) out.append(c) catch {};
    }
    return out.items;
}

fn makeQuery(text: []const u8) Msg {
    return .{ .query_changed = read.Text.fromSlice(text) };
}
fn makeSearchQuery(text: []const u8) Msg {
    return .{ .search_query_changed = read.Text.fromSlice(text) };
}

fn chosenBasic(_: model.PayloadSink, _: ?*anyopaque, args: ?*anyopaque) Msg {
    return .{ .suggestion_chosen = model.read.selectedItemTextOf(args) };
}

fn chosenSearch(_: model.PayloadSink, _: ?*anyopaque, args: ?*anyopaque) Msg {
    return .{ .control_selected = model.read.selectedItemTextOf(args) };
}

fn submittedSearch(_: model.PayloadSink, _: ?*anyopaque, args: ?*anyopaque) Msg {
    const q = model.read.queryTextOf(args);
    const text = q.slice();
    for (controls) |c| {
        if (text.len != 0 and containsIgnoreCase(c, text))
            return .{ .control_selected = model.read.Text.fromSlice(c) };
    }
    return .{ .control_selected = .{} };
}

fn controlInfo(title: []const u8) ?nav_data.Item {
    const d = nav_data.data();
    for (d.special) |g| {
        for (g.items) |it| if (std.ascii.eqlIgnoreCase(it.label, title)) return it;
    }
    for (d.normal) |g| {
        for (g.items) |it| if (std.ascii.eqlIgnoreCase(it.label, title)) return it;
    }
    return null;
}

fn detailsPanel(ctx: anytype, s: *const model.State, title: []const u8) View {
    const visible = title.len != 0;
    const item = controlInfo(if (visible) title else "AutoSuggestBox");
    const image_name = if (item) |it| (if (it.image.len != 0) it.image else "Placeholder") else "Placeholder";
    const subtitle = if (item) |it| it.subtitle else "";

    const img = ctx.image(ctx.fmt("{s}ControlImages/{s}", .{ s.assets_base, image_name })).styled(.{
        .height = 75,
        .image_stretch = .uniform,
        .margin = .{ 0, 0, 0, 0 },
    }).named("ControlImage");
    const heading = ctx.text(if (visible) title else "").styled(.{
        .apply_style = "BaseTextBlockStyle",
        .margin = .{ 8, 0, 0, 0 },
    }).named("ControlTitle").rightOf("ControlImage");
    const sub = ctx.text(subtitle).styled(.{
        .margin = .{ 8, 0, 0, 0 },
        .text_wrapping = .wrap_whole_words,
    }).named("ControlSubtitle").rightOf("ControlImage").below("ControlTitle");
    const kids = [_]View{ img, heading, sub };
    return ctx.relativePanel(&kids, .{}).styled(.{
        .margin = .{ 0, 8, 0, 0 },
        .h_align = .left,
        .visibility = if (visible) .visible else .collapsed,
    });
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();
    const s = p.g;
    const q1 = st.query.slice();
    const q2 = st.search_query.slice();

    const box1 = ctx.autoSuggestBox(.{
        .text = st.query.slice(),
        .suggestions = filterCats(a, q1),
        .on_text_changed = ctx.textChanged("asb-query", makeQuery),
        .on_suggestion_chosen = ctx.payloadArgsClick("asb-chosen-basic", chosenBasic),
        .query_icon_glyph = null,
    }).styled(.{ .width = 300, .h_align = .left });
    const out1 = ctx.text(st.suggestion).styled(.{
        .apply_style = "OutputTextBlockStyle",
        .font_family = "Global User Interface",
    });
    const row1 = ctx.hstack(8, &.{ box1, out1 });

    const box2 = ctx.autoSuggestBox(.{
        .text = st.search_query.slice(),
        .placeholder_text = "Type a control name",
        .suggestions = filterControls(a, q2),
        .on_text_changed = ctx.textChanged("asb-search", makeSearchQuery),
        .on_suggestion_chosen = ctx.payloadArgsClick("asb-chosen-search", chosenSearch),
        .on_query_submitted = ctx.payloadArgsClick("asb-submitted-search", submittedSearch),
        .query_icon_glyph = "\u{E721}",
    }).styled(.{ .width = 300, .h_align = .left });
    const rows = a.alloc(model.GridLength, 2) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    rows[0] = .auto;
    rows[1] = .auto;
    const search_grid_kids = a.alloc(View, 2) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    search_grid_kids[0] = box2.at(0, 0);
    search_grid_kids[1] = detailsPanel(ctx, s, st.selected_control).at(1, 0);
    const search_example = ctx.grid(rows, &.{}, search_grid_kids);

    const cards = a.alloc(View, 2) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = "A basic autosuggest box.",
        .example = row1,
        .source = source_basic,
        .source_open = s.source_open,
    }, wrap);
    cards[1] = ce.renderAs(Msg, ctx, .{
        .header = "An AutoSuggestBox that provides a SearchBox experience",
        .example = search_example,
        .source = source_search,
        .source_open = s.source_open,
    }, wrap);
    return model.pageAs(Msg, ctx, s, "AutoSuggestBox", "A text control that makes suggestions to users as they type. The app is notified when text has been changed by the user and is responsible for providing relevant suggestions for this control to display.", cards, wrap);
}
