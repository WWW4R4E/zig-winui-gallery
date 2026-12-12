const std = @import("std");

const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");
const RefSlot = zw.ui.ir.RefSlot;
const format_bridge = zw.ui.adapter.rich_edit_format;

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const page_sinks = @import("../../page_sinks.zig");
const platform_support = @import("../../platform_support.zig");
const View = model.View;
const Theme = model.Theme;
const sample_code_presenter = @import("../../sample_code_presenter.zig");
const theme_switch = @import("../../theme_switch.zig");
pub const Props = @import("../../page_components.zig").Props;
const ri = @import("../../rich_inline.zig");
const rich = @import("../../SampleSupport/gallery_1to1_rich.zig");
const mathml_format = @import("../../SampleSupport/mathml_format.zig");

pub const State = struct {
    send: *const fn (model.Msg) void,
    math_code: []const u8 = "<!-- No MathML content -->",
    math_formula: ?[]const u8 = null,
    bold_tick: u64 = 0,
    italic_tick: u64 = 0,
    color: u32 = 0xFF008000,
    color_tick: u64 = 0,
    find_text: []const u8 = "",
    find_tick: u64 = 0,
    reb_rtf_status: []const u8 = "",
};

pub const Msg = union(enum) {
    math_changed: model.read.Text,
    set_formula,
    bold,
    italic,
    color_set: u32,
    find_changed: model.read.Text,
    reb_open_rtf,
    reb_save_rtf,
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
    page_sinks.unregister("rich-edit-box", &inst.vctx.sender);
}

pub fn create(p: Props, _: *anyopaque) !State {
    return .{ .send = p.send };
}

fn mirrorRoot(st: *State, rm: model.Msg) void {
    switch (rm) {
        .sp_picked => |r| {
            const owned = r.path;
            const path = owned orelse "";
            const fmt = std.fmt.allocPrint;
            const a = std.heap.page_allocator;
            switch (r.which) {
                .rtf_open => {
                    st.reb_rtf_status = if (owned != null)
                        fmt(a, "Opened: {s}", .{path}) catch "Opened"
                    else
                        "Open canceled.";
                    if (owned != null and path.len != 0) {
                        const io = std.Io.Threaded.global_single_threaded.io();
                        if (std.Io.Dir.cwd().readFileAlloc(io, path, a, std.Io.Limit.limited(64 * 1024 * 1024))) |bytes| {
                            defer a.free(bytes);
                            if (!zw.ui.adapter.rich_edit_text.setRtfText(bytes)) {
                                zw.log.err("gallery: load RTF content failed\n", .{});
                            }
                        } else |e| {
                            zw.log.err("gallery: read RTF file failed: {s}\n", .{@errorName(e)});
                        }
                    }
                },
                .rtf_save => {
                    st.reb_rtf_status = if (owned != null)
                        fmt(a, "Saved: {s}", .{path}) catch "Saved"
                    else
                        "Save canceled.";
                    if (owned != null and path.len != 0) {
                        if (zw.ui.adapter.rich_edit_text.getRtfText()) |rtf| {
                            defer a.free(rtf);
                            zw.ui.storage_pickers.writeTextFile(path, rtf) catch |e| {
                                zw.log.err("gallery: save RTF content failed: {s}\n", .{@errorName(e)});
                            };
                        }
                    }
                },
                else => {},
            }
        },
        else => {},
    }
}

