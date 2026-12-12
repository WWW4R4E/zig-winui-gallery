const std = @import("std");

const zw = @import("zig_winui_reactor");

const model = @import("model.zig");
const View = model.View;
const Style = model.Style;
const VCtx = model.VCtx;
const GridLength = model.GridLength;
const Theme = model.Theme;
const sample_code_presenter = @import("sample_code_presenter.zig");
const theme_switch = @import("theme_switch.zig");

const display_brush = Theme.ref("ControlExampleDisplayBrush");
const card_stroke = Theme.ref("CardStrokeColorDefaultBrush");
const divider_stroke = Theme.ref("DividerStrokeColorDefaultBrush");
const source_bg = Theme.ref("CardBackgroundFillColorSecondaryBrush");
const badge_bg = Theme.ref("InfoBarWarningSeverityBackgroundBrush");
const badge_fg = Theme.ref("InfoBarWarningSeverityIconBackground");
const overlay_corner_radius = Theme.ref("OverlayCornerRadius");

const header_style: Style = .{
    .apply_style = "BodyStrongTextBlockStyle",
    .foreground = .{ .theme = Theme.primary_text },
    .heading_level = 3,
    .v_align = .center,
};
const description_style: Style = .{
    .foreground = .{ .theme = Theme.secondary_text },
    .font_size = 14,
    .text_wrapping = .wrap,
    .max_width = 900,
    .h_align = .left,
};
const output_label_style: Style = .{
    .foreground = .{ .theme = Theme.primary_text },
    .font_size = 14,
};
const source_style: Style = .{
    .foreground = .{ .theme = Theme.accent_text },
    .font_size = 14,
    .font_family = "Consolas, Cascadia Code",
    .text_wrapping = .wrap,
    .is_text_selection_enabled = true,
};

const badge_icon_style: Style = .{
    .foreground = .{ .theme = badge_fg },
};
const badge_text_style: Style = .{
    .foreground = .{ .theme = badge_fg },
    .font_size = 10,
    .font_weight = 600,
    .v_align = .center,
};
const badge_style: Style = .{
    .background = .{ .theme = badge_bg },
    .border_brush = .{ .theme = badge_fg },
    .border_thickness = .{ 1, 1, 1, 1 },
    .corner_radius_ref = overlay_corner_radius,
    .padding = .{ 8, 2, 8, 2 },
    .tool_tip = "This example uses an experimental Windows App SDK API that may change before release.",
    .v_align = .center,
};

const tile_style: Style = .{
    .apply_style = "GalleryTileGridStyle",
    .background = .{ .theme = display_brush },
    .corner_radius = .{ 8, 8, 0, 0 },
};

const example_cell_style: Style = .{
    .background = .{ .theme = display_brush },
    .border_brush = .{ .theme = card_stroke },
    .border_thickness_ref = Theme.ref("ControlExampleDisplayBorderThickness"),
    .corner_radius = .{ 8, 8, 0, 0 },
    .padding = .{ 12, 12, 12, 12 },
    .h_align = .stretch,
    .v_align = .stretch,
};
const output_cell_style: Style = .{
    .background = .{ .theme = display_brush },
    .corner_radius_ref = overlay_corner_radius,
    .padding = .{ 16, 16, 16, 16 },
    .margin = .{ 0, 12, 12, 12 },
    .max_width = 320,
    .h_align = .right,
    .v_align = .stretch,
};
const options_cell_style: Style = .{
    .background = .{ .theme = Theme.card_background },
    .border_brush = .{ .theme = divider_stroke },
    .border_thickness = .{ 1, 0, 0, 0 },
    .corner_radius = .{ 0, 8, 0, 0 },
    .padding = .{ 16, 16, 16, 16 },
    .max_width = 453,
    .v_align = .stretch,
};

pub const Substitution = struct {
    key: []const u8,
    value: []const u8,
    enabled: bool = true,
};

fn applySubstitutions(allocator: std.mem.Allocator, code: []const u8, subs: []const Substitution) []const u8 {
    if (subs.len == 0) return code;
    var out = std.ArrayListUnmanaged(u8).empty;
    var i: usize = 0;
    var changed = false;
    while (i < code.len) {
        if (i + 2 < code.len and code[i] == '$' and code[i + 1] == '(') {
            if (std.mem.indexOfScalarPos(u8, code, i + 2, ')')) |end| {
                const key = code[i + 2 .. end];
                var matched = false;
                for (subs) |s| {
                    if (std.mem.eql(u8, s.key, key)) {
                        changed = true;
                        matched = true;
                        if (s.enabled) out.appendSlice(allocator, s.value) catch {};
                        break;
                    }
                }
                if (matched) {
                    i = end + 1;
                    continue;
                }
            }
        }
        out.append(allocator, code[i]) catch {};
        i += 1;
    }
    if (!changed) return code;
    return out.toOwnedSlice(allocator) catch code;
}

pub const Args = struct {
    header: []const u8,
    source_key: ?[]const u8 = null,
    description: []const u8 = "",
    example: View,
    output: ?View = null,
    options: ?View = null,
    source: ?[]const u8 = null,
    substitutions: []const Substitution = &.{},
    source_open: bool = false,
    horizontal_content_alignment: model.gen_enums.HorizontalAlignment = .left,
    is_experimental: bool = false,
    on_toggle_source: ?model.Click = null,
    fill: bool = false,
};

