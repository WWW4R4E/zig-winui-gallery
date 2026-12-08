const std = @import("std");

const zw = @import("zig_winui_reactor");
const RefSlot = zw.ui.ir.RefSlot;

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
const Style = model.Style;
const Theme = model.Theme;
const Gen = model.gen_enums;
pub const Props = @import("../../page_components.zig").Props;
const platform_support = @import("../../platform_support.zig");
const rich_inline = @import("../../rich_inline.zig");

const desc_style: Style = .{
    .font_size = 12,
    .foreground = .{ .theme = Theme.secondary_text },
    .text_wrapping = .wrap,
};
const label_style: Style = .{ .font_size = 14 };
const options_label: Style = .{
    .font_size = 14,
    .foreground = .{ .theme = Theme.primary_text },
};
const folder_box_style: Style = .{
    .foreground = .{ .theme = Theme.accent_text },
    .is_read_only = true,
    .placeholder_text = "Optional",
};

const intro_runs = [_]rich_inline.RunSpec{
    .{ .text = "The picker reopens in the " },
    .{ .text = "last selected location and view", .semi_bold = true },
    .{ .text = ". The " },
    .{ .text = "SuggestedStartLocation", .semi_bold = true, .font_family = "Consolas" },
    .{ .text = " and " },
    .{ .text = "ViewMode", .semi_bold = true, .font_family = "Consolas" },
    .{ .text = " are only applied the " },
    .{ .text = "first time", .semi_bold = true },
    .{ .text = " the picker is opened (for example, right after app installation or when no previous selection exists)." },
};
const intro_paras = [_]rich_inline.ParagraphSpec{.{ .runs = &intro_runs }};

const IntroCtx = struct {
    slot: *RefSlot,
    paragraphs: []const rich_inline.ParagraphSpec,
};

fn runIntroFill(raw: ?*anyopaque) ?*anyopaque {
    const ic: *IntroCtx = @ptrCast(@alignCast(raw.?));
    const obj = ic.slot.obj orelse return null;
    rich_inline.fillParagraphs(obj, ic.paragraphs);

    _ = rich_inline.setTextSelectionEnabled(obj, false);
    return null;
}

fn introBlock(comptime M: type, ctx: *zw.ui.component.ViewCtx(M)) View {
    const slot = ctx.useRef(?*RefSlot, "sp-intro-slot", null);
    if (slot.value == null) slot.value = ctx.elementRef();
    const ic = ctx.useRef(IntroCtx, "sp-intro-fx", .{ .slot = slot.value.?, .paragraphs = &intro_paras });
    ic.value.slot = slot.value.?;
    ic.value.paragraphs = &intro_paras;
    const fp: u64 = @intCast(@intFromPtr(&intro_paras));
    ctx.useEffect("sp-intro-fx", fp, @ptrCast(&ic.value), runIntroFill, null);

    return ctx.ref(ctx.richTextBlock(.{ .text_wrapping = .wrap }).styled(.{
        .margin = .{ 0, 12, 12, 12 },
    }), slot.value.?);
}

const file_types = [_][]const u8{ "All Files (*)", "Text Files (*.txt)", "Images (*.jpg, *.png)" };
const locations = [_][]const u8{
    "DocumentsLibrary", "ComputerFolder",  "Desktop",       "Downloads",
    "MusicLibrary",     "PicturesLibrary", "VideosLibrary", "Objects3D",
    "Unspecified",
};
const view_modes = [_][]const u8{ "List", "Thumbnail" };
const extensions = [_][]const u8{ ".txt", ".json", ".xml" };

const thumb_modes = [_][]const u8{
    "PicturesView", "VideosView", "MusicView", "DocumentsView", "SingleItem", "ListView",
};

