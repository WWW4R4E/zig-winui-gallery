const std = @import("std");

const zw = @import("zig_winui_reactor");
const rich_inline = zw.ui.rich_text_inline;
const GridLength = zw.ui.view.GridLength;
const RefSlot = zw.ui.ir.RefSlot;

const copy_button = @import("../copy_button.zig");
const model = @import("../model.zig");
pub const View = model.View;
pub const Style = model.Style;
pub const Theme = model.Theme;
const sample_code_presenter = @import("../sample_code_presenter.zig");
const data = @import("design_color_data.zig");

pub fn colorExample(
    ctx: anytype,
    title: []const u8,
    description: []const u8,
    bg: zw.ui.view.Brush,
    fg: zw.ui.view.Brush,
    demo: View,
) View {
    var grid = ctx.gridTemplate("auto auto auto", "*", &.{
        ctx.text(title).styled(.{
            .apply_style = "SubtitleTextBlockStyle",
            .foreground = fg,
        }).at(0, 0),
        ctx.text(description).styled(.{
            .apply_style = "CaptionTextBlockStyle",
            .foreground = fg,
            .opacity = 0.8,
        }).at(1, 0),
        blk: {
            break :blk ctx.contentPresenter(demo, .{}).styled(.{
                .margin = .{ 0, 8, 0, 0 },
                .h_align = .center,
            }).at(2, 0);
        },
    });
    grid.grid.row_spacing = 4;
    return grid.styled(.{
        .margin = .{ 0, 36, 0, 8 },
        .padding = .{ 12, 12, 12, 12 },
        .background = bg,
        .border_brush = .{ .theme = Theme.ref("GalleryBorderBrush") },
        .border_thickness = .{ 1, 1, 1, 1 },
        .corner_radius = .{ 4, 4, 4, 4 },
    });
}

fn copyButton(comptime M: type, ctx: anytype, fg: zw.ui.view.Brush, brush_name: []const u8, key: []const u8, comptime wrapMsg: fn (model.Msg) M) View {
    return copy_button.copyButtonAs(M, ctx, .{
        .label = "Copy brush name",
        .foreground = fg,
        .copy_text = brush_name,
        .key = key,
        .extra = .{ .h_align = .right, .v_align = .top },
    }, wrapMsg);
}

