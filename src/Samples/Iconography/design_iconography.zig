const std = @import("std");
const Allocator = std.mem.Allocator;

const zw = @import("zig_winui_reactor");

const copy_button = @import("../../copy_button.zig");
const model = @import("../../model.zig");
const View = model.View;
const Theme = model.Theme;
const Style = model.Style;
const read = model.read;
pub const Props = @import("../../page_components.zig").Props;
const page_shell = @import("../../page_shell.zig");
const sample_code_presenter = @import("../../sample_code_presenter.zig");
const platform_support = @import("../../platform_support.zig");
const icon_data = @import("../../SampleSupport/icon_data.zig");

pub const State = struct {
    send: *const fn (model.Msg) void,
    filter: read.Text = .{},
    selected_index: i32 = -1,
};

pub const Msg = union(enum) {
    filter_changed: read.Text,
    selected_changed: i32,
    icon_copy_glyph: []const u8,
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
        .filter_changed => |t| {
            st.filter = t;
            st.selected_index = 0;
        },
        .selected_changed => |i| st.selected_index = i,
        .icon_copy_glyph => |glyph| {
            platform_support.copyText(glyph) catch |e| {
                zw.log.err("gallery: icon glyph copy failed: {s}\n", .{@errorName(e)});
            };
        },
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

fn filterChanged(text: []const u8) Msg {
    return .{ .filter_changed = read.Text.fromSlice(text) };
}

fn selectedChanged(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .selected_changed = read.itemsViewCurrentIndexOf(sender) orelse -1 };
}

fn iconCell(_: *anyopaque, _: i32, row: []const u8, arena: Allocator) anyerror!View {
    const bar = std.mem.indexOfScalar(u8, row, '|') orelse {
        return .{ .text = .{ .value = try arena.dupe(u8, row) } };
    };
    const glyph = row[0..bar];
    const name = row[bar + 1 ..];

    const gv = zw.ui.view;
    const gp = zw.ui.factories;

    const icon_props = try arena.create([2]gv.GeneratedProp);
    icon_props.* = .{
        .{ .slot = 0, .value = .{ .text = glyph } },
        .{ .slot = 1, .value = .{ .number = 28 } },
    };
    const font_icon = gp.generated(2, zw.ui.generated_controls.Desc.font_icon, icon_props).styled(.{
        .foreground = .{ .theme = Theme.primary_text },
    });
    const font_icon_slot = try arena.create(View);
    font_icon_slot.* = font_icon;
    const viewbox_child = try arena.create([1]gv.GeneratedChild);
    viewbox_child.* = .{.{ .slot = 0, .view = font_icon_slot }};
    const viewbox = gp.generatedWithChildren(0, 1, zw.ui.generated_controls.Desc.viewbox, &.{}, viewbox_child).styled(.{
        .width = 28,
        .height = 28,
        .margin = .{ 0, 0, 0, 16 },
        .h_align = .center,
        .v_align = .center,
    }).at(0, 0);

    const label = gp.text(name).styled(.{
        .apply_style = "CaptionTextBlockStyle",
        .foreground = .{ .theme = Theme.secondary_text },
        .h_align = .center,
        .v_align = .bottom,
        .margin = .{ 8, 0, 8, 8 },
        .text_trimming = .character_ellipsis,
        .max_lines = 1,
    }).at(0, 0);

    const grid_children = try arena.alloc(View, 2);
    grid_children[0] = viewbox;
    grid_children[1] = label;
    return gp.grid(gv.gridTracks("*"), gv.gridTracks("*"), grid_children).styled(.{
        .width = 96,
        .height = 96,
        .background = .{ .theme = Theme.card_background },
        .border_thickness = .{ 1, 1, 1, 1 },
        .border_brush = .{ .theme = gv.Theme.card_stroke },
        .corner_radius = .{ 4, 4, 4, 4 },
        .tool_tip = name,
    });
}

