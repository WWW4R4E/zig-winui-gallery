const std = @import("std");

const w = @import("win32");
const zw = @import("zig_winui_reactor");
const clipboard = zw.ui.clipboard;
const clipboard_data = zw.ui.clipboard_data;
const pickers = zw.ui.storage_pickers;
const async_op = zw.async_op;
const gen = zw.generated;
const abi = zw.abi;
const activation = zw.activation;
const hstring = zw.hstring;

const model = @import("model.zig");

pub const Sink = struct {
    paste: *const fn (text: ?[]const u8) void,
    picked: *const fn (which: model.PickTarget, path: ?[]const u8) void,
    picked_paths: *const fn (which: model.PickTarget, paths: ?[]const []const u8) void,
    content_changed: *const fn () void,
    image_paste: *const fn (status: model.ImagePasteStatus) void,
    image_copy: *const fn (ok: bool) void,
    files_copy: *const fn (count: usize) void,
    files_paste: *const fn (paths: ?[]const []const u8) void,
    history_options: *const fn (opts: zw.ui.clipboard.HistoryOptions) void,
    requested_operation: *const fn (op: i32) void,
    thumb_size: *const fn (size: zw.ui.clipboard.BitmapSize) void,
};
var sink: Sink = undefined;
var sink_ready: bool = false;

const Bridge = struct {
    ready: bool = false,
    window_id: gen.WindowId = .{ .Value = 0 },
    dispatch: async_op.Delivery = undefined,
};
var bridge: Bridge = .{};

fn alloc() std.mem.Allocator {
    return std.heap.page_allocator;
}

fn withDelivery(user: *anyopaque) async_op.Delivery {
    var d = bridge.dispatch;
    d.user = user;
    return d;
}

pub fn setSink(s: Sink) void {
    sink = s;
    sink_ready = true;
}

pub fn isReady() bool {
    return bridge.ready;
}

pub fn onReady(
    window_id: gen.WindowId,
    allocator: std.mem.Allocator,
    enqueue_ctx: *anyopaque,
    enqueue_fn: @TypeOf(@as(async_op.Delivery, undefined).enqueue_fn),
    user: *anyopaque,
) void {
    _ = allocator;
    _ = user;
    bridge.window_id = window_id;
    bridge.dispatch = .{
        .enqueue_ctx = enqueue_ctx,
        .enqueue_fn = enqueue_fn,
        .on_sta = undefined,
        .user = undefined,
    };
    bridge.ready = true;
}

pub fn copyText(text: []const u8) !void {
    try clipboard.setText(alloc(), text);
}

pub fn clearClipboard() !void {
    try clipboard.clear(alloc());
}

const PasteCtx = struct { unused: u8 = 0 };
var paste_ctx: PasteCtx = .{};

fn textOnText(text: ?[]const u8, user: *anyopaque) void {
    _ = user;
    if (sink_ready) sink.paste(text);
}

const paste_user: clipboard.TextUser = .{ .on_text = textOnText, .user = &paste_ctx };

pub fn pasteText() !void {
    try clipboard.readText(alloc(), withDelivery(@ptrCast(@constCast(&paste_user))));
}

var pasted_image_slot: ?*zw.ui.ir.RefSlot = null;

pub fn setPastedImageSlot(slot: *zw.ui.ir.RefSlot) void {
    pasted_image_slot = slot;
}

fn appAssetPath(a: std.mem.Allocator, rel: []const u8) ![]const u8 {
    var buf: [4096]u16 = undefined;
    const n = w.kernel32.GetModuleFileNameW(
        w.kernel32.GetModuleHandleW(null),
        @ptrCast(&buf),
        @intCast(buf.len),
    );
    if (n == 0 or n >= buf.len) return error.NoExePath;
    const exe = try std.unicode.utf16LeToUtf8Alloc(a, buf[0..n]);
    defer a.free(exe);
    const dir_raw = std.fs.path.dirname(exe) orelse return error.NoExeDir;
    const full = try std.fmt.allocPrint(a, "{s}\\{s}", .{ dir_raw, rel });
    var i: usize = 0;
    while (i < full.len) : (i += 1) {
        if (full[i] == '/') full[i] = '\\';
    }
    return full;
}

