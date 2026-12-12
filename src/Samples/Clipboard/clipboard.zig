const std = @import("std");

const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");
const RefSlot = zw.ui.ir.RefSlot;

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
const Style = model.Style;
const Theme = model.Theme;
pub const Props = @import("../../page_components.zig").Props;
const page_sinks = @import("../../page_sinks.zig");
const platform_support = @import("../../platform_support.zig");
const text_inline = @import("../../text_inline.zig");

pub const State = struct {
    send: *const fn (model.Msg) void,
    cb_text: model.read.Text = model.read.Text.fromSlice("Text with clipboard options"),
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
};

pub const Msg = union(enum) {
    cb_text_changed: model.read.Text,
    cb_allow_history: bool,
    cb_allow_roaming: bool,
    cb_copy_clicked,
    cb_paste_clicked,
    cb_copy_image,
    cb_paste_image,
    cb_copy_files,
    cb_paste_files,
    cb_monitor_toggle,
    cb_clear,
    cb_show_formats,
    cb_copy_options,
    incoming: model.Msg,
    root: model.Msg,
};

fn wrap(m: model.Msg) Msg {
    return .{ .root = m };
}

fn sinkPush(raw: *anyopaque, rm: model.Msg) void {
    const sender: *zw.ui.component.Sender(Msg) = @ptrCast(@alignCast(raw));
    sender.push(sender.host, .{ .incoming = rm });
}

pub fn unmount(_: *State, user: *anyopaque) void {
    const inst: *zw.ui.component.InstanceFor(@This()) = @ptrCast(@alignCast(user));
    page_sinks.unregister("clipboard", &inst.vctx.sender);
}

pub fn create(p: Props, _: *anyopaque) !State {
    return .{ .send = p.send };
}

