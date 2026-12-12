const std = @import("std");

const zw = @import("zig_winui_reactor");
pub const View = zw.ui.view.View;
pub const RefSlot = zw.ui.ir.RefSlot;
pub const Style = zw.ui.view.Style;
pub const GridLength = zw.ui.view.GridLength;
pub const Theme = zw.ui.view.Theme;
pub const MenuItemSpec = zw.ui.view.MenuItemSpec;
pub const read = zw.ui.read;
pub const PayloadSink = zw.ui.component.PayloadSink;
pub const Click = zw.ui.factories.Click;
pub const factories = zw.ui.factories;
pub const CheckState = zw.ui.view.CheckState;
pub const gen_enums = zw.ui.generated_controls;

const nav_data = @import("nav_data.zig");
const page_shell = @import("page_shell.zig");

pub const State = struct {
    render_tick: u64 = 0,
    progress: f64 = 0,
    image_uri: []const u8 = "",
    assets_base: []const u8 = "",
    icon_uri: []const u8 = "",
    title_search: read.Text = .{},
    title_search_focus_gen: u64 = 0,
    search_query: read.Text = .{},
    nav: NavHandle,
    nav_epoch: u64 = 0,
    source_open: bool = false,
    theme_dark: bool = false,
    nv_settings_visible: bool = true,
    app_theme: AppTheme = .system,
    favorites: std.ArrayListUnmanaged([]const u8) = .empty,
    copy_link_success: bool = false,
    copy_link_success_gen: u64 = 0,
    window_width: f64 = 1200,
    backdrop_kind: i32 = 0,
    cd_result_0: []const u8 = "",
    cd_result_1: []const u8 = "",
    sp_single_result: []const u8 = "No file picked",
    sp_commit_single: read.Text = read.Text.fromSlice("Pick File"),
    sp_commit_multi: read.Text = read.Text.fromSlice("Pick Files"),
    sp_commit_save: read.Text = read.Text.fromSlice("Save File"),
    sp_commit_folder: read.Text = read.Text.fromSlice("Pick Folder"),
    sp_file_name: read.Text = read.Text.fromSlice("NewDocument"),
    sp_folder_path: read.Text = .{},
    sp_file_type_single: i32 = 0,
    sp_file_type_multi: i32 = 0,
    sp_location_single: i32 = 0,
    sp_location_multi: i32 = 0,
    sp_location_save: i32 = 0,
    sp_location_folder: i32 = 0,
    sp_view_single: i32 = 0,
    sp_view_multi: i32 = 0,
    sp_view_folder: i32 = 0,
    sp_default_ext: i32 = 0,
    sp_txt_checked: bool = false,
    sp_json_checked: bool = false,
    sp_xml_checked: bool = false,
};

pub const AppBarToggleWhich = enum { shuffle, bitmap, font, path };

pub const AppTheme = enum { light, dark, system };

pub const narrow_breakpoint: f64 = 640;

pub fn isNarrow(s: *const State) bool {
    return s.window_width < narrow_breakpoint;
}

pub const ImagePasteStatus = enum { ok, no_bitmap, failed };

pub const Msg = union(enum) {
    window_resized: f64,
    title_search_changed: read.Text,
    title_search_focus: read.AcceleratorSnapshot,
    search_results: read.Text,
    slid: f64,
    navigate: u8,
    nav_noop,
    toggle_source,
    toggle_theme,
    nv_settings_visible: bool,
    app_theme_changed: i32,
    app_theme_system: zw.ui.theme.ColorScheme,
    copy_link: []const u8,
    copy_link_success_hide: u64,
    toggle_favorite: []const u8,
    copy_button_click: []const u8,
    cd_result: struct { tag: u8, result: i32 },
    cb_copy_clicked: u64,
    cb_paste_result: ?[]const u8,
    cb_copy_confirm_hide: u64,
    cb_content_changed,
    cb_files_picked: ?[]const u8,
    cb_files_paths_picked: ?[]const []const u8,
    cb_image_paste_result: ImagePasteStatus,
    cb_image_copy_result: bool,
    cb_files_copy_result: usize,
    cb_files_paste_result: ?[]const []const u8,
    cb_history_options: zw.ui.clipboard.HistoryOptions,
    cb_requested_operation: i32,
    sp_multi_picked: []const u8,
    sp_thumb_size_result: zw.ui.clipboard.BitmapSize,
    sp_pick_single,
    sp_picked: struct { which: PickTarget, path: ?[]const u8 },
};

