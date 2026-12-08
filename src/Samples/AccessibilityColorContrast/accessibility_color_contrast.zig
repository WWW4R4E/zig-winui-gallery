const std = @import("std");

const zw = @import("zig_winui_reactor");
const RefSlot = zw.ui.ir.RefSlot;

const model = @import("../../model.zig");
const View = model.View;
const Theme = model.Theme;
const read = model.read;
pub const Props = @import("../../page_components.zig").Props;
const rich_inline = @import("../../rich_inline.zig");

pub const State = struct {
    send: *const fn (model.Msg) void,
    picker_color: read.Text = read.Text.fromSlice("#FF000000"),
    picker_bg_color: read.Text = read.Text.fromSlice("#FFFFFFFF"),
};

pub const Msg = union(enum) {
    picker_color_changed: read.Text,
    picker_bg_color_changed: read.Text,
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
        .picker_color_changed => |t| st.picker_color = t,
        .picker_bg_color_changed => |t| st.picker_bg_color = t,
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

fn pickerColorMsg(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .picker_color_changed = read.colorPickerColorOf(sender) };
}

fn pickerBgColorMsg(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .picker_bg_color_changed = read.colorPickerColorOf(sender) };
}

fn makePickerFgHex(text: []const u8) Msg {
    return .{ .picker_color_changed = hexTextToColor(text) };
}

fn makePickerBgHex(text: []const u8) Msg {
    return .{ .picker_bg_color_changed = hexTextToColor(text) };
}

fn hexTextToColor(text: []const u8) read.Text {
    var buf: [9]u8 = undefined;
    if (text.len == 7 and text[0] == '#') {
        buf[0] = '#';
        buf[1] = 'F';
        buf[2] = 'F';
        @memcpy(buf[3..9], text[1..7]);
        return read.Text.fromSlice(&buf);
    }
    return read.Text.fromSlice(text);
}

fn parseArgb(s: []const u8) u32 {
    if (s.len == 7 and s[0] == '#') return 0xFF000000 | (std.fmt.parseInt(u32, s[1..], 16) catch 0);
    if (s.len == 9 and s[0] == '#') return std.fmt.parseInt(u32, s[1..], 16) catch 0xFF000000;
    return 0xFF000000;
}

fn luminance(rgb: u32) f64 {
    const chan = struct {
        fn lin(c: u8) f64 {
            const x: f64 = @as(f64, @floatFromInt(c)) / 255.0;
            return if (x <= 0.04045) x / 12.92 else std.math.pow(f64, (x + 0.055) / 1.055, 2.4);
        }
    }.lin;
    return 0.2126 * chan(@intCast((rgb >> 16) & 0xFF)) +
        0.7152 * chan(@intCast((rgb >> 8) & 0xFF)) +
        0.0722 * chan(@intCast(rgb & 0xFF));
}

fn contrastRatio(a: u32, b: u32) f64 {
    const la = luminance(a & 0xFFFFFF);
    const lb = luminance(b & 0xFFFFFF);
    return (@max(la, lb) + 0.05) / (@min(la, lb) + 0.05);
}

const InlineCtx = struct { slot: *RefSlot };
fn runIntroFill(raw: ?*anyopaque) ?*anyopaque {
    const ic: *InlineCtx = @ptrCast(@alignCast(raw.?));
    const obj = ic.slot.obj orelse return null;
    const runs = [_]rich_inline.RunSpec{
        .{ .text = "Accessibility is about building experiences that make your Windows application usable by people of all abilities. For more information about designing accessible apps: " },
        .{ .text = "Accessibility overview", .link = .{ .uri = "https://learn.microsoft.com/windows/apps/design/accessibility/accessibility-overview" } },
        .{ .text = ".\n\nTo ensure optimal accessibility and usability, apps should strive to use high-contrast and easy-to-read color combinations for text and its background. Not only will this benefit users with lower visual acuity, but this will also ensure visibility and legibility under a wide range of lighting conditions, screens, and device settings.\n\nCheck out the " },
        .{ .text = "Accessibility Insights", .link = .{ .uri = "https://accessibilityinsights.io/" } },
        .{ .text = " app to help you find and fix accessibility issues in your Windows apps." },
    };
    rich_inline.fill(obj, &runs);
    return null;
}

fn introRichTextBlock(ctx: anytype) View {
    const slot_key = "cc-intro-slot";
    const fx_key = "cc-intro-fx";
    const slot = ctx.useRef(?*RefSlot, slot_key, null);
    if (slot.value == null) slot.value = ctx.elementRef();
    const ic = ctx.useRef(InlineCtx, fx_key, .{ .slot = slot.value.? });
    ic.value.slot = slot.value.?;
    ctx.useEffect(fx_key, 0, @ptrCast(&ic.value), runIntroFill, null);
    return ctx.ref(ctx.richTextBlock(.{ .font_size = 14, .text_wrapping = .wrap }), slot.value.?);
}