const ImageCopyCtx = struct { allocator: std.mem.Allocator };

fn imageFileOnSta(result: *anyopaque, status: async_op.AsyncStatus, user: *anyopaque) void {
    const ctx: *ImageCopyCtx = @ptrCast(@alignCast(user));
    defer ctx.allocator.destroy(ctx);
    if (status != .completed) {
        zw.log.err("gallery: image StorageFile resolve status={d}\n", .{@backingInt(status)});
        if (sink_ready) sink.image_copy(false);
        return;
    }
    const file = clipboard_data.asyncResult(result) orelse {
        zw.log.err("gallery: image StorageFile resolve returned null\n", .{});
        if (sink_ready) sink.image_copy(false);
        return;
    };
    defer clipboard_data.comRelease(file);
    const ref = clipboard_data.streamReferenceFromFile(ctx.allocator, file) catch |e| {
        zw.log.err("gallery: CreateFromFile failed: {s}\n", .{@errorName(e)});
        if (sink_ready) sink.image_copy(false);
        return;
    };
    defer clipboard_data.comRelease(ref);
    clipboard.setBitmapFromReference(ctx.allocator, ref) catch |e| {
        zw.log.err("gallery: setBitmapFromReference failed: {s}\n", .{@errorName(e)});
        if (sink_ready) sink.image_copy(false);
        return;
    };
    if (sink_ready) sink.image_copy(true);
}

pub fn copyImage() !void {
    const a = alloc();
    const path = try appAssetPath(a, "SampleMedia/rainier.jpg");
    defer a.free(path);
    const op = try clipboard_data.storageFileFromPathAsync(a, path);
    const ctx = try a.create(ImageCopyCtx);
    ctx.* = .{ .allocator = a };
    try clipboard_data.waitAsync(clipboard_data.sig_StorageFile, a, op, bridge.dispatch, imageFileOnSta, ctx);
}

const ImageCtx = struct { unused: u8 = 0 };
var image_ctx: ImageCtx = .{};

fn bitmapOnStream(stream: ?*anyopaque, _: *anyopaque) void {
    var applied = false;
    if (stream) |s| {
        if (pasted_image_slot) |slot| {
            if (slot.obj) |image_obj| {
                applied = blk: {
                    clipboard.setBitmapSourceToImage(alloc(), image_obj, s) catch |e| {
                        zw.log.err("gallery: setBitmapSourceToImage failed: {s}\n", .{@errorName(e)});
                        break :blk false;
                    };
                    break :blk true;
                };
            } else {
                zw.log.err("gallery: pasted-image slot has no mounted native object\n", .{});
            }
        } else {
            zw.log.err("gallery: pasted-image slot was never registered\n", .{});
        }
    }

    if (sink_ready) sink.image_paste(if (applied) .ok else .failed);
}

pub fn pasteImage() !void {
    if (!(clipboard.contains(alloc(), "Bitmap") catch false)) {
        if (sink_ready) sink.image_paste(.no_bitmap);
        return;
    }
    const user: clipboard.BitmapUser = .{ .on_stream = bitmapOnStream, .user = &image_ctx };
    try clipboard.readBitmap(alloc(), bridge.dispatch, user);
}

const FilesCtx = struct { unused: u8 = 0 };
var files_ctx: FilesCtx = .{};

fn filesOnPaths(paths: ?[]const []const u8, _: *anyopaque) void {
    if (sink_ready) sink.files_copy(if (paths) |p| p.len else 0);
}

pub fn copyFilesFromPaths(paths: []const []const u8) !void {
    try clipboard.setStorageItemsFromPaths(alloc(), paths, bridge.dispatch, .{
        .on_paths = filesOnPaths,
        .user = &files_ctx,
    });
}

pub fn copyFilesFromPath(path: []const u8) !void {
    const a = alloc();
    const paths = try a.alloc([]const u8, 1);
    paths[0] = path;
    try copyFilesFromPaths(paths);
}