pub const PickTarget = enum { single, multi, save, folder, thumb, suggested_folder, cb_files, rtf_open, rtf_save };

pub const reb_sample_formula =
    "<mml:math xmlns:mml=\"http://www.w3.org/1998/Math/MathML\" display=\"block\">\r\n" ++
    "  <mml:mi mathcolor=\"#000000\">x</mml:mi>\r\n" ++
    "  <mml:mo mathcolor=\"#000000\">\u{2208}</mml:mo>\r\n" ++
    "  <mml:mi mathcolor=\"#000000\">P</mml:mi>\r\n" ++
    "  <mml:mfenced>\r\n" ++
    "    <mml:mrow>\r\n" ++
    "      <mml:mi mathcolor=\"#000000\">A</mml:mi>\r\n" ++
    "    </mml:mrow>\r\n" ++
    "  </mml:mfenced>\r\n" ++
    "  <mml:mo mathcolor=\"#000000\">\u{2194}</mml:mo>\r\n" ++
    "  <mml:mi mathcolor=\"#000000\">x</mml:mi>\r\n" ++
    "  <mml:mo mathcolor=\"#000000\">\u{2286}</mml:mo>\r\n" ++
    "  <mml:mi mathcolor=\"#000000\">A</mml:mi>\r\n" ++
    "</mml:math>";

pub const VCtx = zw.ui.component.ViewCtx(Msg);

pub const Route = u8;
pub const NavHandle = zw.ui.navigation.Handle(Route);

fn routeEqual(a: Route, b: Route) bool {
    return a == b;
}
fn routeKey(route: Route) []const u8 {
    const tags = nav_data.data().page_tags;
    return if (route < tags.len) tags[route] else "";
}
pub fn routeFromTag(tag: []const u8) ?Route {
    if (std.mem.eql(u8, tag, zw.ui.ir.nav_settings_tag))
        return nav_data.indexOfTag("settings");
    return nav_data.indexOfTag(tag);
}
pub fn navTagReader(_: PayloadSink, _: ?*anyopaque, args: ?*anyopaque) read.Text {
    return read.navInvokedTagOf(args);
}

pub fn initNav(allocator: std.mem.Allocator) NavHandle {
    return NavHandle.init(.{
        .allocator = allocator,
        .initial = 0,
        .equal = routeEqual,
        .key = routeKey,
        .from_tag = routeFromTag,
    });
}

fn navigateTo(s: *State, route: Route) void {
    s.nav_epoch +%= 1;
    _ = s.nav.navigate(route, .{});
}

pub const combo_items = [_][]const u8{ "Fluent 浅色", "Fluent 深色", "自定义蓝", "自定义绿" };

fn assetUri(allocator: std.mem.Allocator, name: []const u8) ![]const u8 {
    return std.fmt.allocPrint(allocator, "ms-appx:///{s}", .{name});
}

fn exeDirUri(allocator: std.mem.Allocator) ![]const u8 {
    _ = allocator;
    return "ms-appx:///";
}

pub fn create(_: void, _: *anyopaque) !State {
    const allocator = std.heap.page_allocator;
    const uri = assetUri(allocator, "gallery-sample.png") catch "";
    @import("theme_switch.zig").initFromApplication();
    return .{
        .nav = initNav(allocator),
        .image_uri = uri,
        .assets_base = exeDirUri(allocator) catch "",
        .icon_uri = assetUri(allocator, "GalleryIcon.ico") catch "",
        .theme_dark = @import("theme_switch.zig").isDark(),
    };
}