pub fn colorTile(comptime M: type, ctx: anytype, t: data.Tile, comptime wrapMsg: fn (model.Msg) M) View {
    const a = ctx.arena.allocator();
    var content_children = std.ArrayListUnmanaged(View).empty;
    content_children.append(a, ctx.text(t.name).styled(.{
        .apply_style = "BodyStrongTextBlockStyle",
        .foreground = t.fg,
        .text_wrapping = .wrap_whole_words,
        .is_text_selection_enabled = true,
    }).at(0, 0)) catch {};

    content_children.append(a, copyButton(M, ctx, t.fg, t.key, ctx.fmt("color-copy-{s}", .{t.key}), wrapMsg).cell(.{ .column = 1, .row_span = 4 })) catch {};
    if (t.expl.len != 0) {
        content_children.append(a, ctx.text(t.expl).styled(.{
            .apply_style = "CaptionTextBlockStyle",
            .foreground = t.fg,
            .opacity = 0.8,
            .margin = .{ 0, -4, 0, 0 },
            .text_wrapping = .wrap_whole_words,
            .is_text_selection_enabled = true,
        }).at(1, 0)) catch {};
    }
    content_children.append(a, ctx.border(.{ .empty = {} }, .{}).styled(.{
        .min_height = 30,
    }).at(2, 0)) catch {};
    if (t.key.len != 0) {
        content_children.append(a, ctx.text(t.key).styled(.{
            .apply_style = "CaptionTextBlockStyle",
            .foreground = t.fg,
            .text_wrapping = .wrap,
            .is_text_selection_enabled = true,
        }).cell(.{ .row = 3, .column_span = 2 })) catch {};
    }
    if (t.comment) {
        const slot_key = ctx.fmt("color-comment-slot-{s}", .{t.name});
        const fx_key = ctx.fmt("color-comment-fx-{s}", .{t.name});
        const slot = ctx.useRef(?*RefSlot, slot_key, null);
        if (slot.value == null) slot.value = ctx.elementRef();
        const ic = ctx.useRef(CommentCtx, fx_key, .{ .slot = slot.value.? });
        ic.value.slot = slot.value.?;
        ctx.useEffect(fx_key, 0, @ptrCast(&ic.value), runCommentFill, null);
        content_children.append(a, ctx.ref(ctx.richTextBlock(.{ .font_size = 12, .text_wrapping = .wrap }), slot.value.?).cell(.{ .row = 4, .column_span = 2 })) catch {};
    }

    const content_rows = a.alloc(GridLength, 5) catch return .{ .empty = {} };
    content_rows[0] = .{ .auto = {} };
    content_rows[1] = .{ .auto = {} };
    content_rows[2] = .{ .star = 1 };
    content_rows[3] = .{ .auto = {} };
    content_rows[4] = .{ .auto = {} };
    const content_cols = [_]GridLength{ .{ .star = 1 }, .{ .auto = {} } };
    var content_grid = ctx.grid(content_rows, &content_cols, content_children.items);
    content_grid.grid.row_spacing = 6;
    content_grid = content_grid.styled(.{ .padding = .{ 12, 12, 12, 12 }, .background = t.bg });

    var root_children = std.ArrayListUnmanaged(View).empty;
    if (t.backdrop != .none) {
        const kind: []const u8 = switch (t.backdrop) {
            .acrylic => "desktop_acrylic",
            .mica => "mica",
            .mica_alt => "mica_alt",
            .none => unreachable,
        };
        root_children.append(a, ctx.systemBackdropElement(.{
            .system_backdrop = kind,
        }).styled(.{ .visibility = .visible }).cell(.{ .column_span = 2 })) catch {};
    }
    root_children.append(a, content_grid.at(0, 0)) catch {};
    if (t.sep) {
        root_children.append(a, ctx.border(.{ .empty = {} }, .{}).styled(.{
            .width = 1,
            .h_align = .right,
            .v_align = .stretch,
            .border_brush = .{ .theme = Theme.ref("CardStrokeColorDefaultBrush") },
            .border_thickness = .{ 1, 1, 1, 1 },
        }).at(0, 1)) catch {};
    }

    return ctx.gridTemplate("*", "* auto", root_children.items).styled(.{
        .v_align = .stretch,
    });
}

pub fn tabViewItemDemo() View {
    return zw.ui.factories.foreign(
        \\<TabViewItem xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        \\  Width="150" Height="30" Margin="8"
        \\  BorderBrush="{ThemeResource ControlStrokeColorSecondaryBrush}"
        \\  BorderThickness="1" Header="Text" />
    );
}

pub fn sampleCodePresenter(comptime M: type, ctx: anytype, code: []const u8, comptime wrapMsg: fn (model.Msg) M) View {
    return sample_code_presenter.presenterAs(M, ctx, code, .{
        .show_copy_button = false,
        .vertical_content_alignment = .center,
        .key = "color-code",
        .root = .{ .margin = .{ 0, 16, 0, 0 } },
    }, wrapMsg);
}

const CommentCtx = struct { slot: *RefSlot };

fn runCommentFill(raw: ?*anyopaque) ?*anyopaque {
    const ic: *const CommentCtx = @ptrCast(@alignCast(raw.?));
    const obj = ic.slot.obj orelse return null;
    const runs = [_]rich_inline.RunSpec{
        .{ .text = "See " },
        .{ .text = "SystemBackdrop", .link = .{ .uri = "https://learn.microsoft.com/windows/apps/design/style/mica" } },
        .{ .text = " and " },
        .{ .text = "SystemBackdropElement", .link = .{ .uri = "https://learn.microsoft.com/windows/apps/design/style/mica" } },
    };
    rich_inline.fill(obj, &runs);
    return null;
}
