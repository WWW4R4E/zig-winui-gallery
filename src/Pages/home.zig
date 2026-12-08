const std = @import("std");

const zw = @import("zig_winui_reactor");
const view_mod = zw.ui.view;
const RefSlot = zw.ui.ir.RefSlot;
const change_view = zw.ui.adapter.scroll_viewer_change_view;

const home_scroll = @import("../home_scroll_support.zig");
const model = @import("../model.zig");
const View = model.View;
const Style = model.Style;
const Theme = model.Theme;
const nav_data = @import("../nav_data.zig");
pub const Props = @import("../page_components.zig").Props;
const theme_switch = @import("../theme_switch.zig");

fn backVisible(g: home_scroll.Geometry) bool {
    return g.horizontal_offset > 1;
}
fn forwardVisible(g: home_scroll.Geometry) bool {
    return g.scrollable_width > 0 and g.horizontal_offset < g.scrollable_width - 1;
}

const ScrollActionCtx = struct {
    scroller: *RefSlot,
    back: *RefSlot,
    forward: *RefSlot,
    tick: u64 = 0,
    last_tick: u64 = 0,
    dir: i32 = 0,
};
fn scrollEffect(raw: ?*anyopaque) ?*anyopaque {
    const c: *ScrollActionCtx = @ptrCast(@alignCast(raw.?));
    const g = home_scroll.geometryOf(c.scroller.obj);
    home_scroll.setButtonVisible(c.back.obj, backVisible(g));
    home_scroll.setButtonVisible(c.forward.obj, forwardVisible(g));

    if (c.tick != c.last_tick) {
        c.last_tick = c.tick;
        if (c.dir != 0) {
            _ = change_view.changeView(c.scroller, .{
                .horizontal_offset = g.horizontal_offset + @as(f64, @floatFromInt(c.dir)) * g.viewport_width,
            });
        }
    }
    return null;
}

const overlay_corner_radius: view_mod.ThemeRef = Theme.ref("OverlayCornerRadius");

pub const State = struct {
    send: *const fn (model.Msg) void,
    filter: model.read.Text = .{},
    hero_scroll_tick: u64 = 0,
    hero_scroll_dir: i32 = 0,
    recent_scroll_tick: u64 = 0,
    recent_scroll_dir: i32 = 0,
    hero_view_tick: u64 = 0,
    recent_view_tick: u64 = 0,
};

pub const Msg = union(enum) {
    filter_changed: model.read.Text,
    hero_scroll: i32,
    recent_scroll: i32,
    hero_view_changed: void,
    recent_view_changed: void,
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
        .filter_changed => |t| st.filter = t,
        .hero_scroll => |d| {
            st.hero_scroll_dir = d;
            st.hero_scroll_tick +%= 1;
        },
        .recent_scroll => |d| {
            st.recent_scroll_dir = d;
            st.recent_scroll_tick +%= 1;
        },
        .hero_view_changed => st.hero_view_tick +%= 1,
        .recent_view_changed => st.recent_view_tick +%= 1,
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

fn homeFilterPayload(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .filter_changed = model.read.selectorBarTextOf(sender) };
}

fn heroViewChanged(_: model.PayloadSink, _: ?*anyopaque) Msg {
    return .hero_view_changed;
}
fn recentViewChanged(_: model.PayloadSink, _: ?*anyopaque) Msg {
    return .recent_view_changed;
}

fn selectorBarWithIconsSelected(ctx: anytype, cfg: zw.ui.component.SelectorBarConfig, items: []const view_mod.NavItemSpec, index: i32) View {
    var bar = ctx.selectorBarWithIcons(cfg, items);
    switch (bar) {
        .generated => |*g| {
            const a = ctx.arena.allocator();
            const p = a.alloc(@TypeOf(g.props[0]), g.props.len + 1) catch return bar;
            @memcpy(p[0..g.props.len], g.props);
            p[g.props.len] = .{
                .slot = zw.ui.generated_controls.Prop.selector_bar.selected_item,
                .value = .{ .flag = index },
            };
            g.props = p;
        },
        else => {},
    }
    return bar;
}