pub fn update(s: *State, msg: Msg, _: *anyopaque) void {
    switch (msg) {
        .toggle_theme => {
            s.theme_dark = !s.theme_dark;
            @import("theme_switch.zig").setDark(s.theme_dark);
        },
        .nv_settings_visible => |v| s.nv_settings_visible = v,
        .app_theme_changed => |v| {
            s.app_theme = switch (v) {
                0 => .light,
                1 => .dark,
                else => .system,
            };
        },
        .app_theme_system => {},
        .toggle_favorite => |uid| {
            var found: ?usize = null;
            for (s.favorites.items, 0..) |f, i| {
                if (std.mem.eql(u8, f, uid)) {
                    found = i;
                    break;
                }
            }
            if (found) |i| {
                _ = s.favorites.orderedRemove(i);
            } else {
                s.favorites.append(std.heap.page_allocator, uid) catch {};
            }
        },
        .copy_link_success_hide => |gen| {
            if (gen == s.copy_link_success_gen) s.copy_link_success = false;
        },
        .window_resized => |w| {
            s.window_width = w;
        },
        .title_search_changed => |t| s.title_search = t,
        .title_search_focus => |snap| {
            _ = snap;
            s.title_search_focus_gen +%= 1;
        },
        .search_results => |q| {
            s.search_query = q;
            if (nav_data.indexOfTag("search_results")) |i| navigateTo(s, i);
        },
        .slid => |v| s.progress = v,
        .navigate => |i| navigateTo(s, i),
        .nav_noop => {},
        .toggle_source => s.source_open = !s.source_open,
        .cd_result => |r| {
            const text: []const u8 = if (r.tag == 0)
                switch (r.result) {
                    1 => "User saved their work",
                    2 => "User did not save their work",
                    else => "User cancelled the dialog",
                }
            else switch (r.result) {
                1 => "User replaced the file",
                2 => "User kept the file",
                else => "User cancelled the dialog",
            };
            if (r.tag == 0) s.cd_result_0 = text else s.cd_result_1 = text;
        },
        .sp_picked => |r| {
            const a = std.heap.page_allocator;
            if (r.which == .single) {
                s.sp_single_result = if (r.path) |p|
                    std.fmt.allocPrint(a, "Picked: {s}", .{p}) catch "Picked"
                else
                    "No file selected.";
            }
            if (r.path) |p| a.free(p);
        },
        .cb_copy_clicked, .cb_paste_result, .cb_copy_confirm_hide, .cb_content_changed, .cb_files_picked, .cb_files_paths_picked, .cb_image_paste_result, .cb_image_copy_result, .cb_files_copy_result, .cb_files_paste_result, .cb_history_options, .cb_requested_operation, .sp_multi_picked, .sp_thumb_size_result, .sp_pick_single, .copy_button_click, .copy_link => {},
    }
}

pub fn makeTitleSearch(text: []const u8) Msg {
    return .{ .title_search_changed = read.Text.fromSlice(text) };
}

pub fn makeSlid(v: f64) Msg {
    return .{ .slid = v };
}

pub const appThemeMsg = struct {
    fn make(i: i32) Msg {
        return .{ .app_theme_changed = i };
    }
}.make;

pub fn makeAppThemeSystem(scheme: zw.ui.theme.ColorScheme) Msg {
    return .{ .app_theme_system = scheme };
}