fn iconCellRebind(_: *anyopaque, tree: *View, _: i32, row: []const u8, arena: Allocator) anyerror!void {
    const bar = std.mem.indexOfScalar(u8, row, '|') orelse return error.TemplateShapeMismatch;
    const glyph_owned = try arena.dupe(u8, row[0..bar]);
    const name_owned = try arena.dupe(u8, row[bar + 1 ..]);

    if (tree.* != .grid) return error.TemplateShapeMismatch;
    const kids = @constCast(tree.grid.children);
    if (kids.len < 2) return error.TemplateShapeMismatch;
    const viewbox = &kids[0];
    const label = &kids[1];

    if (viewbox.* != .generated or label.* != .text) return error.TemplateShapeMismatch;
    const vchildren = @constCast(viewbox.generated.children);
    if (vchildren.len == 0) return error.TemplateShapeMismatch;
    const icon_views = @constCast(vchildren[0].views);
    if (icon_views.len < 1) return error.TemplateShapeMismatch;
    const icon = &icon_views[0];

    if (icon.* != .generated) return error.TemplateShapeMismatch;
    const props = @constCast(icon.generated.props);
    if (props.len == 0) return error.TemplateShapeMismatch;
    props[0].value = .{ .text = glyph_owned };
    label.text.value = name_owned;
}

fn tagCell(_: *anyopaque, _: i32, tag: []const u8, arena: Allocator) anyerror!View {
    const gv = zw.ui.view;
    const gp = zw.ui.factories;
    const label = gp.text(tag).styled(.{
        .apply_style = "CaptionTextBlockStyle",
        .foreground = .{ .theme = Theme.secondary_text },
        .v_align = .center,
        .text_trimming = .none,
    });
    const child = try arena.create(View);
    child.* = label;
    const kids = try arena.create([1]gv.GeneratedChild);
    kids.* = .{.{ .slot = 0, .view = child }};
    return gp.generatedWithChildren(0, 1, zw.ui.generated_controls.Desc.border, &.{}, kids).styled(.{
        .h_align = .left,
        .min_height = 24,
        .padding = .{ 8, 2, 8, 2 },
        .background = .{ .theme = Theme.card_background },
        .border_brush = .{ .theme = Theme.card_stroke },
        .border_thickness = .{ 1, 1, 1, 1 },
        .corner_radius = .{ 12, 12, 12, 12 },
    });
}

fn caption(ctx: anytype, text: []const u8, extra: Style) View {
    var st: Style = .{
        .apply_style = "CaptionTextBlockStyle",
        .foreground = .{ .theme = Theme.secondary_text },
    };
    st.margin = extra.margin;
    st.visibility = extra.visibility;
    return ctx.text(text).styled(st);
}

fn codeValue(ctx: anytype, code: []const u8, key: []const u8, sample_type: sample_code_presenter.SampleType) View {
    return sample_code_presenter.presenterAs(Msg, ctx, code, .{
        .vertical_content_alignment = .center,
        .sample_type = sample_type,
        .key = key,
        .root = .{ .margin = .{ 0, 0, 0, 8 } },
    }, wrap);
}

fn glyphToken(a: Allocator, ic: icon_data.Icon) []const u8 {
    var buf: [4]u8 = undefined;
    const ch = ic.characterInto(&buf);
    return std.fmt.allocPrint(a, "{s}|{s}", .{ ch, ic.name }) catch "";
}

var tokens_cache: ?struct { query: []const u8, tokens: []const []const u8 } = null;
var tokens_arena: std.heap.ArenaAllocator = undefined;
var tokens_arena_ready = false;