fn storageOnPaths(paths: ?[]const []const u8, _: *anyopaque) void {
    if (sink_ready) sink.files_paste(paths);
}

pub fn pasteFiles() !void {
    try clipboard.readStorageItems(alloc(), bridge.dispatch, .{
        .on_paths = storageOnPaths,
        .user = &files_ctx,
    });
}

pub fn copyTextWithOptions(text: []const u8, is_history: bool, is_roamable: bool) !void {
    const a = alloc();
    var pkg = try activation.activateInstance(a, gen.class_id_DataPackage);
    defer pkg.deinit();
    var dp = try clipboard_data.queryInterface(pkg.ptr, &gen.IID_IDataPackage, gen.IDataPackage_Vtbl);
    defer dp.deinit();
    var hs = try hstring.HString.initUtf8(a, text);
    defer hs.deinit();
    try abi.check(dp.vtbl.SetText(dp.ptr, hs.handle));
    try clipboard.setContentWithOptions(a, dp.ptr, .{
        .is_allowed_in_history = is_history,
        .is_roamable = is_roamable,
    });
    queryHistoryOptions() catch {};
}

pub fn queryHistoryOptions() !void {
    const opts = try clipboard.queryHistoryOptions(alloc());
    if (sink_ready) sink.history_options(opts);
}

pub fn queryRequestedOperation() !void {
    const op = clipboard.getRequestedOperation(alloc()) catch return;
    if (sink_ready) sink.requested_operation(op);
}

pub fn pickClipboardFiles() !void {
    try pickers.pickOpenFiles(alloc(), bridge.window_id, .{}, bridge.dispatch, pickPathsUser(1, .cb_files));
}

fn formatLines(a: std.mem.Allocator) !?[]const u8 {
    const formats = try clipboard.availableFormats(a);
    if (formats.len == 0) return null;
    var out = std.ArrayListUnmanaged(u8).empty;
    for (formats) |name| {
        try out.appendSlice(a, "  \u{2022} ");
        try out.appendSlice(a, name);
        try out.append(a, '\n');
    }
    return out.items;
}

pub fn clipboardFormats() ![]const u8 {
    const a = alloc();
    const lines = (try formatLines(a)) orelse return try a.dupe(u8, "The clipboard is empty.\n");
    var out = std.ArrayListUnmanaged(u8).empty;
    try out.appendSlice(a, "Available formats on the clipboard:\n");
    try out.appendSlice(a, lines);
    return out.items;
}

pub fn clipboardChangedStatus() ![]const u8 {
    const a = alloc();
    var out = std.ArrayListUnmanaged(u8).empty;
    try out.appendSlice(a, "Clipboard content changed!\n");
    const lines = (try formatLines(a)) orelse {
        try out.appendSlice(a, "Clipboard is now empty.\n");
        return out.items;
    };
    try out.appendSlice(a, "New formats:\n");
    try out.appendSlice(a, lines);
    return out.items;
}

const CcCtx = struct { unused: u8 = 0 };
var cc_ctx: CcCtx = .{};
var cc_sub: ?*clipboard.ContentChangedSubscription = null;

fn contentChangedSta(_: *anyopaque) void {
    if (sink_ready) sink.content_changed();
}

pub fn subscribeContentChanged() !void {
    if (cc_sub != null) return;
    cc_sub = try clipboard.ContentChangedSubscription.create(alloc(), .{
        .enqueue_ctx = bridge.dispatch.enqueue_ctx,
        .enqueue_fn = bridge.dispatch.enqueue_fn,
        .on_sta = contentChangedSta,
        .user = &cc_ctx,
    });
}

pub fn unsubscribeContentChanged() void {
    if (cc_sub) |sub| {
        sub.unsubscribe();
        cc_sub = null;
    }
}

const PickCtx = struct { which: model.PickTarget };
var pick_ctxs = [_]PickCtx{
    .{ .which = .single },   .{ .which = .multi },
    .{ .which = .save },     .{ .which = .folder },
    .{ .which = .thumb },    .{ .which = .suggested_folder },
    .{ .which = .single },   .{ .which = .single },
    .{ .which = .rtf_open }, .{ .which = .rtf_save },
};