pub fn formatFiletimeDate(buf: []u8, ticks: i64) []const u8 {
    if (ticks <= 0) return "(none)";
    const unix_secs: i64 = @divFloor(ticks, 10_000_000) - 11_644_473_600;
    if (unix_secs < 0) return "(before 1970)";
    const es = std.time.epoch.EpochSeconds{ .secs = @intCast(unix_secs) };
    const yd = es.getEpochDay().calculateYearDay();
    const md = yd.calculateMonthDay();
    return std.fmt.bufPrint(buf, "{d:0>4}-{d:0>2}-{d:0>2}", .{
        yd.year,
        md.month.numeric(),
        @as(u32, md.day_index) + 1,
    }) catch "(date)";
}
pub const swatch_colors = [_]u32{
    0xFFFF0000, 0xFFFFA500, 0xFFFFFF00, 0xFF008000,
    0xFF0000FF, 0xFF4B0082, 0xFFEE82EE, 0xFF808080,
};
pub fn nbProgressPayload(_: PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .slid = zw.ui.read.numberBoxValueOf(sender) };
}

fn radioIdx(tag: anytype) *const fn (PayloadSink, ?*anyopaque) Msg {
    return struct {
        fn fill(_: PayloadSink, sender: ?*anyopaque) Msg {
            const idx = read.radioButtonsSelectedIndexOf(sender) orelse -1;
            return @unionInit(Msg, @tagName(tag), idx);
        }
    }.fill;
}

pub const title_style: Style = .{
    .foreground = .{ .theme = Theme.primary_text },
    .font_size = 28,
    .font_weight = 600,
};
pub const desc_style: Style = .{
    .foreground = .{ .theme = Theme.primary_text },
    .font_size = 14,
    .text_wrapping = .wrap,
    .max_width = 900,
    .h_align = .left,
};
pub const body_style: Style = .{
    .foreground = .{ .theme = Theme.primary_text },
    .font_size = 14,
};
pub const secondary_style: Style = .{
    .foreground = .{ .theme = Theme.secondary_text },
    .font_size = 12,
};

fn identity(m: Msg) Msg {
    return m;
}

pub fn page(ctx: *VCtx, s: *const State, title: []const u8, description: []const u8, cards: []const View) View {
    return pageAs(Msg, ctx, s, title, description, cards, identity);
}

pub fn pageAs(comptime PageMsg: type, ctx: anytype, s: *const State, title: []const u8, description: []const u8, cards: []const View, comptime wrap: fn (Msg) PageMsg) View {
    const a = ctx.arena.allocator();
    const placed = a.alloc(View, cards.len) catch return page_shell.itemPageAs(PageMsg, ctx, s, title, description, ctx.vstack(16, cards), wrap);
    for (cards, 0..) |card, i| {
        placed[i] = if (i == 0) card.styled(.{ .margin = .{ 0, 16, 0, 0 } }) else card;
    }
    const content = ctx.vstack(16, placed);
    return page_shell.itemPageAs(PageMsg, ctx, s, title, description, content, wrap);
}

pub fn pageFill(ctx: *VCtx, s: *const State, title: []const u8, description: []const u8, cards: []const View) View {
    return pageFillAs(Msg, ctx, s, title, description, cards, identity);
}

pub fn pageFillAs(comptime PageMsg: type, ctx: anytype, s: *const State, title: []const u8, description: []const u8, cards: []const View, comptime wrap: fn (Msg) PageMsg) View {
    const rows = ctx.arena.allocator().alloc(GridLength, cards.len) catch
        return page_shell.itemPageFillAs(PageMsg, ctx, s, title, description, ctx.vstack(16, cards), wrap);
    const placed = ctx.arena.allocator().alloc(View, cards.len) catch
        return page_shell.itemPageFillAs(PageMsg, ctx, s, title, description, ctx.vstack(16, cards), wrap);
    for (cards, 0..) |card, i| {
        rows[i] = .{ .star = 1 };
        placed[i] = card.styled(.{ .grid_row = @intCast(i), .margin = if (i + 1 == cards.len) .{ 0, 0, 0, 0 } else .{ 0, 0, 16, 0 } });
    }
    const cols = [_]GridLength{.{ .star = 1 }};
    const content = ctx.grid(rows, &cols, placed);
    return page_shell.itemPageFillAs(PageMsg, ctx, s, title, description, content, wrap);
}
