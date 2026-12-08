const std = @import("std");

const zw = @import("zig_winui_reactor");
const NavItemSpec = zw.ui.view.NavItemSpec;
const NavIconSpec = zw.ui.ir.NavIconSpec;
const CellBuilder = zw.ui.view.CellBuilder;
const TabViewConfig = zw.ui.component.TabViewConfig;
const V = zw.generated.VirtualKey;

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;
const sample_def = @import("../../sample_def.zig");
const sample_page_1 = @import("../../SampleSupport/sample_page_1.zig");
const sample_page_2 = @import("../../SampleSupport/sample_page_2.zig");
const sample_page_3 = @import("../../SampleSupport/sample_page_3.zig");
const sample_pages = @import("../../SampleSupport/sample_pages.zig");
const wsp = @import("../../windowing_support.zig");

pub const State = struct {
    send: *const fn (model.Msg) void,
    counts: [10]usize = .{ 3, 3, 3, 3, 3, 3, 3, 3, 3, 3 },
    selected4: i32 = 0,
    width_mode: i32 = 0,
    overlay_mode: i32 = 1,
    ctrl_down: bool = false,
};

pub const Msg = union(enum) {
    width_mode_changed: i32,
    overlay_mode_changed: i32,
    add: u8,
    close: struct { which: u8, index: i32 },
    selected4_changed: i32,
    key_down: i32,
    key_up: i32,
    accel: i32,
    noop,
    launch_window,
    root: model.Msg,
};

fn wrap(m: model.Msg) Msg {
    return .{ .root = m };
}

pub fn create(p: Props, _: *anyopaque) !State {
    return .{ .send = p.send };
}

fn accel(st: *State, key: i32) void {
    if (key == V.T) {
        st.counts[4] += 1;
    } else if (key == V.W) {
        const idx = @max(st.selected4, 0);
        if (@as(usize, @intCast(idx)) < st.counts[4]) {
            st.counts[4] -= 1;
            const last: i32 = @intCast(st.counts[4]);
            st.selected4 = if (st.selected4 >= last) last - 1 else st.selected4;
        }
    } else if (key >= V.Number1 and key <= V.Number9) {
        const raw: i32 = key - V.Number1;
        const idx = if (key == V.Number9)
            @as(i32, @intCast(st.counts[4])) - 1
        else
            raw;
        if (idx >= 0 and idx < @as(i32, @intCast(st.counts[4]))) st.selected4 = idx;
    }
}