pub fn at(v: View, col: i32) View {
    return v.styled(.{ .grid_column = col });
}

fn experimentalBadge(ctx: anytype) View {
    const row = ctx.hstack(4, &.{
        ctx.fontIcon(.{ .glyph = "\u{E7BA}", .font_size = 10 }).styled(badge_icon_style),
        ctx.text("EXPERIMENTAL").styled(badge_text_style),
    });
    return ctx.border(row, .{}).styled(badge_style);
}

pub fn render(ctx: *VCtx, args: Args) View {
    return renderAs(model.Msg, ctx, args, identity);
}

fn identity(m: model.Msg) model.Msg {
    return m;
}

pub fn renderAs(comptime Msg: type, ctx: anytype, args: Args, comptime wrap: fn (model.Msg) Msg) View {
    const allocator = ctx.arena.allocator();
    var children = std.array_list.Managed(View).init(allocator);

    var heading_children = std.array_list.Managed(View).init(allocator);
    heading_children.append(ctx.text(args.header).styled(header_style)) catch {};
    if (args.is_experimental) {
        heading_children.append(experimentalBadge(ctx)) catch {};
    }
    const header_row = ctx.hstack(8, heading_children.items).styled(.{
        .margin = .{ 0, 12, 0, 12 },
    });
    children.append(header_row) catch {};
    if (args.description.len != 0) {
        children.append(ctx.text(args.description).styled(description_style)) catch {};
    }

    const rows = [_]GridLength{.{ .star = 1 }};
    const cols = [_]GridLength{
        .{ .star = 1 },
        .{ .auto = {} },
        .{ .auto = {} },
    };
    const example_cell = ctx.contentPresenter(args.example, .{
        .horizontal_content_alignment = args.horizontal_content_alignment,
    }).styled(example_cell_style);
    var cells = std.array_list.Managed(View).init(allocator);
    cells.append(example_cell) catch {};
    if (args.output) |o| {
        const content = ctx.vstack(6, &.{
            ctx.text("Output:").styled(output_label_style),
            o,
        }).styled(output_cell_style);
        cells.append(at(content, 1)) catch {};
    }
    if (args.options) |opts| {
        const options_content = ctx.gridTemplate("*", "*", &.{
            opts.styled(.{ .v_align = .top }),
        });
        const cell = ctx.contentPresenter(options_content, .{}).styled(options_cell_style);
        cells.append(at(cell, if (args.output != null) 2 else 1)) catch {};
    }

    var body_children = std.array_list.Managed(View).init(allocator);
    var themed_tile_style = tile_style;
    themed_tile_style.requested_theme = if (theme_switch.isDark()) .dark else .light;
    body_children.append(ctx.grid(&rows, &cols, cells.items).styled(themed_tile_style)) catch {};

    if (args.source) |code| {
        const source_key = std.fmt.allocPrint(allocator, "ce-src-{s}", .{args.source_key orelse args.header}) catch "ce-src";
        const rendered = applySubstitutions(allocator, code, args.substitutions);
        const content = sample_code_presenter.presenterAs(Msg, ctx, rendered, .{
            .key = source_key,
            .code = source_style,
            .padding = .{ 16, 0, 16, 16 },
        }, wrap);
        body_children.append(ctx.expander(
            ctx.text("Source code"),
            content,
            .{
                .is_expanded = args.source_open,
                .expand_direction = .down,
            },
        ).styled(.{
            .background = .{ .theme = source_bg },
            .corner_radius = .{ 0, 0, 8, 8 },
            .h_align = .stretch,
            .horizontal_content_alignment = .stretch,
        })) catch {};
    }
    var body: View = if (args.fill) blk: {
        const n = body_children.items.len;
        const brows = allocator.alloc(GridLength, n) catch break :blk ctx.vstack(0, body_children.items);
        const bplaced = allocator.alloc(View, n) catch break :blk ctx.vstack(0, body_children.items);
        for (body_children.items, 0..) |child, i| {
            brows[i] = if (i == 0) .{ .star = 1 } else .{ .auto = {} };
            bplaced[i] = child.styled(.{ .grid_row = @intCast(i) });
        }
        break :blk ctx.grid(brows, &.{.{ .star = 1 }}, bplaced);
    } else ctx.vstack(0, body_children.items);
    if (args.is_experimental) {
        body = ctx.border(body, .{}).styled(.{
            .border_brush = .{ .theme = badge_fg },
            .border_thickness = .{ 1, 1, 1, 1 },
            .corner_radius = .{ 8, 8, 8, 8 },
        });
    }
    children.append(body) catch {};

    if (args.fill) {
        const n = children.items.len;
        const rrows = allocator.alloc(GridLength, n) catch return ctx.vstack(8, children.items);
        const rplaced = allocator.alloc(View, n) catch return ctx.vstack(8, children.items);
        for (children.items, 0..) |child, i| {
            rrows[i] = if (i + 1 == n) .{ .star = 1 } else .{ .auto = {} };
            rplaced[i] = child.styled(.{ .grid_row = @intCast(i) });
        }
        return ctx.grid(rrows, &.{.{ .star = 1 }}, rplaced);
    }
    return ctx.vstack(0, children.items);
}