const github_icon_path = "M48.854 0C21.839 0 0 22 0 49.217c0 21.756 13.993 40.172 33.405 46.69 2.427.49 3.316-1.059 3.316-2.362 0-1.141-.08-5.052-.08-9.127-13.59 2.934-16.42-5.867-16.42-5.867-2.184-5.704-5.42-7.17-5.42-7.17-4.448-3.015.324-3.015.324-3.015 4.934.326 7.523 5.052 7.523 5.052 4.367 7.496 11.404 5.378 14.235 4.074.404-3.178 1.699-5.378 3.074-6.6-10.839-1.141-22.243-5.378-22.243-24.283 0-5.378 1.94-9.778 5.014-13.2-.485-1.222-2.184-6.275.486-13.038 0 0 4.125-1.304 13.426 5.052a46.97 46.97 0 0 1 12.214-1.63c4.125 0 8.33.571 12.213 1.63 9.302-6.356 13.427-5.052 13.427-5.052 2.67 6.763.97 11.816.485 13.038 3.155 3.422 5.015 7.822 5.015 13.2 0 18.905-11.404 23.06-22.324 24.283 1.78 1.548 3.316 4.481 3.316 9.126 0 6.6-.08 11.897-.08 13.526 0 1.304.89 2.853 3.316 2.364 19.412-6.52 33.405-24.935 33.405-46.691C97.707 22 75.788 0 48.854 0z";

pub const Sample = struct {
    title: []const u8,
    subtitle: []const u8,
    page_tag: []const u8,
    image: []const u8 = "",
    experimental: bool = false,
};

pub fn sampleFromTag(tag: []const u8) ?Sample {
    const d = nav_data.data();
    for (d.special) |g| {
        for (g.items) |it| {
            if (std.mem.eql(u8, it.tag, tag)) return .{
                .title = it.label,
                .subtitle = it.subtitle,
                .page_tag = it.tag,
                .image = it.image,
                .experimental = it.experimental,
            };
        }
    }
    for (d.normal) |g| {
        for (g.items) |it| {
            if (std.mem.eql(u8, it.tag, tag)) return .{
                .title = it.label,
                .subtitle = it.subtitle,
                .page_tag = it.tag,
                .image = it.image,
                .experimental = it.experimental,
            };
        }
    }
    return null;
}

const visited_tags = [_][]const u8{ "button", "check_box", "combo_box", "slider", "progress_bar" };
const added_tags = [_][]const u8{ "selector_bar", "info_bar", "text_box", "toggle_switch", "radio_button", "grid" };

const section_style: Style = .{
    .font_size = 16,
    .font_weight = 600,
    .heading_level = 2,
    .foreground = .{ .theme = Theme.primary_text },
};

fn experimentalBand(ctx: anytype) View {
    return ctx.border(ctx.text("Experimental").styled(.{
        .apply_style = "CaptionTextBlockStyle",
        .font_size = 12,
        .text_wrapping = .wrap,
        .text_trimming = .character_ellipsis,
        .h_align = .center,
        .foreground = .{ .theme = Theme.ref("SystemFillColorCautionBrush") },
    }), .{}).styled(.{
        .margin = .{ -8, -8, -8, -8 },
        .padding = .{ 8, 4, 8, 4 },
        .background = .{ .theme = Theme.ref("SystemFillColorCautionBackgroundBrush") },
        .corner_radius = .{ 0, 0, 7, 7 },
        .v_align = .bottom,
        .h_align = .stretch,
    });
}

fn cardBody(ctx: anytype, grid: View, experimental: bool) View {
    if (!experimental) return grid;
    return ctx.gridTemplate("*", "*", &.{
        grid.at(0, 0),
        experimentalBand(ctx).at(0, 0),
    });
}