fn pathOnSta(path: ?[]const u8, user: *anyopaque) void {
    const ctx: *PickCtx = @ptrCast(@alignCast(user));
    if (sink_ready) sink.picked(ctx.which, path);
}

fn pickUser(slot: usize, which: model.PickTarget) zw.ui.storage_pickers.PickUser {
    pick_ctxs[slot] = .{ .which = which };
    return .{
        .on_path = pathOnSta,
        .user = @ptrCast(&pick_ctxs[slot]),
    };
}

const PathsCtx = struct { which: model.PickTarget };
var paths_ctxs = [_]PathsCtx{
    .{ .which = .multi }, .{ .which = .cb_files },
};
fn pathsOnSta(paths: ?[]const []const u8, user: *anyopaque) void {
    const ctx: *PathsCtx = @ptrCast(@alignCast(user));
    if (sink_ready) sink.picked_paths(ctx.which, paths);
}
fn pickPathsUser(slot: usize, which: model.PickTarget) zw.ui.storage_pickers.PickUser {
    paths_ctxs[slot] = .{ .which = which };
    return .{
        .on_path = pathOnSta,
        .on_paths = pathsOnSta,
        .user = @ptrCast(&paths_ctxs[slot]),
    };
}

fn fileFilter(index: i32) []const []const u8 {
    return switch (index) {
        1 => &.{"." ++ "txt"},
        2 => &.{ ".jpg", ".png" },
        else => &.{},
    };
}

fn location(index: i32) i32 {
    const L = gen.PickerLocationId;
    return switch (index) {
        0 => L.DocumentsLibrary,
        1 => L.ComputerFolder,
        2 => L.Desktop,
        3 => L.Downloads,
        4 => L.MusicLibrary,
        5 => L.PicturesLibrary,
        6 => L.VideosLibrary,
        7 => L.Objects3D,
        else => L.Unspecified,
    };
}

fn viewMode(index: i32) i32 {
    return if (index == 1) gen.PickerViewMode.Thumbnail else gen.PickerViewMode.List;
}

fn extString(index: i32) []const u8 {
    return switch (index) {
        1 => ".json",
        2 => ".xml",
        else => ".txt",
    };
}

pub fn pickSingleFile(s: *const model.State) !void {
    try pickers.pickOpenFile(alloc(), bridge.window_id, .{
        .suggested_start_location = location(s.sp_location_single),
        .view_mode = viewMode(s.sp_view_single),
        .commit_button_text = s.sp_commit_single.slice(),
        .file_type_filter = fileFilter(s.sp_file_type_single),
    }, bridge.dispatch, pickUser(0, .single));
}

pub fn pickMultiFile(s: *const model.State) !void {
    try pickers.pickOpenFiles(alloc(), bridge.window_id, .{
        .suggested_start_location = location(s.sp_location_multi),
        .view_mode = viewMode(s.sp_view_multi),
        .commit_button_text = s.sp_commit_multi.slice(),
        .file_type_filter = fileFilter(s.sp_file_type_multi),
    }, bridge.dispatch, pickPathsUser(0, .multi));
}

pub fn saveFile(s: *const model.State) !void {
    var choices: [3]pickers.FileTypeChoice = undefined;
    var n: usize = 0;
    if (s.sp_txt_checked) {
        choices[n] = .{ .name = "Text Files", .extensions = &.{".txt"} };
        n += 1;
    }
    if (s.sp_json_checked) {
        choices[n] = .{ .name = "JSON Files", .extensions = &.{".json"} };
        n += 1;
    }
    if (s.sp_xml_checked) {
        choices[n] = .{ .name = "XML Files", .extensions = &.{".xml"} };
        n += 1;
    }
    const folder = s.sp_folder_path.slice();
    try pickers.pickSaveFile(alloc(), bridge.window_id, .{
        .suggested_file_name = s.sp_file_name.slice(),
        .default_extension = extString(s.sp_default_ext),
        .commit_button_text = s.sp_commit_save.slice(),
        .suggested_start_location = location(s.sp_location_save),
        .suggested_folder = if (folder.len != 0) folder else null,
        .file_type_choices = choices[0..n],
    }, bridge.dispatch, pickUser(2, .save));
}