pub fn update(st: *State, m: Msg, _: *anyopaque) void {
    switch (m) {
        .math_changed => |t| {
            const v = t.slice();
            st.math_code = if (v.len == 0)
                "<!-- No MathML content -->"
            else
                mathml_format.format(std.heap.page_allocator, v) catch
                    (std.heap.page_allocator.dupe(u8, v) catch "<!-- No MathML content -->");
        },
        .set_formula => {
            st.math_formula = if (theme_switch.isDark())
                std.mem.replaceOwned(u8, std.heap.page_allocator, model.reb_sample_formula, "mathcolor=\"#000000\"", "mathcolor=\"#FFFFFF\"") catch model.reb_sample_formula
            else
                model.reb_sample_formula;
        },
        .bold => st.bold_tick +%= 1,
        .italic => st.italic_tick +%= 1,
        .color_set => |c| {
            st.color = c;
            st.color_tick +%= 1;
        },
        .find_changed => |t| {
            st.find_text = std.heap.page_allocator.dupe(u8, t.slice()) catch "";
            st.find_tick +%= 1;
        },
        .reb_open_rtf => platform_support.pickRtfOpen() catch |e| {
            zw.log.err("gallery: open RTF pick failed: {s}\n", .{@errorName(e)});
        },
        .reb_save_rtf => platform_support.pickRtfSave() catch |e| {
            zw.log.err("gallery: save RTF pick failed: {s}\n", .{@errorName(e)});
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

const math_paras = [_]ri.ParagraphSpec{
    .{ .margin = .{ 0, 0, 0, 4 }, .runs = &.{.{ .text = "Math mode enables users to have input automatically recognized and converted to math expressions while being received." }} },
    .{ .margin = .{ 0, 0, 0, 4 }, .runs = &.{
        .{ .text = "It uses " },
        .{ .text = "Unicode Nearly Plain-Text Encoding of Mathematics", .link = .{ .uri = "https://www.unicode.org/notes/tn28/" } },
        .{ .text = ", which allows mathematical notation to be represented in a linear format and automatically converted into proper math equations." },
    } },
    .{ .margin = .{ 0, 0, 0, 4 }, .runs = &.{.{ .text = "For example, \"4^2\" is converted to \"4²\", and \"\\pi\" is converted to \"π\"." }} },
    .{ .margin = .{ 0, 0, 0, 4 }, .runs = &.{.{ .text = "Enabling math mode in a RichEditBox automatically switches the input font to Cambria Math. Additionally, toggling math mode clears any existing content and undo stack." }} },
};

const mathml_paras = [_]ri.ParagraphSpec{
    .{ .margin = .{ 0, 0, 0, 4 }, .runs = &.{
        .{ .text = "The " },
        .{ .text = "SetMathML", .semi_bold = true },
        .{ .text = " method takes a " },
        .{ .text = "MathML", .link = .{ .uri = "https://www.w3.org/Math/" } },
        .{ .text = " string and displays the equation in the " },
        .{ .text = "RichEditBox", .semi_bold = true },
        .{ .text = " .  It replaces any existing equation with the new one." },
    } },
    .{ .margin = .{ 0, 0, 0, 4 }, .runs = &.{
        .{ .text = "The " },
        .{ .text = "GetMathML", .semi_bold = true },
        .{ .text = " method retrieves the MathML string of the equation from the " },
        .{ .text = "RichEditBox", .semi_bold = true },
        .{ .text = " . However, it only works if the equation is in a single line. If the text spans multiple lines, it returns an empty string, but the equation will still be rendered correctly." },
    } },
    .{ .margin = .{ 0, 0, 0, 4 }, .runs = &.{
        .{ .text = "Setting the math mode in the " },
        .{ .text = "RichEditBox", .semi_bold = true },
        .{ .text = " is necessary to use these methods. it can be enabled using " },
        .{ .text = "SetMathMode(RichEditMathMode.MathOnly)", .font_family = "Consolas" },
        .{ .text = " ." },
    } },
    .{ .margin = .{ 0, 0, 0, 4 }, .runs = &.{
        .{ .text = "SetMathML", .semi_bold = true },
        .{ .text = " and " },
        .{ .text = "GetMathML", .semi_bold = true },
        .{ .text = " can be used to restore and save equations." },
    } },
};

const source_simple = @embedFile("RichEditBoxSimple.txt");
const source_custom_menu = @embedFile("RichEditBoxCustomMenu.txt");
const source_custom_editor = @embedFile("RichEditBoxCustomEditor.txt");
const source_math = @embedFile("RichEditBoxMath.txt");
const source_mathml = @embedFile("RichEditBoxMathml.txt");

fn editorSlot(ctx: anytype, key: []const u8) *RefSlot {
    const slot_key = std.fmt.allocPrint(ctx.arena.allocator(), "{s}-slot", .{key}) catch key;
    const slot = ctx.useRef(?*RefSlot, slot_key, null);
    if (slot.value == null) slot.value = ctx.elementRef();
    return slot.value.?;
}

fn toolbarButton(ctx: anytype, glyph: []const u8, msg: Msg, name: []const u8) View {
    return ctx.buttonWith(ctx.fontIcon(.{ .glyph = glyph }), msg).styled(.{
        .border_thickness = .{ 0, 0, 0, 0 },
        .background = .{ .solid = 0x00000000 },
        .margin = .{ 0, 0, 8, 0 },
        .tool_tip = name,
        .automation_name = name,
    });
}

fn mathChanged(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    var t = model.read.Text{};
    t.len = model.read.richEditMathOf(sender, &t.buf, &t.truncated);
    return .{ .math_changed = t };
}

fn makeFind(text: []const u8) Msg {
    return .{ .find_changed = model.read.Text.fromSlice(text) };
}

const ToolbarCtx = struct {
    slot: *RefSlot,
    bold_tick: u64,
    italic_tick: u64,
    color_tick: u64,
    find_tick: u64,
    color: u32,
    find_text: []const u8,
};

fn runBold(raw: ?*anyopaque) ?*anyopaque {
    const c: *ToolbarCtx = @ptrCast(@alignCast(raw.?));
    if (c.bold_tick == 0) return null;
    format_bridge.setBold(c.slot, 3) catch {};
    return null;
}
fn runItalic(raw: ?*anyopaque) ?*anyopaque {
    const c: *ToolbarCtx = @ptrCast(@alignCast(raw.?));
    if (c.italic_tick == 0) return null;
    format_bridge.setItalic(c.slot, 3) catch {};
    return null;
}
fn runColor(raw: ?*anyopaque) ?*anyopaque {
    const c: *ToolbarCtx = @ptrCast(@alignCast(raw.?));
    if (c.color_tick == 0) return null;
    format_bridge.setForegroundColor(c.slot, c.color) catch {};
    return null;
}
fn runFind(raw: ?*anyopaque) ?*anyopaque {
    const c: *ToolbarCtx = @ptrCast(@alignCast(raw.?));
    if (c.find_tick == 0 or c.find_text.len == 0) return null;
    format_bridge.findHighlight(c.slot, c.find_text, 0xFFFFFF00) catch {};
    return null;
}

const swatches = [_]struct { name: []const u8, argb: u32 }{
    .{ .name = "Red", .argb = 0xFFFF0000 },
    .{ .name = "Orange", .argb = 0xFFFFA500 },
    .{ .name = "Yellow", .argb = 0xFFFFFF00 },
    .{ .name = "Green", .argb = 0xFF008000 },
    .{ .name = "Blue", .argb = 0xFF0000FF },
    .{ .name = "Indigo", .argb = 0xFF4B0082 },
    .{ .name = "Violet", .argb = 0xFFEE82EE },
    .{ .name = "Gray", .argb = 0xFF808080 },
};

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();

    const s = p.g;

    page_sinks.register("rich-edit-box", &ctx.sender, sinkPush);

    const box1 = ctx.richEditBox(.{}).styled(.{
        .automation_name = "simple text editor",
        .h_align = .stretch,
    });

    const box2 = ctx.richEditBox(.{}).styled(.{
        .width = 800,
        .height = 200,
        .h_align = .left,
        .automation_name = "editor with custom menu",
        .share_menu = true,
    });

    var swatch_cells: [swatches.len]View = undefined;
    for (swatches, 0..) |sw, i| {
        const rect = ctx.rectangle(.{ .radius_x = null, .radius_y = null, .stroke_thickness = null }).styled(.{
            .fill = .{ .solid = sw.argb },
            .width = 32,
            .height = 32,
        });
        swatch_cells[i] = ctx.buttonWith(rect, .{ .color_set = sw.argb }).styled(.{
            .padding = .{ 0, 0, 0, 0 },
            .min_width = 0,
            .min_height = 0,
            .margin = .{ 6, 6, 6, 6 },
            .automation_name = sw.name,
        });
    }
    const palette = ctx.variableSizedWrapGrid(&swatch_cells, .{
        .item_height = 32,
        .item_width = 32,
        .maximum_rows_or_columns = 3,
        .orientation = .horizontal,
    });
    const color_flyout = ctx.flyout(palette, .{ .placement = .bottom });

    const open_file_button = toolbarButton(ctx, "\u{E8E5}", .reb_open_rtf, "Open file").named("openFileButton");
    const save_button = toolbarButton(ctx, "\u{E74E}", .reb_save_rtf, "Save file").rightOf("openFileButton");
    const bold_button = toolbarButton(ctx, "\u{E8DD}", .bold, "Bold").leftOf("italicButton");
    const italic_button = toolbarButton(ctx, "\u{E8DB}", .italic, "Italic").named("italicButton").leftOf("fontColorButton");
    const font_color_button = ctx.dropDownButton(ctx.symbolIcon(.{ .symbol = .font_color }), color_flyout, .{}).styled(.{
        .border_thickness = .{ 0, 0, 0, 0 },
        .background = .{ .solid = 0x00000000 },
        .tool_tip = "Font color",
        .automation_name = "Font color",
    }).named("fontColorButton").alignRightWithPanel(true);
    const find_row = ctx.hstack(0, &.{
        ctx.text("Find:").styled(.{ .v_align = .center, .margin = .{ 0, 0, 0, 4 } }),
        ctx.textBoxConfig(.{ .on_text_changed = ctx.textChanged("reb-find", makeFind) }).styled(.{
            .width = 224,
            .margin = .{ 10, 0, 0, 0 },
            .placeholder_text = "Enter search text",
        }),
    }).styled(.{ .margin = .{ 0, 10, 0, 0 } }).below("editor").alignLeftWith("editor");

    const editor3_slot = editorSlot(ctx, "reb-editor");
    zw.ui.adapter.rich_edit_text.setRtfEditorSlot(editor3_slot);
    const tb = ctx.useRef(ToolbarCtx, "reb-toolbar-ctx", .{
        .slot = editor3_slot,
        .bold_tick = st.bold_tick,
        .italic_tick = st.italic_tick,
        .color_tick = st.color_tick,
        .find_tick = st.find_tick,
        .color = st.color,
        .find_text = st.find_text,
    });
    tb.value.slot = editor3_slot;
    tb.value.bold_tick = st.bold_tick;
    tb.value.italic_tick = st.italic_tick;
    tb.value.color_tick = st.color_tick;
    tb.value.find_tick = st.find_tick;
    tb.value.color = st.color;
    tb.value.find_text = st.find_text;
    ctx.useEffect("reb-bold", st.bold_tick, @ptrCast(&tb.value), runBold, null);
    ctx.useEffect("reb-italic", st.italic_tick, @ptrCast(&tb.value), runItalic, null);
    ctx.useEffect("reb-color", st.color_tick, @ptrCast(&tb.value), runColor, null);
    ctx.useEffect("reb-find", st.find_tick, @ptrCast(&tb.value), runFind, null);

    const editor = ctx.ref(ctx.richEditBox(.{}).styled(.{
        .height = 200,
        .min_width = 300,
        .h_align = .stretch,
        .automation_name = "Custom editor",
    }), editor3_slot).named("editor").below("openFileButton").alignLeftWithPanel(true).alignRightWithPanel(true);
    const custom_editor = ctx.relativePanel(&.{
        open_file_button,
        save_button,
        bold_button,
        italic_button,
        font_color_button,
        editor,
        find_row,
    }, .{}).styled(.{
        .margin = .{ 0, 0, 0, 20 },
        .h_align = .stretch,
    });

    const math_intro = rich.block(ctx, "reb-math-intro", &math_paras, null);
    const math_editor = ctx.richEditBox(.{ .math_mode = 1 }).styled(.{
        .width = 724,
        .height = 80,
        .font_size = 16,
        .h_align = .left,
    });
    const math_example = ctx.vstack(8, &.{ math_intro, math_editor });

    const mathml_intro = rich.block(ctx, "reb-mathml-intro", &mathml_paras, null);
    const mathml_editor = ctx.richEditBox(.{
        .math_mode = 1,
        .math = st.math_formula,
        .on_text_changed = ctx.payloadClick("reb-mathml-text", mathChanged),
    }).styled(.{ .width = 724, .height = 80, .font_size = 16, .h_align = .left });
    const mathml_label = ctx.text("MathML Code").styled(.{
        .font_weight = 600,
        .margin = .{ 0, 0, 0, -8 },
    });
    const mathml_code = sample_code_presenter.presenterAs(Msg, ctx, st.math_code, .{
        .key = "reb-mathml-code",
        .padding = .{ 0, 8, 8, 0 },
        .root = .{
            .background = .{ .theme = Theme.ref("CardBackgroundFillColorDefaultBrush") },
            .corner_radius = .{ 4, 4, 4, 4 },
            .max_height = 450,
            .h_align = .stretch,
        },
    }, wrap);
    const mathml_example = ctx.vstack(16, &.{ mathml_intro, mathml_editor, mathml_label, mathml_code });
    const set_formula = ctx.button("Set sample formula", .set_formula)
        .styled(.{ .apply_style = "AccentButtonStyle" });

    const cards = a.alloc(View, 5) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_simple, "header"),
        .example = box1,
        .horizontal_content_alignment = .stretch,
        .source = sample_def.section(source_simple, "xaml"),
        .source_open = false,
    }, wrap);
    cards[1] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_custom_menu, "header"),
        .example = box2,
        .source = sample_def.section(source_custom_menu, "xaml"),
        .source_open = false,
    }, wrap);
    cards[2] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_custom_editor, "header"),
        .example = custom_editor,
        .horizontal_content_alignment = .stretch,
        .source = sample_def.section(source_custom_editor, "xaml"),
        .source_open = false,
    }, wrap);
    cards[3] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_math, "header"),
        .example = math_example,
        .source = sample_def.section(source_math, "xaml"),
        .source_open = false,
    }, wrap);
    cards[4] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_mathml, "header"),
        .example = mathml_example,
        .options = set_formula,
        .horizontal_content_alignment = .stretch,
        .source = sample_def.section(source_mathml, "xaml"),
        .source_open = false,
    }, wrap);
    return model.pageAs(Msg, ctx, s, "RichEditBox", "You can use a RichEditBox control to enter and edit rich text documents that contain formatted text, hyperlinks, and images. By default, the RichEditBox supports spell checking. You can make a RichEditBox read-only by setting its IsReadOnly property to true.", cards, wrap);
}