fn tokensFor(filtered: []const icon_data.Icon, query: []const u8) []const []const u8 {
    if (tokens_cache) |c| {
        if (std.mem.eql(u8, c.query, query)) return c.tokens;
    }
    if (!tokens_arena_ready) {
        tokens_arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
        tokens_arena_ready = true;
    }
    _ = tokens_arena.reset(.retain_capacity);
    tokens_cache = null;
    const ca = tokens_arena.allocator();
    const tokens = ca.alloc([]const u8, filtered.len) catch return &.{};
    for (filtered, 0..) |ic, i| tokens[i] = glyphToken(ca, ic);
    const q = ca.dupe(u8, query) catch "";
    tokens_cache = .{ .query = q, .tokens = tokens };
    return tokens;
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();
    const s = p.g;

    const search = ctx.autoSuggestBox(.{
        .text = st.filter.slice(),
        .placeholder_text = "Search icons by name, code, or tags",
        .query_icon_glyph = "\u{E721}",
        .on_text_changed = ctx.textChanged("icon-search", filterChanged),
    }).styled(.{ .width = 320, .min_width = 304, .h_align = .left, .margin = .{ 0, 16, 0, 0 } });

    const all = icon_data.icons(a) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    const filtered = icon_data.filter(a, all, st.filter.slice()) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);

    const grid_view: View = if (filtered.len == 0)
        ctx.text("No icons found.").styled(model.secondary_style)
    else blk: {
        const tokens = tokensFor(filtered, st.filter.slice());
        break :blk ctx.itemsView(.{
            .items = tokens,
            .selection_mode = .single,
            .layout = "uniform_grid:8:96",
            .item_template = .{ .ctx = @ptrCast(ctx), .build = iconCell, .rebind = iconCellRebind },
            .on_change = ctx.payload("icon-selection", selectedChanged),
        }).styled(.{
            .padding = .{ 16, 16, 16, 16 },
            .min_width = 100,
            .h_align = .stretch,
            .v_align = .stretch,
        });
    };

    const sel_i: usize = if (st.selected_index >= 0 and @as(usize, @intCast(st.selected_index)) < filtered.len)
        @intCast(st.selected_index)
    else
        0;
    const selected: ?icon_data.Icon = if (filtered.len > 0) filtered[sel_i] else null;

    var details_children = std.ArrayListUnmanaged(View).empty;
    if (selected) |ic| {
        var glyph_buf: [4]u8 = undefined;
        const ch = ic.characterInto(&glyph_buf);
        const glyph_view = a.dupe(u8, ch) catch ch;
        const copy_text = std.heap.page_allocator.dupe(u8, ch) catch ch;
        const copy_glyph = ctx.buttonWith(
            ctx.fontIcon(.{ .glyph = glyph_view, .font_size = 48 }).styled(.{ .foreground = .{ .theme = Theme.primary_text } }),
            .{ .icon_copy_glyph = copy_text },
        ).styled(.{
            .margin = .{ 0, 0, 8, 0 },
            .h_align = .left,
            .padding = .{ 8, 8, 8, 8 },
            .background = .{ .theme = Theme.ref("ControlFillColorDefaultBrush") },
            .border_brush = .{ .theme = Theme.ref("ControlStrokeColorDefaultBrush") },
            .border_thickness = .{ 1, 1, 1, 1 },
            .corner_radius = .{ 4, 4, 4, 4 },
            .tool_tip = "Copy glyph",
            .automation_name = "Copy glyph",
        });

        const warning: View = if (ic.is_segoe_fluent_only)
            ctx.hstack(8, &.{
                ctx.fontIcon(.{ .glyph = "\u{E7BA}", .font_size = 12 }).styled(.{ .foreground = .{ .theme = Theme.ref("SystemFillColorCautionBrush") }, .v_align = .center }),
                ctx.text("Only supported in Segoe Fluent Icons").styled(.{
                    .font_size = 12,
                    .text_wrapping = .wrap,
                    .foreground = .{ .theme = Theme.ref("SystemFillColorCautionBrush") },
                    .v_align = .center,
                }),
            }).styled(.{
                .margin = .{ 0, 4, 0, 0 },
                .tool_tip = "This icon is only available in Segoe Fluent Icons (the default icon font on Windows 11). On Windows 10, Segoe MDL2 Assets is used by default, so the icon may not appear unless Segoe Fluent Icons is installed.",
            })
        else
            ctx.text("").styled(.{ .visibility = .collapsed });

        const glyph_row = ctx.gridTemplate("auto", "auto *", &.{
            copy_glyph.at(0, 0),
            warning.at(0, 1),
        });
        details_children.append(a, glyph_row.styled(.{ .margin = .{ 0, 0, 0, 24 } })) catch {};

        const text_glyph = ic.textGlyph(a) catch "";
        const code_glyph = ic.codeGlyph(a) catch "";

        const font_xaml = std.fmt.allocPrint(a, "<FontIcon Glyph=\"{s}\" />", .{text_glyph}) catch "";
        const font_csharp = std.fmt.allocPrint(a, "FontIcon icon = new FontIcon();\nicon.Glyph = \"{s}\";", .{code_glyph}) catch "";
        const symbol_name = ic.symbolName();
        const symbol_xaml = if (symbol_name) |n|
            std.fmt.allocPrint(a, "<SymbolIcon Symbol=\"{s}\" />", .{n}) catch ""
        else
            "";
        const symbol_csharp = if (symbol_name) |n|
            std.fmt.allocPrint(a, "SymbolIcon icon = new SymbolIcon();\nicon.Symbol = Symbol.{s};", .{n}) catch ""
        else
            "";
        const symbol_visibility: zw.ui.view.Visibility = if (symbol_name == null) .collapsed else .visible;

        const tags_view: View = if (ic.tags.len == 0)
            ctx.text("No tags available.").styled(model.secondary_style)
        else
            ctx.itemsView(.{
                .items = ic.tags,
                .layout = "lined_flow:4:4",
                .selection_mode = .none,
                .item_template = .{ .ctx = @ptrCast(ctx), .build = tagCell },
            }).styled(.{ .margin = .{ 0, 8, 0, 4 } });

        details_children.append(a, caption(ctx, "Icon name", .{})) catch {};
        details_children.append(a, codeValue(ctx, ic.name, "icon-name", .inline_sample)) catch {};
        details_children.append(a, caption(ctx, "Text glyph", .{})) catch {};
        details_children.append(a, codeValue(ctx, text_glyph, "text-glyph", .inline_sample)) catch {};
        details_children.append(a, caption(ctx, "Code glyph", .{})) catch {};
        details_children.append(a, codeValue(ctx, code_glyph, "code-glyph", .inline_sample)) catch {};
        details_children.append(a, caption(ctx, "FontIcon XAML", .{})) catch {};
        details_children.append(a, codeValue(ctx, font_xaml, "fonticon-xaml", .xaml)) catch {};
        details_children.append(a, caption(ctx, "FontIcon C#", .{})) catch {};
        details_children.append(a, codeValue(ctx, font_csharp, "fonticon-csharp", .csharp)) catch {};
        details_children.append(a, caption(ctx, "SymbolIcon XAML", .{ .visibility = symbol_visibility })) catch {};
        details_children.append(a, codeValue(ctx, symbol_xaml, "symbolicon-xaml", .xaml)) catch {};
        details_children.append(a, caption(ctx, "SymbolIcon C#", .{ .visibility = symbol_visibility })) catch {};
        details_children.append(a, codeValue(ctx, symbol_csharp, "symbolicon-csharp", .csharp)) catch {};
        details_children.append(a, caption(ctx, "Tags", .{ .margin = .{ 0, 4, 0, 0 } })) catch {};
        details_children.append(a, tags_view) catch {};
    }

    const side_panel = ctx.border(ctx.scrollViewer(
        ctx.vstack(2, details_children.items).styled(.{ .padding = .{ 16, 16, 8, 16 } }),
    ), .{}).styled(.{
        .width = 334,
        .v_align = .stretch,
        .background = .{ .theme = Theme.ref("CardBackgroundFillColorDefaultBrush") },
        .border_brush = .{ .theme = Theme.ref("DividerStrokeColorDefaultBrush") },
        .border_thickness = .{ 1, 0, 0, 0 },
        .corner_radius = .{ 0, 8, 8, 0 },
    });

    const tile_grid = ctx.gridTemplate("*", "* 334", &.{
        grid_view.at(0, 0),
        side_panel.at(0, 1),
    });
    const gallery_tile = ctx.border(tile_grid, .{}).styled(.{
        .background = .{ .theme = Theme.solid_background },
        .border_brush = .{ .theme = Theme.ref("CardStrokeColorDefaultBrush") },
        .border_thickness = .{ 1, 1, 1, 1 },
        .corner_radius = .{ 8, 8, 8, 8 },
        .v_align = .stretch,
    });

    var page_grid = ctx.gridTemplate("auto *", "*", &.{
        search.at(0, 0),
        gallery_tile.at(1, 0),
    });
    page_grid.grid.row_spacing = 8;

    return page_shell.itemPageFillNoScrollAs(Msg, ctx, s, "Iconography", "The icons below use Segoe Fluent Icons on Windows 11 and Segoe MDL2 Assets on Windows 10.", page_grid, wrap);
}