fn mirrorRoot(st: *State, rm: model.Msg) void {
    switch (rm) {
        .cb_copy_confirm_hide => |gen| {
            if (gen == st.cb_copy_confirm_gen) st.cb_copy_confirm = false;
        },
        .cb_paste_result => |text| {
            st.cb_paste_text = text orelse "Clipboard has no text.";
        },
        .cb_image_paste_result => |status| {
            st.cb_image_status_visible = true;
            switch (status) {
                .ok => {
                    st.cb_image_status = "Image pasted from clipboard.";
                    st.cb_pasted_image_visible = true;
                },
                .no_bitmap => {
                    st.cb_image_status = "Bitmap format is not available in the clipboard.";
                    st.cb_pasted_image_visible = false;
                },
                .failed => st.cb_image_status = "Error pasting image.",
            }
        },
        .cb_files_copy_result => |count| {
            st.cb_files_status = if (count > 0)
                std.fmt.allocPrint(std.heap.page_allocator, "{d} file(s) copied to clipboard.", .{count}) catch "{d} file(s) copied to clipboard."
            else
                "Error copying files to clipboard.";
        },
        .cb_history_options => |opts| {
            st.cb_history_enabled = std.fmt.allocPrint(std.heap.page_allocator, "Clipboard history: {s}", .{if (opts.is_history_enabled) "enabled" else "disabled"}) catch st.cb_history_enabled;
            st.cb_roaming_enabled = std.fmt.allocPrint(std.heap.page_allocator, "Clipboard roaming: {s}", .{if (opts.is_roaming_enabled) "enabled" else "disabled"}) catch st.cb_roaming_enabled;
        },
        .cb_requested_operation => |op| {
            st.cb_operation = op;
        },
        .cb_image_copy_result => |ok| {
            st.cb_image_status_visible = true;
            st.cb_image_status = if (ok) "Image copied to clipboard." else "Error copying image to clipboard.";
        },
        .cb_files_paste_result => |maybe_paths| {
            if (maybe_paths) |paths| {
                const a = std.heap.page_allocator;
                var out = std.ArrayListUnmanaged(u8).empty;
                const G = zw.generated.DataPackageOperation;
                const op_name: []const u8 = switch (st.cb_operation) {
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
                st.cb_files_status = out.items;
            } else {
                st.cb_files_status = "StorageItems format is not available in the clipboard.";
            }
        },
        .cb_files_picked => |path| {
            if (path) |p| {
                platform_support.copyFilesFromPath(p) catch |e| {
                    zw.log.err("gallery: clipboard copy files failed: {s}\n", .{@errorName(e)});
                    st.send(.{ .cb_files_copy_result = 0 });
                };
                std.heap.page_allocator.free(p);
            }
        },
        .cb_files_paths_picked => |paths| {
            const a = std.heap.page_allocator;
            if (paths) |ps| {
                platform_support.copyFilesFromPaths(ps) catch |e| {
                    zw.log.err("gallery: clipboard multi-copy failed: {s}\n", .{@errorName(e)});
                    st.send(.{ .cb_files_copy_result = 0 });
                };
                for (ps) |p| a.free(p);
                a.free(ps);
            }
        },
        .cb_content_changed => {
            if (st.cb_monitor)
                st.cb_other_status = platform_support.clipboardChangedStatus() catch "Clipboard content changed!\nClipboard is now empty.\n";
        },
        else => {},
    }
}

pub fn update(st: *State, m: Msg, _: *anyopaque) void {
    switch (m) {
        .cb_text_changed => |t| st.cb_text = t,
        .cb_allow_history => |v| st.cb_allow_history = v,
        .cb_allow_roaming => |v| st.cb_allow_roaming = v,
        .cb_copy_clicked => {
            platform_support.copyText(st.cb_text.slice()) catch |e| {
                zw.log.err("gallery: clipboard copy failed: {s}\n", .{@errorName(e)});
            };
            st.cb_copy_confirm = true;
            st.cb_copy_confirm_gen +%= 1;
            st.send(.{ .cb_copy_clicked = st.cb_copy_confirm_gen });
        },
        .cb_paste_clicked => {
            platform_support.pasteText() catch |e| {
                zw.log.err("gallery: clipboard read failed: {s}\n", .{@errorName(e)});
            };
            platform_support.queryRequestedOperation() catch {};
        },
        .cb_copy_image => platform_support.copyImage() catch |e| {
            zw.log.err("gallery: clipboard copy image failed: {s}\n", .{@errorName(e)});
            st.send(.{ .cb_image_copy_result = false });
        },
        .cb_paste_image => platform_support.pasteImage() catch |e| {
            zw.log.err("gallery: clipboard paste image failed: {s}\n", .{@errorName(e)});
            st.send(.{ .cb_image_paste_result = .failed });
        },
        .cb_copy_files => platform_support.pickClipboardFiles() catch |e| {
            zw.log.err("gallery: clipboard file pick failed: {s}\n", .{@errorName(e)});
        },
        .cb_paste_files => {
            platform_support.pasteFiles() catch |e| {
                zw.log.err("gallery: clipboard paste files failed: {s}\n", .{@errorName(e)});
                st.send(.{ .cb_files_paste_result = null });
            };
            platform_support.queryRequestedOperation() catch {};
        },
        .cb_monitor_toggle => {
            st.cb_monitor = !st.cb_monitor;
            st.cb_other_status = if (st.cb_monitor) "Monitoring clipboard changes..." else "Stopped monitoring clipboard changes.";
            if (st.cb_monitor) {
                platform_support.subscribeContentChanged() catch |e| {
                    zw.log.err("gallery: clipboard ContentChanged subscribe failed: {s}\n", .{@errorName(e)});
                };
            } else {
                platform_support.unsubscribeContentChanged();
            }
        },
        .cb_clear => {
            platform_support.clearClipboard() catch |e| {
                zw.log.err("gallery: clipboard clear failed: {s}\n", .{@errorName(e)});
            };
            st.cb_other_status = "Clipboard has been cleared.";
        },
        .cb_show_formats => {
            st.cb_other_status = platform_support.clipboardFormats() catch "The clipboard is empty.\n";
        },
        .cb_copy_options => {
            const text = st.cb_text.slice();
            if (text.len == 0) {
                st.cb_history_status = "Please enter text to copy.";
            } else {
                var ok = true;
                platform_support.copyTextWithOptions(text, st.cb_allow_history, st.cb_allow_roaming) catch |e| {
                    zw.log.err("gallery: clipboard copy-with-options failed: {s}\n", .{@errorName(e)});
                    ok = false;
                };
                st.cb_history_status = if (!ok)
                    "Error copying content to clipboard."
                else
                    std.fmt.allocPrint(std.heap.page_allocator, "Text copied to clipboard. History: {s}. Roaming: {s}.", .{ if (st.cb_allow_history) "allowed" else "excluded", if (st.cb_allow_roaming) "allowed" else "excluded" }) catch "Text copied to clipboard.";
            }
        },
        .incoming => |rm| mirrorRoot(st, rm),
        .root => |rm| {
            mirrorRoot(st, rm);
            st.send(rm);
        },
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

const desc_style: Style = .{
    .font_size = 12,
    .foreground = .{ .theme = Theme.secondary_text },
    .text_wrapping = .wrap,
};
const label_style: Style = .{ .font_size = 14 };

const source_copy = @embedFile("ClipboardCopy.txt");
const source_paste = @embedFile("ClipboardPaste.txt");

fn cbTextMsg(text: []const u8) Msg {
    return .{ .cb_text_changed = model.read.Text.fromSlice(text) };
}

const preset_text = "This text will be copied to the clipboard.";
const RichEditCtx = struct { slot: *RefSlot };

fn runPresetText(raw: ?*anyopaque) ?*anyopaque {
    const rc: *RichEditCtx = @ptrCast(@alignCast(raw.?));
    zw.ui.adapter.rich_edit_text.setDocumentText(rc.slot.obj, preset_text);
    return null;
}

const clipboard_label_specs = [_]text_inline.RunSpec{
    .{ .text = "Clipboard:", .underline = true },
};
const UnderlineCtx = struct { slot: *RefSlot };

fn runUnderlineLabel(raw: ?*anyopaque) ?*anyopaque {
    const uc: *UnderlineCtx = @ptrCast(@alignCast(raw.?));
    const obj = uc.slot.obj orelse return null;
    text_inline.fill(obj, &clipboard_label_specs);
    return null;
}

fn underlineLabel(ctx: anytype) View {
    const slot = ctx.useRef(?*RefSlot, "cb-clip-label-slot", null);
    if (slot.value == null) slot.value = ctx.elementRef();
    const uc = ctx.useRef(UnderlineCtx, "cb-clip-label-fx", .{ .slot = slot.value.? });
    uc.value.slot = slot.value.?;
    ctx.useEffect("cb-clip-label-fx", @as(u64, @intFromPtr(&clipboard_label_specs)), @ptrCast(&uc.value), runUnderlineLabel, null);
    return ctx.ref(ctx.text("").styled(.{ .padding = .{ 5, 5, 0, 0 } }), slot.value.?);
}

fn presetRichEditBox(ctx: anytype) View {
    const slot = ctx.useRef(?*RefSlot, "cb-edit-slot", null);
    if (slot.value == null) slot.value = ctx.elementRef();
    const rc = ctx.useRef(RichEditCtx, "cb-edit-fx", .{ .slot = slot.value.? });
    rc.value.slot = slot.value.?;
    ctx.useEffect("cb-edit-fx", 0, @ptrCast(&rc.value), runPresetText, null);
    return ctx.ref(ctx.richEditBox(.{}).styled(.{
        .width = 800,
        .height = 100,
        .automation_name = "editor with custom menu",
    }), slot.value.?);
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();
    const s = p.g;

    page_sinks.register("clipboard", &ctx.sender, sinkPush);

    const confirm = ctx.text("Text copied to clipboard!").styled(.{
        .padding = .{ 20, 5, 0, 0 },
        .foreground = .{ .theme = Theme.system_success },
        .visibility = if (st.cb_copy_confirm) .visible else .collapsed,
    });
    const copy_row = ctx.hstack(0, &.{
        ctx.button("Copy Text to the Clipboard", .cb_copy_clicked)
            .styled(.{ .margin = .{ 0, 0, 0, 10 } }),
        confirm,
    });
    const copy_example = ctx.vstack(0, &.{
        copy_row,
        presetRichEditBox(ctx),
    }).styled(.{ .h_align = .left });

    const paste_example = ctx.vstack(0, &.{
        ctx.button("Paste Text from the Clipboard", .cb_paste_clicked)
            .styled(.{ .margin = .{ 0, 0, 0, 10 } }),
        underlineLabel(ctx),
        ctx.text(st.cb_paste_text).styled(.{
            .padding = .{ 5, 5, 0, 0 },
            .text_wrapping = .wrap,
        }),
    }).styled(.{ .h_align = .left });

    const source_image = ctx.image(ctx.fmt("{s}SampleMedia/rainier.jpg", .{s.assets_base})).styled(.{
        .width = 200,
        .height = 150,
        .image_stretch = .uniform_to_fill,
        .h_align = .left,
        .automation_name = "Source image to copy",
    });
    const image_buttons = ctx.hstack(8, &.{
        ctx.button("Copy Image to Clipboard", .cb_copy_image),
        ctx.button("Paste Image from Clipboard", .cb_paste_image),
    });
    const image_status = ctx.text(st.cb_image_status).styled(.{
        .foreground = .{ .theme = Theme.system_success },
        .visibility = if (st.cb_image_status_visible) .visible else .collapsed,
    });
    const pasted_slot = ctx.useRef(?*RefSlot, "cb-pasted-image-slot", null);
    if (pasted_slot.value == null) pasted_slot.value = ctx.elementRef();
    platform_support.setPastedImageSlot(pasted_slot.value.?);
    const paste_image = ctx.ref(ctx.image(ctx.fmt("{s}SampleMedia/rainier.jpg", .{s.assets_base})).styled(.{
        .width = 200,
        .height = 150,
        .image_stretch = .uniform_to_fill,
        .h_align = .left,
        .automation_name = "Pasted image from clipboard",
        .visibility = if (st.cb_pasted_image_visible) .visible else .collapsed,
    }), pasted_slot.value.?);
    const image_example = ctx.vstack(10, &.{
        source_image,
        image_buttons,
        image_status,
        paste_image,
    }).styled(.{ .h_align = .left });

    const files_buttons = ctx.hstack(8, &.{
        ctx.button("Copy Files to Clipboard", .cb_copy_files),
        ctx.button("Paste Files from Clipboard", .cb_paste_files),
    });
    const files_example = ctx.vstack(10, &.{
        files_buttons,
        ctx.text(st.cb_files_status).styled(.{ .text_wrapping = .wrap }),
    }).styled(.{ .h_align = .left });

    const history_box = ctx.textBoxPayload(st.cb_text.slice(), ctx.textChanged("cb-text", cbTextMsg)).styled(.{
        .width = 400,
        .h_align = .left,
        .placeholder_text = "Enter text to copy with options",
        .automation_name = "Text to copy with options",
    });
    const allow_history = ctx.toggleSwitchWith(.{ .cb_allow_history = !st.cb_allow_history }, .{ .header = "Allow in History" }).styled(.{
        .is_on = st.cb_allow_history,
        .automation_name = "Allow clipboard content in history",
    });
    const allow_roaming = ctx.toggleSwitchWith(.{ .cb_allow_roaming = !st.cb_allow_roaming }, .{ .header = "Allow Roaming" }).styled(.{
        .is_on = st.cb_allow_roaming,
        .automation_name = "Allow clipboard content to roam",
    });
    const history_toggles = ctx.hstack(16, &.{ allow_history, allow_roaming });
    const history_example = ctx.vstack(10, &.{
        history_box,
        history_toggles,
        ctx.button("Copy with Options", .cb_copy_options),
        ctx.text(st.cb_history_status).styled(.{ .text_wrapping = .wrap }),
        ctx.hstack(16, &.{
            ctx.text(st.cb_history_enabled).styled(label_style),
            ctx.text(st.cb_roaming_enabled).styled(label_style),
        }),
    }).styled(.{ .h_align = .left });

    const other_buttons = ctx.hstack(8, &.{
        ctx.button("Show Clipboard Formats", .cb_show_formats),
        ctx.button("Clear Clipboard", .cb_clear),
    });
    const monitor = ctx.toggleSwitchWith(.cb_monitor_toggle, .{ .header = "Monitor ContentChanged" }).styled(.{
        .automation_name = "Monitor clipboard content changed event",
    });
    const other_example = ctx.vstack(10, &.{
        other_buttons,
        monitor,
        ctx.text(st.cb_other_status).styled(.{ .text_wrapping = .wrap }),
    }).styled(.{ .h_align = .left });

    const cards = a.alloc(View, 6) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_copy, "header"),
        .example = copy_example,
        .source = sample_def.section(source_copy, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[1] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_paste, "header"),
        .example = paste_example,
        .source = sample_def.section(source_paste, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[2] = ce.renderAs(Msg, ctx, .{
        .header = "Copy and paste an image",
        .example = image_example,
        .source = "// Clipboard.SetBitmap / GetBitmapAsync (image clipboard)",
        .source_open = s.source_open,
    }, wrap);
    cards[3] = ce.renderAs(Msg, ctx, .{
        .header = "Copy and paste files",
        .example = files_example,
        .source = "// Clipboard.SetStorageItems / GetStorageItemsAsync",
        .source_open = s.source_open,
    }, wrap);
    cards[4] = ce.renderAs(Msg, ctx, .{
        .header = "Clipboard history and roaming options",
        .example = history_example,
        .source = "// ClipboardContentOptions: IsAllowedInHistory / IsRoamable",
        .source_open = s.source_open,
    }, wrap);
    cards[5] = ce.renderAs(Msg, ctx, .{
        .header = "Other clipboard operations",
        .example = other_example,
        .source = "// Clipboard.GetContent().AvailableFormats / Clipboard.Clear()",
        .source_open = s.source_open,
    }, wrap);

    return model.pageAs(Msg, ctx, s, "Clipboard", "Use the Clipboard API to copy and paste text, images, and files. Configure clipboard history and roaming options, monitor content changes, and inspect available formats.", cards, wrap);
}
