const std = @import("std");

const zw = @import("zig_winui_reactor");

const RefSlot = zw.ui.ir.RefSlot;
const HandlerRef = zw.ui.ir.HandlerRef;

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const read = model.read;
const View = model.View;
const GridLength = model.GridLength;
const nav_data = @import("../../nav_data.zig");
const rich_inline = @import("../../rich_inline.zig");
const wsp = @import("../../windowing_support.zig");
const gen = zw.generated;
pub const Props = @import("../../page_components.zig").Props;
const sample_def = @import("../../sample_def.zig");

const src_colors = @embedFile("AppWindowTitleBarColorCustomization.txt");
const src_extend = @embedFile("AppWindowTitleBarExtendingContent.txt");
const src_theme = @embedFile("AppWindowTitleBarPreferredTheme.txt");

const color_keys = [_][]const u8{
    "BackgroundColor",
    "ForegroundColor",
    "ButtonBackgroundColor",
    "ButtonForegroundColor",
    "ButtonHoverBackgroundColor",
    "ButtonHoverForegroundColor",
    "InactiveBackgroundColor",
    "InactiveForegroundColor",
    "ButtonInactiveBackgroundColor",
    "ButtonInactiveForegroundColor",
    "ButtonPressedBackgroundColor",
    "ButtonPressedForegroundColor",
};

fn defaultColors() [12]read.Text {
    const hex = [_][]const u8{
        "#FFF2F6FA", "#FF1E2933", "#FF3B82F6", "#FFFFFFFF", "#FF2563EB", "#FFFFFFFF",
        "#FFE5EAF0", "#FF6B7280", "#FFCBD5E1", "#FF475569", "#FF1D4ED8", "#FFFFFFFF",
    };
    var out: [12]read.Text = undefined;
    for (hex, 0..) |h, i| out[i] = read.Text.fromSlice(h);
    return out;
}

pub const State = struct {
    send: *const fn (model.Msg) void,
    colors: [12]read.Text = defaultColors(),
    extend: bool = true,
    height_index: i32 = 0,
    theme_index: i32 = 1,
};