pub fn sampleCardKeyed(ctx: anytype, s: *const model.State, sample: Sample, _: []const u8) View {
    const img: View = if (s.assets_base.len != 0 and sample.image.len != 0)
        ctx.image(ctx.fmt("{s}ControlImages/{s}", .{ s.assets_base, sample.image })).styled(.{
            .width = 32,
            .margin = .{ 8, 12, 16, 0 },
            .image_stretch = .uniform,
            .v_align = .top,
        }).cell(.{ .row = 0, .row_span = 2, .column = 0 })
    else
        ctx.text("").styled(.{ .width = 32 }).cell(.{ .row = 0, .row_span = 2, .column = 0 });
    const title = ctx.text(sample.title).styled(.{
        .font_size = 14,
        .font_weight = 600,
        .foreground = .{ .theme = Theme.primary_text },
        .margin = .{ 0, 12, 0, 0 },
        .v_align = .bottom,
        .text_wrapping = .no_wrap,
        .text_trimming = .character_ellipsis,
    }).cell(.{ .row = 0, .column = 1 });
    const subtitle = ctx.text(sample.subtitle).styled(.{
        .font_size = 12,
        .foreground = .{ .theme = Theme.secondary_text },
        .text_wrapping = .wrap,
        .text_trimming = .word_ellipsis,
        .tool_tip = sample.subtitle,
        .v_align = .top,
    }).cell(.{ .row = 1, .column = 1 });
    const cols = [_]view_mod.GridLength{
        .{ .auto = {} },
        .{ .star = 1 },
        .{ .auto = {} },
    };
    const rows = [_]view_mod.GridLength{
        .{ .auto = {} },
        .{ .star = 1 },
    };
    var content = std.ArrayListUnmanaged(View).empty;
    const a = ctx.arena.allocator();
    content.append(a, img) catch {};
    content.append(a, title) catch {};
    content.append(a, subtitle) catch {};
    const grid = ctx.grid(&rows, &cols, content.items);

    const route = nav_data.indexOfTag(sample.page_tag) orelse 0;
    const narrow = model.isNarrow(s);
    const ClickMsg = @typeInfo(@TypeOf(@field(@TypeOf(ctx.*), "buttonWith"))).@"fn".param_types[2].?;
    const ClickPayload = @typeInfo(ClickMsg).optional.child;
    const click: ClickMsg = if (ClickPayload == model.Msg)
        .{ .navigate = route }
    else
        @as(ClickPayload, .{ .root = .{ .navigate = route } });
    return ctx.buttonWith(cardBody(ctx, grid, sample.experimental), click).styled(.{
        .width = if (narrow) null else 300,
        .height = if (narrow) 120 else 96,
        .background = .{ .theme = Theme.control_background },
        .border_thickness = .{ 1, 1, 1, 1 },
        .border_brush = .{ .theme = Theme.ref("CardStrokeColorDefaultBrush") },
        .corner_radius_ref = overlay_corner_radius,
        .padding = .{ 8, 8, 8, 8 },
        .horizontal_content_alignment = .stretch,
        .vertical_content_alignment = .stretch,
    });
}

