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
const wsp = @import("windowing_support.zig");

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
    reb_rtf_status: []const u8 = "",
    dp_selected_ticks: i64 = 0,
    tip_open: u8 = 0,
    backdrop_kind: i32 = 0,
    cd_result_0: []const u8 = "",
    cd_result_1: []const u8 = "",
    mf_pick: []const u8 = "",
    cb_text: read.Text = read.Text.fromSlice("Text with clipboard options"),
    cb_paste_text: []const u8 = "Click the button!",
    cb_copy_confirm: bool = false,
    cb_copy_confirm_gen: u64 = 0,
    cb_history_status: []const u8 = "",
    cb_history_enabled: []const u8 = "Clipboard history: enabled",
    cb_roaming_enabled: []const u8 = "Clipboard roaming: enabled",
    cb_allow_history: bool = true,
    cb_allow_roaming: bool = true,
    cb_other_status: []const u8 = "",
    cb_monitor: bool = false,
    cb_image_status: []const u8 = "",
    cb_image_status_visible: bool = false,
    cb_pasted_image_visible: bool = false,
    cb_files_status: []const u8 = "",
    cb_operation: i32 = zw.generated.DataPackageOperation.Copy,
    sp_single_result: []const u8 = "No file picked",
    sp_multi_result: []const u8 = "No files picked",
    sp_save_result: []const u8 = "No file saved",
    sp_folder_result: []const u8 = "No folder picked",
    sp_thumb_result: []const u8 = "No file picked",
    sp_thumb_returned: []const u8 = "0 x 0",
    sp_thumb_file: []const u8 = "",
    sp_content: read.Text = read.Text.fromSlice("Hello, WinUI!"),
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
    sp_thumb_mode: i32 = 0,
    sp_thumb_size: f64 = 200,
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
    icon_copy_glyph: []const u8,
    copy_button_click: []const u8,
    app_show_window,
    app_show_centered,
    app_show_presenter,
    app_show_minmax,
    app_show_modal,
    app_show_fullscreen,
    app_show_compact,
    tb_show,
    titlebar_show_drag,
    titlebar_show_e2e,
    reb_open_rtf,
    reb_save_rtf,
    dp_date_changed: i64,
    tip_open: u8,
    backdrop_show_window,
    cd_result: struct { tag: u8, result: i32 },
    scrolling_noop,
    mf_pick: []const u8,
    abs_click,
    cb_text_changed: read.Text,
    cb_copy_clicked,
    cb_paste_clicked,
    cb_paste_result: ?[]const u8,
    cb_copy_confirm_hide: u64,
    cb_allow_history: bool,
    cb_allow_roaming: bool,
    cb_copy_options,
    cb_show_formats,
    cb_clear,
    cb_monitor_toggle,
    cb_content_changed,
    cb_copy_image,
    cb_paste_image,
    cb_copy_files,
    cb_paste_files,
    cb_files_picked: ?[]const u8,
    cb_files_paths_picked: ?[]const []const u8,
    cb_image_paste_result: ImagePasteStatus,
    cb_image_copy_result: bool,
    cb_files_copy_result: usize,
    cb_files_paste_result: ?[]const []const u8,
    cb_history_options: zw.ui.clipboard.HistoryOptions,
    cb_requested_operation: i32,
    cb_noop,
    sp_content_changed: read.Text,
    sp_commit_single_changed: read.Text,
    sp_commit_multi_changed: read.Text,
    sp_commit_save_changed: read.Text,
    sp_commit_folder_changed: read.Text,
    sp_file_name_changed: read.Text,
    sp_folder_path_changed: read.Text,
    sp_multi_picked: []const u8,
    sp_thumb_size_result: zw.ui.clipboard.BitmapSize,
    sp_file_type_single: i32,
    sp_file_type_multi: i32,
    sp_location_single: i32,
    sp_location_multi: i32,
    sp_location_save: i32,
    sp_location_folder: i32,
    sp_view_single: i32,
    sp_view_multi: i32,
    sp_view_folder: i32,
    sp_default_ext: i32,
    sp_thumb_mode: i32,
    sp_thumb_size: f64,
    sp_txt_checked: bool,
    sp_json_checked: bool,
    sp_xml_checked: bool,
    sp_pick_single,
    sp_pick_multi,
    sp_save_file,
    sp_pick_folder,
    sp_pick_thumb,
    sp_select_folder,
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
        .app_show_window => wsp.open(.configured, .{
            .title = "This is a title",
            .body = "A top-level XAML Window created from the gallery.",
            .width = 800,
            .height = 500,
            .x = 50,
            .y = 50,
        }),
        .app_show_centered => wsp.open(.centered, .{
            .title = "Centered sample window",
            .body = "This window is centered on the primary display.",
        }),
        .app_show_presenter => wsp.open(.presenter, .{
            .title = "OverlappedPresenter demo",
            .body = "OverlappedPresenter options applied to this window.",
            .always_on_top = false,
            .maximizable = true,
            .minimizable = true,
            .resizable = true,
            .border = true,
            .title_bar = true,
        }),
        .app_show_minmax => wsp.open(.minmax, .{
            .title = "Minimum / maximum size",
            .body = "Try resizing this window to test its size constraints.",
            .min_w = 400,
            .min_h = 400,
            .max_w = 1000,
            .max_h = 1000,
        }),
        .app_show_modal => wsp.open(.modal, .{
            .title = "Modal window",
            .body = "A separate top-level window kept above its owner.",
        }),
        .app_show_fullscreen => wsp.open(.fullscreen, .{
            .title = "Full screen",
            .body = "Press Alt+F4 or close the window to leave full screen.",
        }),
        .app_show_compact => wsp.open(.compact, .{
            .title = "Compact overlay (picture-in-picture)",
            .body = "A small always-on-top window (picture-in-picture mode).",
            .compact = 0,
        }),
        .tb_show => wsp.open(.plain, .{
            .title = "AppWindowTitleBar customization",
            .body = "This window uses a custom AppWindow title bar.",
        }),
        .titlebar_show_drag => wsp.open(.plain, .{
            .title = "TitleBar drag regions",
            .body = "Toggle TitleBar.IsDragRegion on a status badge and call RecomputeDragRegions() after content changes.",
            .extended = true,
            .tall = true,
        }),
        .titlebar_show_e2e => wsp.open(.plain, .{
            .title = "TitleBar end-to-end sample",
            .body = "A TitleBar bound to the navigation frame, inside a standalone window.",
            .extended = true,
            .tall = true,
        }),
        .dp_date_changed => |ticks| s.dp_selected_ticks = ticks,
        .tip_open => |idx| s.tip_open = idx,
        .backdrop_show_window => wsp.open(.backdrop, .{
            .title = "System Backdrop demo",
            .body = "This window uses the selected system backdrop material.",
            .backdrop = @intCast(s.backdrop_kind),
        }),
        .scrolling_noop => {},
        .mf_pick => |v| s.mf_pick = v,
        .abs_click => {},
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
        .cb_text_changed => |t| s.cb_text = t,
        .cb_copy_confirm_hide => |gen| {
            if (gen == s.cb_copy_confirm_gen) s.cb_copy_confirm = false;
        },
        .cb_paste_result => |text| {
            s.cb_paste_text = text orelse "Clipboard has no text.";
        },
        .cb_allow_history => |v| s.cb_allow_history = v,
        .cb_allow_roaming => |v| s.cb_allow_roaming = v,
        .cb_monitor_toggle => {
            s.cb_monitor = !s.cb_monitor;
            s.cb_other_status = if (s.cb_monitor) "Monitoring clipboard changes..." else "Stopped monitoring clipboard changes.";
        },
        .cb_image_paste_result => |status| {
            s.cb_image_status_visible = true;
            switch (status) {
                .ok => {
                    s.cb_image_status = "Image pasted from clipboard.";
                    s.cb_pasted_image_visible = true;
                },
                .no_bitmap => {
                    s.cb_image_status = "Bitmap format is not available in the clipboard.";
                    s.cb_pasted_image_visible = false;
                },
                .failed => s.cb_image_status = "Error pasting image.",
            }
        },
        .cb_files_copy_result => |count| {
            s.cb_files_status = if (count > 0)
                std.fmt.allocPrint(std.heap.page_allocator, "{d} file(s) copied to clipboard.", .{count}) catch "{d} file(s) copied to clipboard."
            else
                "Error copying files to clipboard.";
        },
        .cb_files_paths_picked => {},
        .cb_history_options => |opts| {
            s.cb_history_enabled = std.fmt.allocPrint(std.heap.page_allocator, "Clipboard history: {s}", .{if (opts.is_history_enabled) "enabled" else "disabled"}) catch s.cb_history_enabled;
            s.cb_roaming_enabled = std.fmt.allocPrint(std.heap.page_allocator, "Clipboard roaming: {s}", .{if (opts.is_roaming_enabled) "enabled" else "disabled"}) catch s.cb_roaming_enabled;
        },
        .cb_requested_operation => |op| {
            s.cb_operation = op;
        },
        .cb_image_copy_result => |ok| {
            s.cb_image_status_visible = true;
            s.cb_image_status = if (ok) "Image copied to clipboard." else "Error copying image to clipboard.";
        },
        .cb_files_paste_result => |maybe_paths| {
            if (maybe_paths) |paths| {
                const a = std.heap.page_allocator;
                var out = std.ArrayListUnmanaged(u8).empty;
                const G = zw.generated.DataPackageOperation;
                const op_name: []const u8 = switch (s.cb_operation) {
                    G.Move => "Move",
                    G.Link => "Link",
                    G.Copy => "Copy",
                    else => "Copy",
                };
                const header = std.fmt.allocPrint(a, "Requested operation: {s}\nFile(s) on clipboard ({d}):\n", .{ op_name, paths.len }) catch "";
                out.appendSlice(a, header) catch {};
                for (paths) |p| {
                    out.appendSlice(a, "  \u{2022} ") catch {};
                    out.appendSlice(a, p) catch {};
                    out.append(a, '\n') catch {};
                }
                s.cb_files_status = out.items;
            } else {
                s.cb_files_status = "StorageItems format is not available in the clipboard.";
            }
        },
        .cb_noop => {},
        .sp_multi_picked => |text| s.sp_multi_result = text,
        .sp_thumb_size_result => |size| {
            s.sp_thumb_returned = std.fmt.allocPrint(std.heap.page_allocator, "{d} x {d}", .{ size.width, size.height }) catch "0 x 0";
            if (s.sp_thumb_file.len != 0) {
                s.sp_thumb_result = std.fmt.allocPrint(std.heap.page_allocator, "File: {s}\nMode: ThumbnailMode.PicturesView\nRequested size: {d}\nReturned size: {s}", .{ s.sp_thumb_file, @as(u32, @intFromFloat(s.sp_thumb_size)), s.sp_thumb_returned }) catch s.sp_thumb_result;
            }
        },
        .sp_content_changed => |t| s.sp_content = t,
        .sp_commit_single_changed => |t| s.sp_commit_single = t,
        .sp_commit_multi_changed => |t| s.sp_commit_multi = t,
        .sp_commit_save_changed => |t| s.sp_commit_save = t,
        .sp_commit_folder_changed => |t| s.sp_commit_folder = t,
        .sp_file_name_changed => |t| s.sp_file_name = t,
        .sp_folder_path_changed => |t| s.sp_folder_path = t,
        .sp_file_type_single => |v| s.sp_file_type_single = v,
        .sp_file_type_multi => |v| s.sp_file_type_multi = v,
        .sp_location_single => |v| s.sp_location_single = v,
        .sp_location_multi => |v| s.sp_location_multi = v,
        .sp_location_save => |v| s.sp_location_save = v,
        .sp_location_folder => |v| s.sp_location_folder = v,
        .sp_view_single => |v| s.sp_view_single = v,
        .sp_view_multi => |v| s.sp_view_multi = v,
        .sp_view_folder => |v| s.sp_view_folder = v,
        .sp_default_ext => |v| s.sp_default_ext = v,
        .sp_thumb_mode => |v| s.sp_thumb_mode = v,
        .sp_thumb_size => |v| s.sp_thumb_size = v,
        .sp_txt_checked => |v| s.sp_txt_checked = v,
        .sp_json_checked => |v| s.sp_json_checked = v,
        .sp_xml_checked => |v| s.sp_xml_checked = v,
        .sp_picked => |r| {
            const owned = r.path;
            const path = owned orelse "";
            const fmt = std.fmt.allocPrint;
            const a = std.heap.page_allocator;
            switch (r.which) {
                .single => s.sp_single_result = if (owned != null) fmt(a, "Picked: {s}", .{path}) catch "Picked" else "No file selected.",
                .multi => s.sp_multi_result = if (owned != null) fmt(a, "- Picked: {s}\n", .{path}) catch "Picked" else "No files selected.",
                .save => s.sp_save_result = if (owned != null) fmt(a, "File saved to: {s}", .{path}) catch "Saved" else "File save canceled.",
                .folder => s.sp_folder_result = if (owned != null) fmt(a, "Picked: {s}", .{path}) catch "Picked" else "No folder selected.",
                .thumb => s.sp_thumb_result = if (owned != null) blk: {
                    s.sp_thumb_file = a.dupe(u8, std.fs.path.basename(path)) catch path;
                    break :blk fmt(a, "File: {s}\nMode: ThumbnailMode.PicturesView\nRequested size: {d}\nReturned size: {s}", .{ s.sp_thumb_file, @as(u32, @intFromFloat(s.sp_thumb_size)), s.sp_thumb_returned }) catch "Picked";
                } else "No file selected.",
                .suggested_folder => s.sp_folder_path = read.Text.fromSlice(if (owned != null) path else ""),
                .rtf_open => s.reb_rtf_status = if (owned != null)
                    fmt(a, "Opened: {s}", .{path}) catch "Opened"
                else
                    "Open canceled.",
                .rtf_save => s.reb_rtf_status = if (owned != null)
                    fmt(a, "Saved: {s}", .{path}) catch "Saved"
                else
                    "Save canceled.",
                .cb_files => {},
            }
            if (owned) |p| a.free(p);
        },
        .cb_copy_clicked, .cb_paste_clicked, .cb_copy_image, .cb_paste_image, .cb_copy_files, .cb_paste_files, .cb_files_picked, .cb_show_formats, .cb_content_changed, .cb_clear, .cb_copy_options, .sp_pick_single, .sp_pick_multi, .sp_save_file, .sp_pick_folder, .sp_pick_thumb, .sp_select_folder, .icon_copy_glyph, .copy_button_click, .copy_link, .reb_open_rtf, .reb_save_rtf => {},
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

pub fn datePickerPayload(_: PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .dp_date_changed = read.datePickerDateOf(sender) orelse 0 };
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