pub const State = struct {
    send: *const fn (model.Msg) void,

    sp_commit_folder: model.read.Text = model.read.Text.fromSlice("Pick Folder"),
    sp_commit_multi: model.read.Text = model.read.Text.fromSlice("Pick Files"),
    sp_commit_save: model.read.Text = model.read.Text.fromSlice("Save File"),
    sp_commit_single: model.read.Text = model.read.Text.fromSlice("Pick File"),
    sp_content: model.read.Text = model.read.Text.fromSlice("Hello, WinUI!"),
    sp_default_ext: i32 = 0,
    sp_file_name: model.read.Text = model.read.Text.fromSlice("NewDocument"),
    sp_file_type_multi: i32 = 0,
    sp_file_type_single: i32 = 0,
    sp_json_checked: bool = false,
    sp_location_folder: i32 = 0,
    sp_location_multi: i32 = 0,
    sp_location_save: i32 = 0,
    sp_location_single: i32 = 0,
    sp_thumb_mode: i32 = 0,
    sp_thumb_size: f64 = 200,
    sp_txt_checked: bool = false,
    sp_view_folder: i32 = 0,
    sp_view_multi: i32 = 0,
    sp_view_single: i32 = 0,
    sp_xml_checked: bool = false,
};

pub const Msg = union(enum) {
    sp_content_changed: model.read.Text,
    sp_commit_single_changed: model.read.Text,
    sp_commit_multi_changed: model.read.Text,
    sp_commit_save_changed: model.read.Text,
    sp_commit_folder_changed: model.read.Text,
    sp_file_name_changed: model.read.Text,
    sp_folder_path_changed: model.read.Text,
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
        .sp_content_changed => |t| {
            st.sp_content = t;
            st.send(.{ .sp_content_changed = t });
        },
        .sp_commit_single_changed => |t| {
            st.sp_commit_single = t;
            st.send(.{ .sp_commit_single_changed = t });
        },
        .sp_commit_multi_changed => |t| {
            st.sp_commit_multi = t;
            st.send(.{ .sp_commit_multi_changed = t });
        },
        .sp_commit_save_changed => |t| {
            st.sp_commit_save = t;
            st.send(.{ .sp_commit_save_changed = t });
        },
        .sp_commit_folder_changed => |t| {
            st.sp_commit_folder = t;
            st.send(.{ .sp_commit_folder_changed = t });
        },
        .sp_file_name_changed => |t| {
            st.sp_file_name = t;
            st.send(.{ .sp_file_name_changed = t });
        },
        .sp_folder_path_changed => |t| st.send(.{ .sp_folder_path_changed = t }),
        .sp_file_type_single => |v| {
            st.sp_file_type_single = v;
            st.send(.{ .sp_file_type_single = v });
        },
        .sp_file_type_multi => |v| {
            st.sp_file_type_multi = v;
            st.send(.{ .sp_file_type_multi = v });
        },
        .sp_location_single => |v| {
            st.sp_location_single = v;
            st.send(.{ .sp_location_single = v });
        },
        .sp_location_multi => |v| {
            st.sp_location_multi = v;
            st.send(.{ .sp_location_multi = v });
        },
        .sp_location_save => |v| {
            st.sp_location_save = v;
            st.send(.{ .sp_location_save = v });
        },
        .sp_location_folder => |v| {
            st.sp_location_folder = v;
            st.send(.{ .sp_location_folder = v });
        },
        .sp_view_single => |v| {
            st.sp_view_single = v;
            st.send(.{ .sp_view_single = v });
        },
        .sp_view_multi => |v| {
            st.sp_view_multi = v;
            st.send(.{ .sp_view_multi = v });
        },
        .sp_view_folder => |v| {
            st.sp_view_folder = v;
            st.send(.{ .sp_view_folder = v });
        },
        .sp_default_ext => |v| {
            st.sp_default_ext = v;
            st.send(.{ .sp_default_ext = v });
        },
        .sp_thumb_mode => |v| {
            st.sp_thumb_mode = v;
            st.send(.{ .sp_thumb_mode = v });
        },
        .sp_thumb_size => |v| st.send(.{ .sp_thumb_size = v }),
        .sp_txt_checked => |v| {
            st.sp_txt_checked = v;
            st.send(.{ .sp_txt_checked = v });
        },
        .sp_json_checked => |v| {
            st.sp_json_checked = v;
            st.send(.{ .sp_json_checked = v });
        },
        .sp_xml_checked => |v| {
            st.sp_xml_checked = v;
            st.send(.{ .sp_xml_checked = v });
        },
        .sp_pick_single => st.send(.sp_pick_single),
        .sp_pick_multi => st.send(.sp_pick_multi),
        .sp_save_file => st.send(.sp_save_file),
        .sp_pick_folder => st.send(.sp_pick_folder),
        .sp_pick_thumb => st.send(.sp_pick_thumb),
        .sp_select_folder => st.send(.sp_select_folder),
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

fn makeContent(text: []const u8) Msg {
    return .{ .sp_content_changed = model.read.Text.fromSlice(text) };
}
fn makeCommitSingle(text: []const u8) Msg {
    return .{ .sp_commit_single_changed = model.read.Text.fromSlice(text) };
}
fn makeCommitMulti(text: []const u8) Msg {
    return .{ .sp_commit_multi_changed = model.read.Text.fromSlice(text) };
}
fn makeCommitSave(text: []const u8) Msg {
    return .{ .sp_commit_save_changed = model.read.Text.fromSlice(text) };
}
fn makeCommitFolder(text: []const u8) Msg {
    return .{ .sp_commit_folder_changed = model.read.Text.fromSlice(text) };
}
fn makeFileName(text: []const u8) Msg {
    return .{ .sp_file_name_changed = model.read.Text.fromSlice(text) };
}
fn makeFolderPath(text: []const u8) Msg {
    return .{ .sp_folder_path_changed = model.read.Text.fromSlice(text) };
}
fn makeFileTypeSingle(i: i32) Msg {
    return .{ .sp_file_type_single = i };
}
fn makeFileTypeMulti(i: i32) Msg {
    return .{ .sp_file_type_multi = i };
}
fn makeLocationSingle(i: i32) Msg {
    return .{ .sp_location_single = i };
}
fn makeLocationMulti(i: i32) Msg {
    return .{ .sp_location_multi = i };
}
fn makeLocationSave(i: i32) Msg {
    return .{ .sp_location_save = i };
}
fn makeLocationFolder(i: i32) Msg {
    return .{ .sp_location_folder = i };
}
fn makeViewSingle(i: i32) Msg {
    return .{ .sp_view_single = i };
}
fn makeViewMulti(i: i32) Msg {
    return .{ .sp_view_multi = i };
}
fn makeViewFolder(i: i32) Msg {
    return .{ .sp_view_folder = i };
}
fn makeDefaultExt(i: i32) Msg {
    return .{ .sp_default_ext = i };
}
fn makeThumbMode(i: i32) Msg {
    return .{ .sp_thumb_mode = i };
}
fn makeThumbSize(v: f64) Msg {
    return .{ .sp_thumb_size = v };
}

fn headerText(comptime M: type, ctx: *zw.ui.component.ViewCtx(M), text: []const u8) View {
    return ctx.text(text).styled(options_label);
}

fn comboBoxWithHeader(comptime M: type, comptime maker: *const fn (i32) M, ctx: *zw.ui.component.ViewCtx(M), header: []const u8, items: []const []const u8, selected: i32) View {
    return ctx.comboBoxWithPayload(items, ctx.selectionChanged("sp-cb", maker), .{ .header = header })
        .styled(.{ .width = 200, .selected_index = selected });
}

fn textBoxWithHeader(comptime M: type, comptime maker: *const fn ([]const u8) M, ctx: *zw.ui.component.ViewCtx(M), header: []const u8, value: []const u8, placeholder: ?[]const u8) View {
    return ctx.textBoxConfig(.{
        .text = value,
        .header = header,
        .on_text_changed = ctx.textChanged("sp-tb", maker),
    }).styled(.{
        .placeholder_text = placeholder,
        .foreground = .{ .theme = Theme.primary_text },
    });
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();

    const s = p.g;

    const info_bar = ctx.infoBarWith("", "", .{
        .is_closable = false,
        .content = introBlock(Msg, ctx),
    }).styled(.{
        .margin = .{ 0, -8, 0, 0 },
    });

    const single_example = ctx.vstack(8, &.{
        ctx.button("Pick a single file", .sp_pick_single),
        ctx.text(s.sp_single_result).styled(label_style),
    }).styled(.{ .h_align = .left });
    const single_options = ctx.vstack(8, &.{
        comboBoxWithHeader(Msg, makeFileTypeSingle, ctx, "File type", &file_types, st.sp_file_type_single),
        textBoxWithHeader(Msg, makeCommitSingle, ctx, "Commit button text", st.sp_commit_single.slice(), "Open"),
        comboBoxWithHeader(Msg, makeLocationSingle, ctx, "Suggested start location", &locations, st.sp_location_single),
        comboBoxWithHeader(Msg, makeViewSingle, ctx, "View mode", &view_modes, st.sp_view_single),
    });

    const multi_example = ctx.vstack(8, &.{
        ctx.button("Pick multiple files", .sp_pick_multi),
        ctx.text(s.sp_multi_result).styled(label_style),
    }).styled(.{ .h_align = .left });
    const multi_options = ctx.vstack(8, &.{
        comboBoxWithHeader(Msg, makeFileTypeMulti, ctx, "File type", &file_types, st.sp_file_type_multi),
        textBoxWithHeader(Msg, makeCommitMulti, ctx, "Commit button text", st.sp_commit_multi.slice(), "Open"),
        comboBoxWithHeader(Msg, makeLocationMulti, ctx, "Suggested start location", &locations, st.sp_location_multi),
        comboBoxWithHeader(Msg, makeViewMulti, ctx, "View mode", &view_modes, st.sp_view_multi),
    });

    const save_example = ctx.vstack(8, &.{
        ctx.textBoxConfig(.{
            .text = st.sp_content.slice(),
            .header = "File content",
            .on_text_changed = ctx.textChanged("sp-content", makeContent),
            .text_wrapping = .wrap,
            .accepts_return = true,
        }).styled(.{
            .width = 500,
            .height = 200,
            .h_align = .left,
        }),
        ctx.button("Save a file", .sp_save_file),
        ctx.text(s.sp_save_result).styled(label_style),
    }).styled(.{ .h_align = .left });
    const folder_pick_row = ctx.hstack(8, &.{
        ctx.textBoxPayload(s.sp_folder_path.slice(), ctx.textChanged("sp-folder", makeFolderPath)).styled(folder_box_style),
        ctx.buttonWith(ctx.fontIcon(.{ .glyph = "\u{F89A}", .font_size = 16 }), .sp_select_folder).styled(.{
            .width = 32,
            .height = 32,
            .automation_name = "Select folder",
            .tool_tip = "Select folder",
        }),
    });
    const save_options = ctx.vstack(8, &.{
        ctx.text("File types:").styled(label_style),
        ctx.checkBox("Text Files (*.txt)", .{ .sp_txt_checked = true }, .{ .sp_txt_checked = false })
            .styled(.{ .is_checked = if (st.sp_txt_checked) .checked else .unchecked }),
        ctx.checkBox("JSON Files (*.json)", .{ .sp_json_checked = true }, .{ .sp_json_checked = false })
            .styled(.{ .is_checked = if (st.sp_json_checked) .checked else .unchecked }),
        ctx.checkBox("XML Files (*.xml)", .{ .sp_xml_checked = true }, .{ .sp_xml_checked = false })
            .styled(.{ .is_checked = if (st.sp_xml_checked) .checked else .unchecked }),
        comboBoxWithHeader(Msg, makeDefaultExt, ctx, "Default extension", &extensions, st.sp_default_ext),
        textBoxWithHeader(Msg, makeFileName, ctx, "Suggested file name", st.sp_file_name.slice(), null),
        textBoxWithHeader(Msg, makeCommitSave, ctx, "Commit button text", st.sp_commit_save.slice(), "Save"),
        comboBoxWithHeader(Msg, makeLocationSave, ctx, "Suggested start location", &locations, st.sp_location_save),
        ctx.vstack(2, &.{
            ctx.text("Suggested folder ").styled(options_label),
            folder_pick_row,
        }),
    });

    const folder_example = ctx.vstack(8, &.{
        ctx.button("Pick a folder", .sp_pick_folder),
        ctx.text(s.sp_folder_result).styled(label_style),
    }).styled(.{ .h_align = .left });
    const folder_options = ctx.vstack(8, &.{
        textBoxWithHeader(Msg, makeCommitFolder, ctx, "Commit button text", st.sp_commit_folder.slice(), "Select Folder"),
        comboBoxWithHeader(Msg, makeLocationFolder, ctx, "Suggested start location", &locations, st.sp_location_folder),
        comboBoxWithHeader(Msg, makeViewFolder, ctx, "View mode", &view_modes, st.sp_view_folder),
    });

    const thumb_slot = ctx.useRef(?*RefSlot, "sp-thumb-image-slot", null);
    if (thumb_slot.value == null) thumb_slot.value = ctx.elementRef();
    platform_support.setThumbImageSlot(thumb_slot.value.?);
    const thumb_example = ctx.hstack(8, &.{
        ctx.vstack(8, &.{
            ctx.button("Pick a file", .sp_pick_thumb),
            ctx.text(s.sp_thumb_result).styled(.{ .text_wrapping = .wrap }),
        }),
        ctx.border(ctx.ref(ctx.image(ctx.fmt("{s}SampleMedia/rainier.jpg", .{s.assets_base})).styled(.{
            .image_stretch = .uniform,
            .automation_name = "File thumbnail",
        }), thumb_slot.value.?), .{}).styled(.{
            .width = 160,
            .height = 160,
            .background = .{ .theme = Theme.ref("SubtleFillColorTertiaryBrush") },
            .corner_radius = .{ 4, 4, 4, 4 },
            .h_align = .left,
        }),
    });
    const thumb_options = ctx.vstack(8, &.{
        comboBoxWithHeader(Msg, makeThumbMode, ctx, "Thumbnail mode", &thumb_modes, st.sp_thumb_mode),
        ctx.vstack(2, &.{
            headerText(Msg, ctx, "Requested size (px)"),
            ctx.numberBox(.{
                .value = st.sp_thumb_size,
                .minimum = 16,
                .maximum = 1024,
                .spin_button_placement = .@"inline",
            }).styled(.{ .width = 200 }),
        }),
    });

    const cards = a.alloc(View, 6) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = info_bar;
    cards[1] = ce.renderAs(Msg, ctx, .{
        .header = "Pick single file",
        .example = single_example,
        .options = single_options,
        .source = "// FileOpenPicker.PickSingleFileAsync()",
        .source_open = s.source_open,
    }, wrap);
    cards[2] = ce.renderAs(Msg, ctx, .{
        .header = "Pick multiple files",
        .example = multi_example,
        .options = multi_options,
        .source = "// FileOpenPicker.PickMultipleFilesAsync()",
        .source_open = s.source_open,
    }, wrap);
    cards[3] = ce.renderAs(Msg, ctx, .{
        .header = "Save file",
        .example = save_example,
        .options = save_options,
        .source = "// FileSavePicker.PickSaveFileAsync()",
        .source_open = s.source_open,
    }, wrap);
    cards[4] = ce.renderAs(Msg, ctx, .{
        .header = "Pick folder",
        .example = folder_example,
        .options = folder_options,
        .source = "// FolderPicker.PickSingleFolderAsync()",
        .source_open = s.source_open,
    }, wrap);
    cards[5] = ce.renderAs(Msg, ctx, .{
        .header = "Pick a file and display its thumbnail",
        .example = thumb_example,
        .options = thumb_options,
        .source = "// StorageFile.GetThumbnailAsync(ThumbnailMode, size)",
        .source_open = s.source_open,
    }, wrap);

    return model.pageAs(Msg, ctx, s, "Storage pickers", "Use the FileOpenPicker, FileSavePicker, and FolderPicker APIs to let users select files and folders in a secure way.", cards, wrap);
}