fn checkRow(ctx: anytype, passed: bool, title: []const u8, requirement: []const u8, row: i32, inset: f32) [3]View {
    const result: []const u8 = if (passed) "Pass" else "Fail";
    const glyph: []const u8 = if (passed) "\u{E73E}" else "\u{E711}";
    const fill: zw.ui.view.Brush = if (passed)
        .{ .solid = 0xFF006400 }
    else
        .{ .solid = 0xFF8B0000 };
    return .{
        ctx.gridTemplate("auto", "auto", &.{
            ctx.ellipse(.{ .stroke_thickness = null }).styled(.{ .fill = fill, .width = 30, .height = 30 }).at(0, 0),
            ctx.fontIcon(.{ .glyph = glyph, .font_size = 16 }).styled(.{ .foreground = .{ .solid = 0xFFFFFFFF } }).at(0, 0),
        }).styled(.{
            .margin = .{ inset, 0, 0, 0 },
            .h_align = .center,
            .v_align = .center,
        }).at(row, 0),
        ctx.text(result).styled(.{
            .apply_style = "BodyStrongTextBlockStyle",
            .font_size = 14,
            .foreground = .{ .theme = Theme.primary_text },
            .width = 40,
            .v_align = .center,
        }).at(row, 1),
        ctx.vstack(0, &.{
            ctx.text(title).styled(.{ .font_size = 14, .font_weight = 700, .foreground = .{ .theme = Theme.primary_text } }),
            ctx.text(requirement).styled(.{ .font_size = 14, .foreground = .{ .theme = Theme.primary_text } }),
        }).styled(.{ .padding = .{ 0, 0, inset, 0 }, .v_align = .center }).at(row, 2),
    };
}