fn homeCardCell(
    app: *anyopaque,
    _: i32,
    tag: []const u8,
    _: std.mem.Allocator,
    vctx: *anyopaque,
    _: view_mod.CellPayload,
) anyerror!View {
    const s: *const model.State = @ptrCast(@alignCast(app));
    const ctx: *zw.ui.component.ViewCtx(void) = @ptrCast(@alignCast(vctx));
    const sample = sampleFromTag(tag) orelse return .empty;

    const img: View = if (s.assets_base.len != 0 and sample.image.len != 0)
        ctx.image(ctx.fmt("{s}ControlImages/{s}", .{ s.assets_base, sample.image })).styled(.{
            .width = 32,
            .margin = .{ 8, 12, 16, 0 },
            .image_stretch = .uniform,
            .v_align = .top,
        }).cell(.{ .row = 0, .row_span = 2, .column = 0 })
    else
        ctx.text("").styled(.{ .width = 32 }).cell(.{ .row = 0, .row_span = 2, .column = 0 });
    const title = ctx.text(sample.title).styled(.{
        .font_size = 14,
        .font_weight = 600,
        .foreground = .{ .theme = Theme.primary_text },
        .margin = .{ 0, 12, 0, 0 },
        .v_align = .bottom,
        .text_wrapping = .no_wrap,
        .text_trimming = .character_ellipsis,
    }).cell(.{ .row = 0, .column = 1 });
    const subtitle = ctx.text(sample.subtitle).styled(.{
        .font_size = 12,
        .foreground = .{ .theme = Theme.secondary_text },
        .text_wrapping = .wrap,
        .text_trimming = .word_ellipsis,
        .tool_tip = sample.subtitle,
        .v_align = .top,
    }).cell(.{ .row = 1, .column = 1 });
    const cols = [_]view_mod.GridLength{
        .{ .auto = {} },
        .{ .star = 1 },
        .{ .auto = {} },
    };
    const rows = [_]view_mod.GridLength{
        .{ .auto = {} },
        .{ .star = 1 },
    };
    var content = std.ArrayListUnmanaged(View).empty;
    const a = ctx.arena.allocator();
    content.append(a, img) catch {};
    content.append(a, title) catch {};
    content.append(a, subtitle) catch {};
    return cardBody(ctx, ctx.grid(&rows, &cols, content.items), sample.experimental).styled(.{
        .width = if (model.isNarrow(s)) null else 300,
        .height = if (model.isNarrow(s)) 120 else 96,
        .background = .{ .theme = Theme.control_background },
        .border_thickness = .{ 1, 1, 1, 1 },
        .border_brush = .{ .theme = Theme.ref("CardStrokeColorDefaultBrush") },
        .corner_radius_ref = overlay_corner_radius,
        .padding = .{ 8, 8, 8, 8 },
    });
}

fn homeCardCellFallback(_: *anyopaque, _: i32, tag: []const u8, arena: std.mem.Allocator) anyerror!View {
    return zw.ui.factories.text(try arena.dupe(u8, tag));
}

fn homeCardClick(_: model.PayloadSink, _: ?*anyopaque, args: ?*anyopaque) Msg {
    const tag = model.read.itemClickTextOf(args);
    const route = nav_data.indexOfTag(tag.slice()) orelse 0;
    return .{ .root = .{ .navigate = route } };
}

fn sampleGridView(ctx: anytype, s: *const model.State, tags: []const []const u8, key: []const u8) View {
    const builder: zw.ui.view.CellBuilder = .{
        .ctx = @ptrCast(@constCast(s)),
        .build = homeCardCellFallback,
        .build_ex = homeCardCell,
    };
    return ctx.gridView(.{
        .items = tags,
        .item_template = builder,
        .selection_mode = .none,
        .is_item_click_enabled = true,
        .on_item_click = ctx.payloadArgs(key, homeCardClick),
    }).styled(.{ .h_align = .stretch });
}

pub fn sampleGridViewAs(comptime PageMsg: type, ctx: anytype, s: *const model.State, tags: []const []const u8, key: []const u8) View {
    const builder: zw.ui.view.CellBuilder = .{
        .ctx = @ptrCast(@constCast(s)),
        .build = homeCardCellFallback,
        .build_ex = homeCardCell,
    };
    const Click = struct {
        fn fill(_: model.PayloadSink, _: ?*anyopaque, args: ?*anyopaque) PageMsg {
            const tag = model.read.itemClickTextOf(args);
            const route = nav_data.indexOfTag(tag.slice()) orelse 0;
            return .{ .root = .{ .navigate = route } };
        }
    };
    return ctx.gridView(.{
        .items = tags,
        .item_template = builder,
        .selection_mode = .none,
        .is_item_click_enabled = true,
        .on_item_click = ctx.payloadArgs(key, Click.fill),
    }).styled(.{ .h_align = .stretch });
}