pub const Msg = union(enum) {
    color_changed: struct { index: u8, value: read.Text },
    extend_toggle,
    height_changed: i32,
    theme_changed: i32,
    show_colors,
    show_extend,
    show_theme,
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
        .color_changed => |v| {
            st.colors[v.index] = v.value;
            wsp.setColorTitleBarColors(colorsFrom(st));
        },
        .extend_toggle => {
            st.extend = !st.extend;
            wsp.setTitleBarExtend(st.extend);
            wsp.setTitleBarHeight(st.height_index);
        },
        .height_changed => |v| {
            st.height_index = v;
            wsp.setTitleBarHeight(v);
        },
        .theme_changed => |v| {
            st.theme_index = v;
            wsp.setTitleBarTheme(v);
        },
        .show_colors => wsp.openColorTitleBar(colorsFrom(st)),
        .show_extend => wsp.openTitleBarExtend(st.extend, st.height_index),
        .show_theme => wsp.openTitleBarTheme(st.theme_index),
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

fn heightMsg(v: i32) Msg {
    return .{ .height_changed = v };
}
fn themeMsg(v: i32) Msg {
    return .{ .theme_changed = v };
}

fn colorChangedFill(comptime idx: u8) *const fn (model.PayloadSink, ?*anyopaque) Msg {
    return struct {
        fn fill(_: model.PayloadSink, sender: ?*anyopaque) Msg {
            return .{ .color_changed = .{ .index = idx, .value = zw.ui.read.colorPickerColorOf(sender) } };
        }
    }.fill;
}

const IntroCtx = struct {
    slot: *RefSlot,
    click: HandlerRef,
};

fn runIntro(raw: ?*anyopaque) ?*anyopaque {
    const ic: *IntroCtx = @ptrCast(@alignCast(raw.?));
    const obj = ic.slot.obj orelse return null;
    const runs = [_]rich_inline.RunSpec{
        .{ .text = "For the default title bar and basic scenarios, use the " },
        .{ .text = "TitleBar", .link = .{ .uri = "winui3gallery://item/TitleBar", .click = ic.click } },
        .{ .text = " control." },
    };
    rich_inline.fill(obj, &runs);
    return null;
}

fn introBlock(ctx: anytype) View {
    const slot = ctx.useRef(?*RefSlot, "awtb-intro-slot", null);
    if (slot.value == null) slot.value = ctx.elementRef();
    const nav_index: u8 = nav_data.indexOfTag("title_bar") orelse 0;
    const action = ctx.bindAuto(wrap(.{ .navigate = nav_index }));
    const click: HandlerRef = .{ .ctx = action.ctx, .invoke = action.invoke };
    const ic = ctx.useRef(IntroCtx, "awtb-intro-ctx", .{ .slot = slot.value.?, .click = click });
    ic.value.slot = slot.value.?;
    ic.value.click = click;
    ctx.useEffect("awtb-intro-fx", 0, @ptrCast(&ic.value), runIntro, null);
    return ctx.ref(ctx.richTextBlock(.{ .font_size = 14, .text_wrapping = .wrap }), slot.value.?);
}

fn argbString(ctx: anytype, hex: []const u8) []const u8 {
    if (hex.len < 9) return hex;
    const v = std.fmt.parseInt(u32, hex[1..], 16) catch return hex;
    const a: u8 = @intCast((v >> 24) & 0xFF);
    const r: u8 = @intCast((v >> 16) & 0xFF);
    const g: u8 = @intCast((v >> 8) & 0xFF);
    const b: u8 = @intCast(v & 0xFF);
    return ctx.fmt("{d}, {d}, {d}, {d}", .{ a, r, g, b });
}

fn hexToArgb(hex: []const u8) u32 {
    if (hex.len < 9) return 0;
    return std.fmt.parseInt(u32, hex[1..], 16) catch 0;
}

fn hexToColor(hex: []const u8) gen.Color {
    const v = hexToArgb(hex);
    return .{
        .A = @truncate(v >> 24),
        .R = @truncate(v >> 16),
        .G = @truncate(v >> 8),
        .B = @truncate(v),
    };
}

fn colorsFrom(state: *const State) wsp.TitleBarColors {
    return .{
        .background = hexToColor(state.colors[0].slice()),
        .foreground = hexToColor(state.colors[1].slice()),
        .button_background = hexToColor(state.colors[2].slice()),
        .button_foreground = hexToColor(state.colors[3].slice()),
        .button_hover_background = hexToColor(state.colors[4].slice()),
        .button_hover_foreground = hexToColor(state.colors[5].slice()),
        .button_inactive_background = hexToColor(state.colors[8].slice()),
        .button_inactive_foreground = hexToColor(state.colors[9].slice()),
        .inactive_background = hexToColor(state.colors[6].slice()),
        .inactive_foreground = hexToColor(state.colors[7].slice()),
        .button_pressed_background = hexToColor(state.colors[10].slice()),
        .button_pressed_foreground = hexToColor(state.colors[11].slice()),
    };
}

fn colorRow(ctx: anytype, comptime index: u8, value: read.Text) View {
    const hex = ctx.aa().dupe(u8, value.slice()) catch value.slice();
    const swatch = ctx.border(ctx.text(""), .{}).styled(.{
        .background = .{ .solid = hexToArgb(hex) },
        .width = 64,
        .height = 32,
        .corner_radius = .{ 4, 0, 0, 4 },
        .margin = .{ -11, -6, -11, -6 },
    });
    const picker = ctx.colorPicker(.{
        .color = hex,
        .color_spectrum_shape = .ring,
        .is_alpha_enabled = false,
        .is_alpha_slider_visible = true,
        .is_alpha_text_input_visible = false,
        .is_color_slider_visible = true,
        .is_color_channel_text_input_visible = false,
        .is_hex_input_visible = false,
        .is_more_button_visible = false,
        .on_color_changed = ctx.payloadClick(
            std.fmt.comptimePrint("awtb-color-{d}", .{index}),
            colorChangedFill(index),
        ),
    });
    const flyout = ctx.flyout(picker, .{ .placement = .bottom });
    return ctx.vstack(8, &.{
        ctx.text(color_keys[index]).styled(.{
            .foreground = .{ .theme = model.Theme.primary_text },
            .font_size = 14,
        }),
        ctx.splitButton(swatch, flyout, .{}).styled(.{ .width = 100, .height = 33 }),
    });
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();
    var cards = std.ArrayListUnmanaged(View).empty;
    const s = p.g;

    cards.append(a, introBlock(ctx)) catch {};

    const normal = ctx.vstack(8, &.{
        colorRow(ctx, 0, st.colors[0]),
        colorRow(ctx, 1, st.colors[1]),
        colorRow(ctx, 2, st.colors[2]),
        colorRow(ctx, 3, st.colors[3]),
        colorRow(ctx, 4, st.colors[4]),
        colorRow(ctx, 5, st.colors[5]),
    });
    const inactive = ctx.vstack(8, &.{
        colorRow(ctx, 6, st.colors[6]),
        colorRow(ctx, 7, st.colors[7]),
        colorRow(ctx, 8, st.colors[8]),
        colorRow(ctx, 9, st.colors[9]),
        colorRow(ctx, 10, st.colors[10]),
        colorRow(ctx, 11, st.colors[11]),
    });
    const rows = [_]GridLength{.{ .auto = {} }};
    const cols = [_]GridLength{ .{ .auto = {} }, .{ .auto = {} }, .{ .auto = {} } };
    var color_options = ctx.grid(&rows, &cols, &.{
        normal.at(0, 0),
        ctx.appBarSeparator(.{}).at(0, 1),
        inactive.at(0, 2),
    });
    color_options.grid.column_spacing = 16;

    var color_subs: [12]ce.Substitution = undefined;
    for (color_keys, 0..) |key, i| {
        color_subs[i] = .{ .key = key, .value = argbString(ctx, st.colors[i].slice()) };
    }

    cards.append(a, ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_colors, "header"),
        .example = ctx.button("Show window", .show_colors),
        .options = color_options,
        .substitutions = &color_subs,
        .source = sample_def.section(src_colors, "xaml"),
        .source_open = s.source_open,
    }, wrap)) catch {};

    const height_items = [_][]const u8{ "Standard", "Tall", "Collapsed" };
    const extend_options = ctx.vstack(8, &.{
        ctx.checkBox("Extend content into title bar", .extend_toggle, .extend_toggle).styled(.{
            .is_checked = if (st.extend) .checked else .unchecked,
            .margin = .{ 0, 0, 0, 12 },
        }),
        ctx.comboBoxWithPayload(&height_items, ctx.selectionChanged("awtb-height", heightMsg), .{ .header = "TitleBarHeightOption" }).styled(.{ .width = 200, .selected_index = if (st.height_index >= 0 and st.height_index <= 2) st.height_index else 0 }),
    });
    cards.append(a, ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_extend, "header"),
        .example = ctx.button("Show window", .show_extend),
        .options = extend_options,
        .substitutions = &.{
            .{ .key = "ExtendsContentIntoTitleBar", .value = if (st.extend) "true" else "false" },
            .{ .key = "TitleBarHeightOption", .value = height_items[@intCast(@max(0, @min(2, st.height_index)))] },
        },
        .source = sample_def.section(src_extend, "xaml"),
        .source_open = s.source_open,
    }, wrap)) catch {};

    const theme_items = [_][]const u8{ "Legacy", "UseDefaultAppMode", "Light", "Dark" };
    const theme_options = ctx.comboBoxWithPayload(&theme_items, ctx.selectionChanged("awtb-theme", themeMsg), .{ .header = "TitleBarTheme" }).styled(.{ .width = 200, .selected_index = if (st.theme_index >= 0 and st.theme_index <= 3) st.theme_index else 1 });
    cards.append(a, ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_theme, "header"),
        .example = ctx.button("Show window", .show_theme),
        .options = theme_options,
        .substitutions = &.{
            .{ .key = "PreferredTheme", .value = theme_items[@intCast(@max(0, @min(3, st.theme_index)))] },
        },
        .source = sample_def.section(src_theme, "xaml"),
        .source_open = s.source_open,
    }, wrap)) catch {};

    return model.pageAs(Msg, ctx, s, "AppWindowTitleBar", "Provides control over the app window title bar.", cards.items, wrap);
}