pub fn update(st: *State, m: Msg, _: *anyopaque) void {
    switch (m) {
        .width_mode_changed => |v| st.width_mode = v,
        .overlay_mode_changed => |v| st.overlay_mode = v,
        .add => |which| {
            if (which >= 1 and which <= 10) st.counts[which - 1] += 1;
        },
        .close => |c| {
            if (c.which >= 1 and c.which <= 10 and c.index >= 0 and
                @as(usize, @intCast(c.index)) < st.counts[c.which - 1])
            {
                st.counts[c.which - 1] -= 1;
            }
        },
        .selected4_changed => |i| st.selected4 = i,
        .key_down => |key| {
            if (key == V.Control) {
                st.ctrl_down = true;
            } else if (st.ctrl_down) {
                accel(st, key);
            }
        },
        .key_up => |key| {
            if (key == V.Control) st.ctrl_down = false;
        },
        .accel => |key| accel(st, key),
        .noop => {},
        .launch_window => wsp.open(.plain, .{
            .title = "TabView windowing sample",
            .body = "Check out the TabViewWindowingSamplePage.xaml and *.cs files to see the complete code.",
            .extended = true,
        }),
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

const home_headers = [_][]const u8{ "Home", "Tab 2 Has Longer Text", "Third Tab" };
const color_headers = [_][]const u8{ "CMD Prompt", "PowerShell", "Windows Subsystem for Linux" };
const width_names = [_][]const u8{ "SizeToContent", "Equal", "Compact" };
const overlay_names = [_][]const u8{ "Auto", "Always", "OnHover" };

const src_add_close = @embedFile("TabViewAddClose.txt");
const src_markup = @embedFile("TabViewMarkup.txt");
const src_items_source = @embedFile("TabViewItemsSource.txt");
const src_keyboarding = @embedFile("TabViewKeyboarding.txt");
const src_custom_content = @embedFile("TabViewCustomContent.txt");
const src_color_icons = @embedFile("TabViewColorIcons.txt");
const src_accent = @embedFile("TabViewAccent.txt");
const src_windowing = @embedFile("TabViewWindowing.txt");
const src_tab_widths = @embedFile("TabViewTabWidths.txt");
const src_close_button_overlay = @embedFile("TabViewCloseButtonOverlay.txt");
const accent_resources = @embedFile("TabViewAccentResources.txt");

var strip_cell_ctx: u8 = 0;
var no_state: void = {};

const TabCell = struct {
    fn build(
        vc: *model.VCtx,
        _: *void,
        index: i32,
        _: []const u8,
        _: std.mem.Allocator,
        _: zw.ui.view.CellPayload,
    ) anyerror!View {
        return switch (@mod(index, 3)) {
            0 => sample_page_1.view(vc),
            1 => sample_page_2.view(vc),
            else => sample_page_3.view(vc),
        };
    }
};
const sample_cell = zw.ui.component.typedCellBuilderFor(model.Msg, void, &no_state, TabCell.build);

fn stripHeaderCell(_: *anyopaque, _: i32, _: []const u8, _: std.mem.Allocator) anyerror!View {
    return (View{ .text = .{ .value = "TabStripHeader Content" } }).styled(.{
        .apply_style = "BaseTextBlockStyle",
        .margin = .{ 8, 6, 8, 6 },
        .v_align = .center,
    });
}
fn stripFooterCell(_: *anyopaque, _: i32, _: []const u8, _: std.mem.Allocator) anyerror!View {
    return (View{ .text = .{ .value = "TabStripFooter Content" } }).styled(.{
        .apply_style = "BaseTextBlockStyle",
        .margin = .{ 6, 6, 6, 6 },
        .h_align = .right,
        .v_align = .center,
    });
}
const header_builder = CellBuilder{ .ctx = &strip_cell_ctx, .build = stripHeaderCell };
const footer_builder = CellBuilder{ .ctx = &strip_cell_ctx, .build = stripFooterCell };

fn symbolIcon(name: []const u8) NavIconSpec {
    return .{ .kind = .symbol, .value = name };
}
fn bitmapIcon(uri: []const u8) NavIconSpec {
    return .{ .kind = .bitmap, .value = uri, .monochrome = false };
}

fn makeTabs(
    a: std.mem.Allocator,
    headers: []const []const u8,
    body: ?CellBuilder,
    closable: ?bool,
    icons: []const NavIconSpec,
) []const NavItemSpec {
    const out = a.alloc(NavItemSpec, headers.len) catch return &.{};
    for (out, 0..) |*t, i| {
        const icon: NavIconSpec = if (icons.len == 0) .{} else icons[@min(i, icons.len - 1)];
        t.* = .{
            .header = headers[i],
            .key = headers[i],
            .content = if (body) |b| b.erase() else null,
            .is_closable = closable,
            .icon = icon,
        };
    }
    return out;
}

fn docHeaders(a: std.mem.Allocator, prefix: []const u8, count: usize) []const []const u8 {
    const out = a.alloc([]const u8, count) catch return &.{};
    for (out, 0..) |*h, i| h.* = std.fmt.allocPrint(a, "{s}{d}", .{ prefix, i }) catch "";
    return out;
}

fn tv1Close(i: i32) Msg {
    return .{ .close = .{ .which = 1, .index = i } };
}
fn tv2Close(i: i32) Msg {
    return .{ .close = .{ .which = 2, .index = i } };
}
fn tv3Close(i: i32) Msg {
    return .{ .close = .{ .which = 3, .index = i } };
}
fn tv4Close(i: i32) Msg {
    return .{ .close = .{ .which = 4, .index = i } };
}
fn tv5Close(i: i32) Msg {
    return .{ .close = .{ .which = 5, .index = i } };
}
fn tv9Close(i: i32) Msg {
    return .{ .close = .{ .which = 9, .index = i } };
}
fn tvKeyDown(_: model.PayloadSink, args: ?*anyopaque) Msg {
    return .{ .key_down = zw.ui.read.keyOf(args) };
}
fn tvKeyUp(_: model.PayloadSink, args: ?*anyopaque) Msg {
    return .{ .key_up = zw.ui.read.keyOf(args) };
}
fn tv4Selected(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .selected4_changed = zw.ui.read.tabViewSelectedIndexOf(sender) orelse 0 };
}
fn accelInvoked(snap: zw.ui.read.AcceleratorSnapshot) Msg {
    return .{ .accel = snap.key };
}

fn officialAccelerators() [11]zw.ui.ir.KeyboardAcceleratorData {
    const ctrl: i32 = 2;
    const accelCtor = model.VCtx.accelerator;
    return .{
        accelCtor(V.T, ctrl),
        accelCtor(V.W, ctrl),
        accelCtor(V.Number1, ctrl),
        accelCtor(V.Number2, ctrl),
        accelCtor(V.Number3, ctrl),
        accelCtor(V.Number4, ctrl),
        accelCtor(V.Number5, ctrl),
        accelCtor(V.Number6, ctrl),
        accelCtor(V.Number7, ctrl),
        accelCtor(V.Number8, ctrl),
        accelCtor(V.Number9, ctrl),
    };
}

fn widthsChanged(i: i32) Msg {
    return .{ .width_mode_changed = i };
}
fn overlayChanged(i: i32) Msg {
    return .{ .overlay_mode_changed = i };
}
fn bringIntoView(_: model.PayloadSink, _: ?*anyopaque) Msg {
    return .noop;
}

fn widthMode(s: i32) zw.ui.generated_controls.TabViewWidthMode {
    return switch (s) {
        1 => .equal,
        2 => .compact,
        else => .size_to_content,
    };
}
fn overlayMode(s: i32) zw.ui.generated_controls.TabViewCloseButtonOverlayMode {
    return switch (s) {
        0 => .auto,
        2 => .always,
        else => .on_pointer_over,
    };
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();

    const s = p.g;
    var cards = std.ArrayListUnmanaged(View).empty;

    const doc_icons = [_]NavIconSpec{symbolIcon("Document")};
    const e1_tabs = makeTabs(a, docHeaders(a, "Document ", st.counts[0]), sample_cell, null, &doc_icons);
    const e1_cfg: TabViewConfig = .{
        .selected_index = 0,
        .on_add_tab_button_click = ctx.tabViewAddTabButtonClick("tv1-add", .{ .add = 1 })[0].action,
        .on_tab_close_requested = ctx.tabViewCloseRequested("tv1-close", tv1Close)[0].action,
    };
    const e1 = ctx.tabViewWithTabs(e1_cfg, e1_tabs).styled(.{
        .min_height = 475,
        .margin = .{ -12, -12, -12, -12 },
    });
    cards.append(a, ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_add_close, "header"),
        .example = e1,
        .source = sample_def.section(src_add_close, "xaml"),
        .source_open = s.source_open,
    }, wrap)) catch {};

    const placeholder_icons = [_]NavIconSpec{symbolIcon("Placeholder")};
    const e2_tabs = makeTabs(a, docHeaders(a, "Document ", 3), sample_cell, null, &placeholder_icons);
    const e2_cfg: TabViewConfig = .{
        .selected_index = 0,
        .on_add_tab_button_click = ctx.tabViewAddTabButtonClick("tv2-add", .{ .add = 2 })[0].action,
        .on_tab_close_requested = ctx.tabViewCloseRequested("tv2-close", tv2Close)[0].action,
    };
    const e2 = ctx.tabViewWithTabs(e2_cfg, e2_tabs).styled(.{
        .min_height = 475,
        .margin = .{ -12, -12, -12, -12 },
    });
    cards.append(a, ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_markup, "header"),
        .example = e2,
        .source = sample_def.section(src_markup, "xaml"),
        .source_open = s.source_open,
    }, wrap)) catch {};

    const e3_tabs = makeTabs(a, docHeaders(a, "MyData Doc ", st.counts[2]), sample_cell, null, &placeholder_icons);
    const e3_cfg: TabViewConfig = .{
        .selected_index = 0,
        .on_add_tab_button_click = ctx.tabViewAddTabButtonClick("tv3-add", .{ .add = 3 })[0].action,
        .on_tab_close_requested = ctx.tabViewCloseRequested("tv3-close", tv3Close)[0].action,
    };
    const e3 = ctx.tabViewWithTabs(e3_cfg, e3_tabs).styled(.{
        .min_height = 475,
        .margin = .{ -12, -12, -12, -12 },
    });
    cards.append(a, ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_items_source, "header"),
        .example = e3,
        .source = sample_def.section(src_items_source, "xaml"),
        .source_open = s.source_open,
    }, wrap)) catch {};

    const accent_specs = officialAccelerators();
    std.debug.assert(accent_specs.len == 11);
    const e4_tabs = makeTabs(a, docHeaders(a, "Document ", st.counts[3]), sample_cell, null, &doc_icons);
    const e4_cfg: TabViewConfig = .{
        .selected_index = @intCast(@max(st.selected4, 0)),
        .on_change = ctx.payload("tv4-sel", tv4Selected),
        .on_add_tab_button_click = ctx.tabViewAddTabButtonClick("tv4-add", .{ .add = 4 })[0].action,
        .on_tab_close_requested = ctx.tabViewCloseRequested("tv4-close", tv4Close)[0].action,
    };
    var e4 = ctx.tabViewWithTabs(e4_cfg, e4_tabs).styled(.{
        .min_height = 475,
        .margin = .{ -12, -12, -12, -12 },
    });
    var e4_events = std.array_list.Managed(View.GeneratedEvent).init(a);
    e4_events.appendSlice(&ctx.keyDownPayload("tv4-kd", tvKeyDown)) catch {};
    e4_events.appendSlice(&ctx.keyUpPayload("tv4-ku", tvKeyUp)) catch {};
    e4_events.appendSlice(&ctx.keyboardAcceleratorInvokedPayload("tv4-accel", accelInvoked)) catch {};
    e4 = ctx.withEvents(e4, e4_events.items);
    const e4_body = ctx.vstack(0, &.{
        ctx.text("- Ctrl+T opens a new tab").styled(.{ .apply_style = "BodyTextBlockStyle", .text_wrapping = .wrap_whole_words }),
        ctx.text("- Ctrl+W closes the selected tab").styled(.{ .apply_style = "BodyTextBlockStyle", .text_wrapping = .wrap_whole_words }),
        ctx.text("- Ctrl+1 to Ctrl+8 selects that number tab").styled(.{ .apply_style = "BodyTextBlockStyle", .text_wrapping = .wrap_whole_words }),
        ctx.text("- Ctrl+9 selects the last tab (regardless of the number of tabs)").styled(.{ .apply_style = "BodyTextBlockStyle", .text_wrapping = .wrap_whole_words, .margin = .{ 0, 0, 0, 24 } }),
        e4,
    });
    cards.append(a, ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_keyboarding, "header"),
        .example = e4_body,
        .source = sample_def.section(src_keyboarding, "xaml"),
        .source_open = s.source_open,
    }, wrap)) catch {};

    const e5_tabs = makeTabs(a, docHeaders(a, "Document ", st.counts[4]), sample_cell, null, &doc_icons);
    const e5_cfg: TabViewConfig = .{
        .selected_index = 0,
        .tab_width_mode = .size_to_content,
        .on_add_tab_button_click = ctx.tabViewAddTabButtonClick("tv5-add", .{ .add = 5 })[0].action,
        .on_tab_close_requested = ctx.tabViewCloseRequested("tv5-close", tv5Close)[0].action,
    };
    var e5 = ctx.tabViewWithItems(e5_cfg, .{ .items = e5_tabs }, .{
        .header = header_builder,
        .footer = footer_builder,
    }).styled(.{
        .min_height = 475,
        .margin = .{ -12, -12, -12, -12 },
    });
    e5 = ctx.withEvents(e5, &ctx.bringIntoViewRequested("tv5-biv", .noop));
    const e5_body = ctx.vstack(0, &.{
        ctx.text("You can put any content in the TabStripHeader and TabStripFooter areas").styled(.{ .apply_style = "BodyTextBlockStyle", .text_wrapping = .wrap_whole_words, .margin = .{ 0, 0, 0, 12 } }),
        ctx.text("If your TabView is used inside the app's titlebar area, use the TabStripFooter to specify a custom drag region").styled(.{ .apply_style = "BodyTextBlockStyle", .text_wrapping = .wrap_whole_words, .margin = .{ 0, 0, 0, 12 } }),
        ctx.text("See TabViewWindowingSamplePage.xaml and *.cs files to see the complete code").styled(.{ .apply_style = "BodyTextBlockStyle", .text_wrapping = .wrap_whole_words, .margin = .{ 0, 0, 0, 24 } }),
        e5,
    });
    cards.append(a, ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_custom_content, "header"),
        .example = e5_body,
        .source = sample_def.section(src_custom_content, "xaml"),
        .source_open = s.source_open,
    }, wrap)) catch {};

    const home_icons = [_]NavIconSpec{ symbolIcon("Home"), symbolIcon("MusicInfo"), symbolIcon("Placeholder") };
    const e6_tabs = makeTabs(a, &home_headers, sample_cell, false, &home_icons);
    const e6_cfg: TabViewConfig = .{
        .selected_index = 0,
        .tab_width_mode = widthMode(st.width_mode),
        .is_add_tab_button_visible = false,
    };
    var e6 = ctx.tabViewWithTabs(e6_cfg, e6_tabs).styled(.{
        .min_height = 475,
        .margin = .{ -12, -12, -12, -12 },
    });
    e6 = ctx.withEvents(e6, &ctx.bringIntoViewRequested("tv6-biv", .noop));
    const e6_options = ctx.comboBoxWithPayload(&width_names, ctx.selectionChanged("tv-width", widthsChanged), .{
        .header = "TabWidthBehavior",
    }).styled(.{ .width = 150, .selected_index = st.width_mode });
    const width_source = ctx.fmt("<TabView TabWidthMode=\"{s}\" />", .{width_names[@intCast(@max(st.width_mode, 0))]});
    cards.append(a, ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_tab_widths, "header"),
        .example = e6,
        .options = e6_options,
        .source = width_source,
        .source_open = s.source_open,
    }, wrap)) catch {};

    const e7_tabs = makeTabs(a, &home_headers, sample_cell, null, &home_icons);
    const e7_cfg: TabViewConfig = .{
        .selected_index = 0,
        .is_add_tab_button_visible = false,
        .close_button_overlay_mode = overlayMode(st.overlay_mode),
    };
    const e7 = ctx.tabViewWithTabs(e7_cfg, e7_tabs).styled(.{
        .min_height = 475,
        .margin = .{ -12, -12, -12, -12 },
    });
    const e7_options = ctx.comboBoxWithPayload(&overlay_names, ctx.selectionChanged("tv-overlay", overlayChanged), .{
        .header = "TabViewItem CloseButtonOverlayMode",
    }).styled(.{ .width = 150, .selected_index = st.overlay_mode });
    const overlay_source = ctx.fmt("<TabView CloseButtonOverlayMode=\"{s}\" />", .{overlay_names[@intCast(@max(st.overlay_mode, 0))]});
    cards.append(a, ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_close_button_overlay, "header"),
        .example = e7,
        .options = e7_options,
        .source = overlay_source,
        .source_open = s.source_open,
    }, wrap)) catch {};

    const color_icons = [_]NavIconSpec{
        bitmapIcon("ms-appx:///Assets/SampleMedia/cmd.png"),
        bitmapIcon("ms-appx:///Assets/SampleMedia/powershell.png"),
        bitmapIcon("ms-appx:///Assets/SampleMedia/linux.png"),
    };
    const e8_tabs = makeTabs(a, &color_headers, null, false, &color_icons);
    const e8_cfg: TabViewConfig = .{
        .selected_index = 0,
        .tab_width_mode = .size_to_content,
        .is_add_tab_button_visible = false,
    };
    var e8 = ctx.tabViewWithTabs(e8_cfg, e8_tabs).styled(.{
        .min_width = 490,
    });
    e8 = ctx.withEvents(e8, &ctx.bringIntoViewRequested("tv8-biv", .noop));
    const e8_body = ctx.vstack(0, &.{
        ctx.text("Use BitmapIcon.ShowAsMonochrome=\"False\" to display full color icons in the TabViewItem").styled(.{ .apply_style = "BodyTextBlockStyle", .text_wrapping = .wrap_whole_words, .margin = .{ 0, 0, 0, 12 } }),
        e8,
    });
    cards.append(a, ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_color_icons, "header"),
        .example = e8_body,
        .source = sample_def.section(src_color_icons, "xaml"),
        .source_open = s.source_open,
    }, wrap)) catch {};

    const e9_tabs = makeTabs(a, docHeaders(a, "Document ", st.counts[8]), sample_cell, null, &doc_icons);
    const e9_cfg: TabViewConfig = .{
        .selected_index = 0,
        .resources = accent_resources,
        .on_add_tab_button_click = ctx.tabViewAddTabButtonClick("tv9-add", .{ .add = 9 })[0].action,
        .on_tab_close_requested = ctx.tabViewCloseRequested("tv9-close", tv9Close)[0].action,
    };
    const e9 = ctx.tabViewWithTabs(e9_cfg, e9_tabs).styled(.{
        .min_height = 475,
        .margin = .{ -12, -12, -12, -12 },
    });
    cards.append(a, ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_accent, "header"),
        .example = e9,
        .source = sample_def.section(src_accent, "xaml"),
        .source_open = s.source_open,
    }, wrap)) catch {};

    const launch = ctx.button("Click here to launch the sample", .launch_window);
    cards.append(a, ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_windowing, "header"),
        .example = launch,
        .source = sample_def.section(src_windowing, "xaml"),
        .source_open = s.source_open,
    }, wrap)) catch {};

    return model.pageAs(Msg, ctx, s, "TabView", "", cards.items, wrap);
}