pub fn pickFolder(s: *const model.State) !void {
    try pickers.pickFolder(alloc(), bridge.window_id, .{
        .suggested_start_location = location(s.sp_location_folder),
        .view_mode = viewMode(s.sp_view_folder),
        .commit_button_text = s.sp_commit_folder.slice(),
    }, bridge.dispatch, pickUser(3, .folder));
}

pub fn pickRtfOpen() !void {
    try pickers.pickOpenFile(alloc(), bridge.window_id, .{
        .suggested_start_location = gen.PickerLocationId.DocumentsLibrary,
        .file_type_filter = &.{".rtf"},
    }, bridge.dispatch, pickUser(8, .rtf_open));
}

pub fn pickRtfSave() !void {
    const choices = [_]pickers.FileTypeChoice{
        .{ .name = "Rich Text", .extensions = &.{".rtf"} },
    };
    try pickers.pickSaveFile(alloc(), bridge.window_id, .{
        .suggested_start_location = gen.PickerLocationId.DocumentsLibrary,
        .suggested_file_name = "New Document",
        .default_extension = ".rtf",
        .file_type_choices = &choices,
    }, bridge.dispatch, pickUser(9, .rtf_save));
}

pub fn pickThumb() !void {
    try pickers.pickOpenFile(alloc(), bridge.window_id, .{
        .file_type_filter = &.{},
    }, bridge.dispatch, pickUser(4, .thumb));
}

var thumb_image_slot: ?*zw.ui.ir.RefSlot = null;

pub fn setThumbImageSlot(slot: *zw.ui.ir.RefSlot) void {
    thumb_image_slot = slot;
}

const ThumbCtx = struct { unused: u8 = 0 };
var thumb_ctx: ThumbCtx = .{};

fn thumbOnStream(stream: ?*anyopaque, _: *anyopaque) void {
    if (!sink_ready) return;
    const raw = stream orelse {
        sink.thumb_size(.{ .width = 0, .height = 0 });
        return;
    };
    var bitmap = activation.activateInstance(alloc(), gen.class_id_BitmapImage) catch return;
    defer bitmap.deinit();
    clipboard.setBitmapSource(bitmap.ptr, raw) catch return;
    if (thumb_image_slot) |slot| {
        if (slot.obj) |image_obj| {
            var src = clipboard_data.queryInterface(bitmap.ptr, &clipboard.IID_IImageSource, abi.IInspectable_Vtbl) catch return;
            defer src.deinit();
            var img = clipboard_data.queryInterface(image_obj, &gen.IID_IImage, gen.IImage_Vtbl) catch return;
            defer img.deinit();
            abi.check(img.vtbl.put_Source(img.ptr, src.ptr)) catch {};
        }
    }
    sink.thumb_size(clipboard.bitmapPixelSize(bitmap.ptr) catch .{ .width = 0, .height = 0 });
}

fn thumbMode(index: i32) i32 {
    const T = gen.ThumbnailMode;
    return switch (index) {
        0 => T.PicturesView,
        1 => T.VideosView,
        2 => T.MusicView,
        3 => T.DocumentsView,
        4 => T.SingleItem,
        5 => T.ListView,
        else => T.PicturesView,
    };
}

pub fn requestThumbnail(path: []const u8, mode_index: i32, size: f64) !void {
    try pickers.getThumbnail(alloc(), path, thumbMode(mode_index), @intFromFloat(size), gen.ThumbnailOptions.None, bridge.dispatch, .{
        .on_stream = thumbOnStream,
        .user = &thumb_ctx,
    });
}

pub fn selectSuggestedFolder() !void {
    try pickers.pickFolder(alloc(), bridge.window_id, .{
        .commit_button_text = "Select folder",
    }, bridge.dispatch, pickUser(5, .suggested_folder));
}