fn cardRow(ctx: anytype, s: *const model.State, tags: []const []const u8) View {
    return sampleGridView(ctx, s, tags, "home-visited-grid");
}

fn cardStrip(ctx: anytype, s: *const model.State, tags: []const []const u8) View {
    return sampleGridView(ctx, s, tags, "home-added-grid");
}

fn tile(ctx: anytype, s: *const model.State, image_name: ?[]const u8, image_ref: ?view_mod.ThemeRef, glyph: []const u8, path_data: ?[]const u8, title: []const u8, description: []const u8, link: []const u8) View {
    const source: View = if (image_ref) |ref| blk: {
        break :blk ctx.image("").styled(.{
            .image_source_ref = ref,
            .height = 36,
            .image_stretch = .uniform,
            .h_align = .left,
            .v_align = .top,
        });
    } else if (image_name) |name| blk: {
        const uri = ctx.fmt("{s}{s}", .{ s.assets_base, name });
        break :blk ctx.image(uri).styled(.{
            .height = 36,
            .image_stretch = .uniform,
            .h_align = .left,
            .v_align = .top,
        });
    } else if (path_data) |data| ctx.viewbox(ctx.pathIcon(.{ .data = data }).styled(.{
        .foreground = .{ .theme = Theme.ref("TextFillColorPrimaryBrush") },
    }), .{}).styled(.{
        .height = 36,
        .width = 36,
        .h_align = .left,
        .v_align = .top,
    }) else ctx.fontIcon(.{ .glyph = glyph, .font_size = 24 }).styled(.{
        .margin = .{ 0, 8, 0, 0 },
        .h_align = .left,
        .v_align = .top,
        .foreground = .{ .theme = Theme.ref("TextFillColorPrimaryBrush") },
    });
    const text_stack = ctx.vstack(4, &.{
        ctx.text(title).styled(.{
            .apply_style = "BodyStrongTextBlockStyle",
            .foreground = .{ .theme = Theme.ref("TextFillColorPrimaryBrush") },
        }),
        ctx.text(description).styled(.{
            .apply_style = "CaptionTextBlockStyle",
            .foreground = .{ .theme = Theme.ref("TextFillColorSecondaryBrush") },

            .text_wrapping = .wrap,
        }),
    }).cell(.{ .row = 1 });
    var inner = ctx.gridTemplate("36 *", "*", &.{
        source,
        ctx.fontIcon(.{ .glyph = "\u{E8A7}", .font_size = 14 }).styled(.{
            .margin = .{ -12, -12, -12, -12 },
            .h_align = .right,
            .v_align = .bottom,
            .foreground = .{ .theme = Theme.ref("TextFillColorSecondaryBrush") },
        }).cell(.{ .row = 0, .row_span = 3 }),
        text_stack,
    });
    inner.grid.row_spacing = 16;

    const inner_styled = inner.styled(.{
        .width = 232,
        .height = 172,
        .padding = .{ 24, 24, 24, 24 },
        .v_align = .stretch,
    });
    const hyperlink = ctx.generatedWithChildren(zw.ui.generated_controls.Desc.hyperlink_button, &.{
        .{ .slot = 0, .value = .{ .text = link } },
    }, &.{
        .{ .slot = 0, .view = ctx.child(inner_styled) },
    }).styled(.{
        .padding = .{ -1, -1, -1, -1 },
        .h_align = .stretch,
        .v_align = .stretch,

        .corner_radius_ref = overlay_corner_radius,
    });
    return ctx.border(hyperlink, .{}).styled(.{
        .width = 232,
        .height = 172,

        .background = .{ .theme = Theme.ref("AcrylicBackgroundFillColorDefaultBrush") },
        .border_brush = .{ .theme = Theme.ref("SurfaceStrokeColorFlyoutBrush") },
        .corner_radius = .{ 8, 8, 8, 8 },
    });
}