fn inlineColorPicker(
    ctx: anytype,
    header: []const u8,
    color: u32,
    color_text: []const u8,
    key: []const u8,
    fill: *const fn (model.PayloadSink, ?*anyopaque) Msg,
    hex_key: []const u8,
    comptime hex_fill: *const fn ([]const u8) Msg,
) View {
    var root = ctx.gridTemplate("auto auto", "auto *", &.{
        ctx.text(header).styled(.{
            .apply_style = "BodyStrongTextBlockStyle",
            .font_size = 14,
            .foreground = .{ .theme = Theme.primary_text },
            .margin = .{ 0, 0, 0, 12 },
            .v_align = .bottom,
        }).cell(.{ .row = 0, .column = 0, .column_span = 2 }),
        ctx.splitButton(
            ctx.rectangle(.{ .radius_x = null, .radius_y = null, .stroke_thickness = null }).styled(.{ .fill = .{ .solid = color }, .width = 40, .min_height = 30 }),
            ctx.flyout(ctx.colorPicker(.{
                .color = color_text,
                .is_more_button_visible = false,
                .is_hex_input_visible = false,
                .is_color_channel_text_input_visible = false,
                .on_color_changed = .{ .key = key, .action = ctx.payload(key, fill) },
            }), .{}),
            .{},
        ).styled(.{ .padding = .{ 0, 0, 0, 0 }, .v_align = .stretch }).at(1, 0),
        ctx.textBoxPayload(color_text, ctx.textChanged(hex_key, hex_fill)).styled(.{
            .min_width = 120,
            .h_align = .stretch,
            .margin = .{ 4, 0, 0, 0 },
        }).at(1, 1),
    });
    root.grid.column_spacing = 2;
    return root.styled(.{ .margin = .{ 12, 12, 0, 12 } });
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const s = p.g;
    const fg = parseArgb(st.picker_color.slice());
    const bg = parseArgb(st.picker_bg_color.slice());
    const ratio = contrastRatio(fg, bg);
    const rounded: f64 = @round(ratio * 100.0) / 100.0;
    const ratio_text = ctx.fmt("{d}:1", .{rounded});
    const fg_hex = ctx.fmt("#{X:0>6}", .{fg & 0xFFFFFF});
    const bg_hex = ctx.fmt("#{X:0>6}", .{bg & 0xFFFFFF});

    const preview = ctx.gridTemplate("* * *", "*", &.{
        ctx.text("The quick brown fox jumped over the lazy fox.").styled(.{
            .font_size = 14,
            .foreground = .{ .solid = fg },
            .padding = .{ 12, 0, 12, 0 },
            .v_align = .center,
        }).at(0, 0),
        ctx.vstack(0, &.{
            ctx.text("The quick brown fox jumped over the lazy fox.").styled(.{ .font_size = 14, .font_weight = 700, .foreground = .{ .solid = fg } }),
            ctx.text("The quick brown fox jumped over the lazy fox.").styled(.{ .font_size = 18, .foreground = .{ .solid = fg } }),
        }).styled(.{ .padding = .{ 12, 0, 12, 0 }, .v_align = .center }).at(1, 0),
        ctx.hstack(8, &.{
            ctx.gridTemplate("auto", "auto", &.{
                ctx.rectangle(.{ .radius_x = 4, .radius_y = 4, .stroke_thickness = null }).styled(.{ .fill = .{ .solid = fg }, .width = 30, .height = 30 }).at(0, 0),
                ctx.fontIcon(.{ .glyph = "\u{E73E}", .font_size = 20 }).styled(.{ .foreground = .{ .solid = 0xFFFFFFFF } }).at(0, 0),
            }).styled(.{ .v_align = .center }),
            ctx.gridTemplate("auto", "auto", &.{
                ctx.rectangle(.{ .radius_x = 15, .radius_y = 50, .stroke_thickness = null }).styled(.{ .fill = .{ .solid = fg }, .width = 50, .height = 30 }).at(0, 0),
                ctx.ellipse(.{ .stroke_thickness = null }).styled(.{ .fill = .{ .solid = 0xFFFFFFFF }, .width = 15, .height = 15, .margin = .{ 0, 5, 0, 0 }, .h_align = .right, .v_align = .center }).at(0, 0),
            }).styled(.{ .v_align = .center }),
            ctx.fontIcon(.{ .glyph = "\u{E735}", .font_size = 20 }).styled(.{ .foreground = .{ .solid = fg } }),
        }).styled(.{ .padding = .{ 12, 0, 12, 0 }, .v_align = .center }).at(2, 0),
    }).styled(.{ .background = .{ .solid = bg }, .padding = .{ 8, 8, 8, 8 } });

    const checks_preview = ctx.gridTemplate("*", "* *", &.{
        blk: {
            const r0 = checkRow(ctx, ratio >= 4.5, "Regular text", "Requires at least 4.5:1", 0, 12);
            const r1 = checkRow(ctx, ratio >= 3.0, "Large text (14 pt. bold or 18pt. regular)", "Requires at least 3:1", 1, 12);
            const r2 = checkRow(ctx, ratio >= 3.0, "Graphical objects and UI components", "Requires at least 3:1", 2, 10);
            var cells = std.ArrayListUnmanaged(View).empty;
            const a = ctx.arena.allocator();
            cells.appendSlice(a, &r0) catch {};
            cells.appendSlice(a, &r1) catch {};
            cells.appendSlice(a, &r2) catch {};
            var checks = ctx.gridTemplate("* * *", "auto auto *", cells.items);
            checks.grid.column_spacing = 8;
            checks.grid.row_spacing = 16;
            break :blk checks.styled(.{
                .background = .{ .theme = Theme.control_fill },
                .padding = .{ 8, 8, 8, 8 },
            }).at(0, 0);
        },
        preview.at(0, 1),
    }).styled(.{
        .height = 300,
        .margin = .{ 12, 0, 12, 12 },
        .corner_radius = .{ 4, 4, 4, 4 },
    });

    var checker = ctx.gridTemplate("auto auto auto", "auto auto auto *", &.{
        inlineColorPicker(ctx, "Text Color", fg, fg_hex, "contrast-picker", pickerColorMsg, "contrast-fg-hex", makePickerFgHex)
            .cell(.{ .row = 0, .column = 0, .row_span = 2 }),
        inlineColorPicker(ctx, "Background Color", bg, bg_hex, "contrast-picker-bg", pickerBgColorMsg, "contrast-bg-hex", makePickerBgHex)
            .cell(.{ .row = 0, .column = 1, .row_span = 2 }),
        ctx.text("Contrast Ratio").styled(.{
            .apply_style = "BodyStrongTextBlockStyle",
            .font_size = 14,
            .foreground = .{ .theme = Theme.primary_text },
            .margin = .{ 12, 0, 0, 0 },
            .v_align = .center,
        }).at(0, 3),
        ctx.text(ratio_text).styled(.{
            .apply_style = "SubtitleTextBlockStyle",
            .font_size = 24,
            .font_weight = 600,
            .foreground = .{ .theme = Theme.primary_text },
            .margin = .{ 12, -4, 0, 0 },
        }).at(1, 3),
        checks_preview.cell(.{ .row = 2, .column = 0, .column_span = 4 }),
    });
    checker.grid.column_spacing = 8;
    checker.grid.row_spacing = 8;
    checker = checker.styled(.{
        .apply_style = "GalleryTileGridStyle",
        .padding = .{ 8, 8, 8, 8 },
    });

    const checker_header = ctx.vstack(8, &.{
        ctx.text("Color Contrast Checker").styled(.{
            .apply_style = "SubtitleHeadingTextBlockStyle",
            .font_size = 20,
            .font_weight = 600,
            .foreground = .{ .theme = Theme.primary_text },
            .margin = .{ 0, 20, 0, 0 },
        }),
        ctx.text("Use this tool to calculate the contrast ratio of two colors and measure them against the Web Content Accessibility Guidelines (WCAG).").styled(.{
            .apply_style = "BodyTextBlockStyle",
            .font_size = 14,
            .foreground = .{ .theme = Theme.primary_text },
            .text_wrapping = .wrap,
            .margin = .{ 0, 0, 0, 10 },
        }),
    });

    return model.pageAs(Msg, ctx, s, "Color Contrast", "High contrast design ensures accessibility for all users.", &.{
        introRichTextBlock(ctx),
        checker_header,
        checker,
    }, wrap);
}