fn horizontalScrollContainer(ctx: anytype, content: View, height: f64, scroller_ref: *RefSlot, back_ref: *RefSlot, forward_ref: *RefSlot, back_msg: Msg, forward_msg: Msg, view_changed: zw.ui.view.Action) View {
    const inner = ctx.border(content, .{}).styled(.{ .margin = .{ 36, 0, 36, 0 } });
    const scroller = ctx.ref(ctx.scrollViewerFull(inner, .{
        .scroll_horizontal_bar = .hidden,
        .scroll_vertical_bar = .hidden,
        .on_view_changed = view_changed,
    }).styled(.{
        .height = height,
        .scroll_horizontal_mode = .enabled,
        .scroll_vertical_mode = .disabled,
    }), scroller_ref);
    const btn_style: Style = .{
        .width = 16,
        .height = 38,
        .background = .{ .theme = Theme.ref("FlipViewNextPreviousButtonBackground") },
        .border_thickness = .{ 1, 1, 1, 1 },
        .border_brush = .{ .theme = Theme.ref("FlipViewNextPreviousButtonBorderBrush") },
        .corner_radius = .{ 4, 4, 4, 4 },
        .padding = .{ 0, 0, 0, 0 },
        .v_align = .center,
    };
    var back_style = btn_style;
    back_style.margin = .{ 8, -16, 0, 0 };
    back_style.h_align = .left;

    back_style.visibility = .collapsed;
    const back = ctx.ref(ctx.buttonWith(
        ctx.fontIcon(.{ .glyph = "\u{EDD9}", .font_size = 12 }).styled(.{ .foreground = .{ .theme = Theme.ref("ButtonForeground") } }),
        back_msg,
    ).styled(back_style), back_ref);
    var forward_style = btn_style;
    forward_style.margin = .{ 0, -16, 8, 0 };
    forward_style.h_align = .right;
    const forward = ctx.ref(ctx.buttonWith(
        ctx.fontIcon(.{ .glyph = "\u{EDDA}", .font_size = 12 }).styled(.{ .foreground = .{ .theme = Theme.ref("ButtonForeground") } }),
        forward_msg,
    ).styled(forward_style), forward_ref);
    return ctx.gridTemplate("*", "*", &.{
        scroller,
        back,
        forward,
    });
}

fn heroHeader(ctx: anytype, s: *const model.State, hero_ref: *RefSlot, back_ref: *RefSlot, forward_ref: *RefSlot, hero_back: Msg, hero_forward: Msg, hero_vc: zw.ui.view.Action) View {
    const dark = theme_switch.windowDark();
    const hero_floor: u32 = if (dark) 0xFF020B20 else 0xFFD5DBE3;
    const hero_opacity: f64 = if (dark) 0.8 else 0.9;
    const hero_image: View = if (s.assets_base.len != 0)
        ctx.image(ctx.fmt("{s}GalleryHeaderImage.png", .{s.assets_base})).styled(.{
            .opacity = hero_opacity,
            .image_stretch = .uniform_to_fill,
            .h_align = .stretch,
            .v_align = .stretch,
        })
    else
        ctx.vstack(0, &.{});
    const image_grid = ctx.gridTemplate("*", "*", &.{
        hero_image,
    }).styled(.{
        .height = 500,
        .margin = .{ 0, -100, 0, 0 },
        .background = .{ .solid = hero_floor },
    });

    const hero = ctx.gridTemplate("*", "*", &.{
        image_grid,
    }).styled(.{
        .height = 400,
        .background = .{ .solid = hero_floor },
        .clip = .{ .x = 0, .y = 0, .width = 100000, .height = 400 },
    }).cell(.{ .row = 0, .row_span = 3 });

    const version_row = ctx.hstack(8, &.{
        ctx.text("Windows App SDK 2.6.5.0").styled(.{
            .v_align = .center,
            .foreground = .{ .theme = Theme.primary_text },
        }),
    });

    const overlay = ctx.vstack(0, &.{
        version_row,
        ctx.text("WinUI Gallery").styled(.{
            .font_size = 40,
            .font_weight = 600,
            .heading_level = 1,
            .foreground = .{ .theme = Theme.primary_text },
        }),
    }).styled(.{ .margin = .{ 36, 48, 0, 0 }, .v_align = .center }).cell(.{ .row = 0 });

    const store_icon = Theme.ref("StoreIcon");
    const tiles = [_]View{
        tile(ctx, s, "HomeHeaderTiles/Header-WinUI.png", null, "", null, "Getting started", "Get started with WinUI and explore detailed documentation.", "https://aka.ms/winui-getstarted"),
        tile(ctx, s, "HomeHeaderTiles/Header-WindowsDesign.png", null, "", null, "Design", "Guidelines and toolkits for creating stunning WinUI experiences.", "https://learn.microsoft.com/windows/apps/design/"),
        tile(ctx, s, null, null, "", github_icon_path, "WinUI on GitHub", "Explore the WinUI source code and repository.", "https://github.com/microsoft/microsoft-ui-xaml"),
        tile(ctx, s, "HomeHeaderTiles/Header-Toolkit.png", null, "", null, "Community Toolkit", "A collection of helper functions, controls, and app services.", "https://apps.microsoft.com/store/detail/windows-community-toolkit-sample-app/9NBLGGH4TLCQ"),
        tile(ctx, s, null, null, "\u{E943}", null, "Code samples", "Find samples that demonstrate specific tasks, features, and APIs.", "https://learn.microsoft.com/windows/apps/get-started/samples"),
        tile(ctx, s, null, store_icon, "", null, "Partner Center", "Upload your app to the Store.", "https://developer.microsoft.com/windows/"),
    };
    const tile_strip = horizontalScrollContainer(ctx, ctx.hstack(12, &tiles), 172, hero_ref, back_ref, forward_ref, hero_back, hero_forward, hero_vc).styled(.{
        .margin = .{ 0, 56, 0, 0 },
    }).cell(.{ .row = 2 });

    return ctx.gridTemplate("auto auto *", "*", &.{ hero, overlay, tile_strip });
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const s = p.g;

    const hero_ref = ctx.useRef(?*RefSlot, "home-hero-scroll-ref", null);
    if (hero_ref.value == null) hero_ref.value = ctx.elementRef();
    const hero_back_ref = ctx.useRef(?*RefSlot, "home-hero-back-ref", null);
    if (hero_back_ref.value == null) hero_back_ref.value = ctx.elementRef();
    const hero_fwd_ref = ctx.useRef(?*RefSlot, "home-hero-fwd-ref", null);
    if (hero_fwd_ref.value == null) hero_fwd_ref.value = ctx.elementRef();
    const hero_effect = ctx.useRef(ScrollActionCtx, "home-hero-scroll-ctx", .{ .scroller = undefined, .back = undefined, .forward = undefined });
    hero_effect.value.scroller = hero_ref.value.?;
    hero_effect.value.back = hero_back_ref.value.?;
    hero_effect.value.forward = hero_fwd_ref.value.?;
    hero_effect.value.tick = st.hero_scroll_tick;
    hero_effect.value.dir = st.hero_scroll_dir;

    ctx.useEffect("home-hero-scroll", st.hero_scroll_tick +% st.hero_view_tick +% p.tick, @ptrCast(&hero_effect.value), scrollEffect, null);
    const hero_back: Msg = .{ .hero_scroll = -1 };
    const hero_forward: Msg = .{ .hero_scroll = 1 };
    const hero_vc = ctx.payload("home-hero-vc", heroViewChanged);

    const header = heroHeader(ctx, s, hero_ref.value.?, hero_back_ref.value.?, hero_fwd_ref.value.?, hero_back, hero_forward, hero_vc);

    const filter_items = [_]view_mod.NavItemSpec{
        .{ .header = "Recent", .key = "Recent", .icon = .{ .kind = .symbol, .value = "Clock" }, .apply_style = "TokenViewSelectorBarItemStyle" },
        .{ .header = "Favorites", .key = "Favorites", .icon = .{ .kind = .symbol, .value = "Favorite" }, .apply_style = "TokenViewSelectorBarItemStyle" },
    };
    const filter = selectorBarWithIconsSelected(ctx, .{
        .on_change = ctx.payload("home-filter", homeFilterPayload),
    }, &filter_items, 0).styled(.{
        .apply_style = "TokenViewSelectorBarStyle",
        .h_align = .center,
        .margin = .{ 36, 24, 0, 16 },
    });
    const is_favorites = std.mem.eql(u8, st.filter.slice(), "Favorites");

    const content: View = if (is_favorites) blk: {
        break :blk ctx.vstack(0, &.{
            ctx.image(ctx.fmt("{s}ControlImages/RatingControl.png", .{s.assets_base})).styled(.{
                .height = 36,
                .h_align = .center,
            }),
            ctx.text("No favorites yet").styled(.{
                .margin = .{ 0, 8, 0, 8 },
                .font_size = 14,
                .font_weight = 600,
                .foreground = .{ .theme = Theme.primary_text },
                .h_align = .center,
            }),
            ctx.text("Favorite samples by clicking the star icon on the sample page.").styled(.{
                .foreground = .{ .theme = Theme.secondary_text },
                .text_alignment = .center,
                .h_align = .center,
            }),
        }).styled(.{ .margin = .{ 24, 36, 24, 36 } });
    } else blk: {
        const recent_ref = ctx.useRef(?*RefSlot, "home-recent-scroll-ref", null);
        if (recent_ref.value == null) recent_ref.value = ctx.elementRef();
        const recent_back_ref = ctx.useRef(?*RefSlot, "home-recent-back-ref", null);
        if (recent_back_ref.value == null) recent_back_ref.value = ctx.elementRef();
        const recent_fwd_ref = ctx.useRef(?*RefSlot, "home-recent-fwd-ref", null);
        if (recent_fwd_ref.value == null) recent_fwd_ref.value = ctx.elementRef();
        const recent_effect = ctx.useRef(ScrollActionCtx, "home-recent-scroll-ctx", .{ .scroller = undefined, .back = undefined, .forward = undefined });
        recent_effect.value.scroller = recent_ref.value.?;
        recent_effect.value.back = recent_back_ref.value.?;
        recent_effect.value.forward = recent_fwd_ref.value.?;
        recent_effect.value.tick = st.recent_scroll_tick;
        recent_effect.value.dir = st.recent_scroll_dir;
        ctx.useEffect("home-recent-scroll", st.recent_scroll_tick +% st.recent_view_tick +% p.tick, @ptrCast(&recent_effect.value), scrollEffect, null);
        const recent_vc = ctx.payload("home-recent-vc", recentViewChanged);
        const strip = horizontalScrollContainer(
            ctx,
            cardRow(ctx, s, &visited_tags),
            if (model.isNarrow(s)) 120 else 96,
            recent_ref.value.?,
            recent_back_ref.value.?,
            recent_fwd_ref.value.?,
            .{ .recent_scroll = -1 },
            .{ .recent_scroll = 1 },
            recent_vc,
        ).styled(.{ .margin = .{ -36, 0, -36, 12 } });
        break :blk ctx.vstack(12, &.{
            ctx.text("Recently visited").styled(section_style),
            strip,
            ctx.text("Recently added or updated").styled(section_style),
            cardStrip(ctx, s, &added_tags),
        }).styled(.{ .margin = .{ 36, 0, 36, 36 } });
    };

    const page = ctx.vstack(0, &.{ header, filter, content });
    return ctx.scrollViewer(page).styled(.{ .scroll_vertical_bar = .auto, .corner_radius = .{ 0, 0, 0, 0 } });
}
