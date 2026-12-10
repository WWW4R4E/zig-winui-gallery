const std = @import("std");

const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");
const dlg = zw.ui.content_dialog;
const RefSlot = zw.ui.ir.RefSlot;

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;

const colors = [_][]const u8{ "Blue", "Green", "Red", "Yellow" };
const fonts = [_][]const u8{ "Arial", "Comic Sans MS", "Courier New", "Segoe UI", "Times New Roman" };
const font_sizes = [_][]const u8{ "8", "9", "10", "11", "12", "14", "16", "18", "20", "24", "28", "36", "48", "72" };

const source_inline = @embedFile("ComboBoxInline.txt");
const source_fonts = @embedFile("ComboBoxFonts.txt");
const source_editable = @embedFile("ComboBoxEditable.txt");

pub const State = struct {
    send: *const fn (model.Msg) void,
    combo_color: ?u32 = null,
    combo_font_index: i32 = 2,
    combo_font_size: f64 = 0,
    cbx3_text_tick: u64 = 0,
    cbx3_invalid: bool = false,
    cbx3_selected_index: i32 = 2,
};

pub const Msg = union(enum) {
    combo_color_i: i32,
    combo_font_changed: i32,
    combo_font_size_changed: f64,
    cbx3_text_submitted: struct { value: f64, invalid: bool, index: i32 },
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
        .combo_color_i => |i| st.combo_color = if (i >= 0 and i < 4) switch (i) {
            0 => 0xFF0000FF,
            1 => 0xFF008000,
            2 => 0xFFFF0000,
            else => 0xFFFFFF00,
        } else null,
        .combo_font_changed => |i| st.combo_font_index = i,
        .combo_font_size_changed => |v| st.combo_font_size = v,
        .cbx3_text_submitted => |p| {
            st.cbx3_text_tick +%= 1;
            st.cbx3_invalid = p.invalid;
            if (!p.invalid) {
                st.combo_font_size = p.value;
                if (p.index >= 0) st.cbx3_selected_index = p.index;
            }
        },
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

fn pickColorMsg(index: i32) Msg {
    return .{ .combo_color_i = index };
}
fn pickFontMsg(index: i32) Msg {
    return .{ .combo_font_changed = index };
}
fn pickFontSizeMsg(index: i32) Msg {
    return .{ .combo_font_size_changed = if (index >= 0 and index < font_sizes.len)
        @floatFromInt(std.fmt.parseInt(i32, font_sizes[@intCast(index)], 10) catch 20)
    else
        20 };
}

fn fontSizeSubmitted(text: []const u8) Msg {
    const value = std.fmt.parseFloat(f64, std.mem.trim(u8, text, " \t\r\n")) catch 0;
    const valid = std.math.isFinite(value) and value >= 8 and value < 100;
    var index: i32 = -1;
    if (valid) {
        for (font_sizes, 0..) |item, i| {
            const listed = std.fmt.parseFloat(f64, item) catch continue;
            if (listed == value) {
                index = @intCast(i);
                break;
            }
        }
    }
    return .{ .cbx3_text_submitted = .{ .value = value, .invalid = !valid, .index = index } };
}

const Combo3Ctx = struct {
    slot: *RefSlot,
    tick: u64,
    invalid: bool,
    selected_index: i32,
};

fn revertAndWarn(raw: ?*anyopaque) ?*anyopaque {
    const c: *Combo3Ctx = @ptrCast(@alignCast(raw.?));
    if (c.tick == 0 or !c.invalid) return null;
    const obj = c.slot.obj orelse return null;

    const abi = zw.abi;
    const gen = zw.generated;
    const selected: []const u8 = if (c.selected_index >= 0 and c.selected_index < font_sizes.len)
        font_sizes[@intCast(c.selected_index)]
    else
        "12";
    const base = abi.ComPtr(abi.IInspectable_Vtbl).init(obj, abi.currentThreadId());
    var out: *anyopaque = undefined;
    abi.check(base.vtbl.base.QueryInterface(base.ptr, &gen.IID_IComboBox, &out)) catch return null;
    var combo = abi.ComPtr(gen.IComboBox_Vtbl).init(out, abi.currentThreadId());
    defer combo.deinit();
    var hs = zw.hstring.HString.initUtf8(std.heap.page_allocator, selected) catch return null;
    defer hs.deinit();
    abi.check(combo.vtbl.put_Text(combo.ptr, hs.handle)) catch return null;

    dlg.show(.{
        .title = "",
        .body_xaml = "<TextBlock xmlns='http://schemas.microsoft.com/winfx/2006/xaml/presentation' Text='The font size must be a number between 8 and 100.'/>",
        .close_button = "Close",
        .default_button = 3,
        .result_tag = 2,
    }, obj);
    return null;
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();
    const s = p.g;
    const cards = a.alloc(View, 3) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);

    var combo1 = ctx.comboBoxWithPayload(&colors, ctx.selectionChanged("cbx1", pickColorMsg), .{
        .header = "Colors",
        .placeholder_text = "Pick a color",
    });
    combo1 = combo1.styled(.{ .width = 200 });
    const rect = ctx.rectangle(.{ .radius_x = null, .radius_y = null, .stroke_thickness = null }).styled(.{
        .fill = if (st.combo_color) |c| .{ .solid = c } else null,
        .width = 100,
        .height = 30,
        .margin = .{ 0, 8, 0, 0 },
    });
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_inline, "header"),
        .example = ctx.vstack(0, &.{ combo1, rect }),
        .source = sample_def.section(source_inline, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    var combo2 = ctx.comboBoxWithPayload(&fonts, ctx.selectionChanged("cbx2", pickFontMsg), .{
        .header = "Font",
    });
    combo2 = combo2.styled(.{ .min_width = 200, .selected_index = st.combo_font_index });
    const font_name: []const u8 = if (st.combo_font_index >= 0 and st.combo_font_index < fonts.len)
        fonts[@intCast(st.combo_font_index)]
    else
        "Segoe UI";
    const font_preview = ctx.text("You can set the font used for this text.").styled(.{
        .font_family = font_name,
        .apply_style = "OutputTextBlockStyle",
    });
    cards[1] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_fonts, "header"),
        .example = ctx.vstack(0, &.{ combo2, font_preview }),
        .source = sample_def.section(source_fonts, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    const cbx3_slot = ctx.useRef(?*RefSlot, "cbx3-slot", null);
    if (cbx3_slot.value == null) cbx3_slot.value = ctx.elementRef();
    const cbx3_effect = ctx.useRef(Combo3Ctx, "cbx3-effect", .{
        .slot = cbx3_slot.value.?,
        .tick = 0,
        .invalid = false,
        .selected_index = 2,
    });
    cbx3_effect.value.slot = cbx3_slot.value.?;
    cbx3_effect.value.tick = st.cbx3_text_tick;
    cbx3_effect.value.invalid = st.cbx3_invalid;
    cbx3_effect.value.selected_index = st.cbx3_selected_index;
    ctx.useEffect("cbx3-text-effect", st.cbx3_text_tick, @ptrCast(&cbx3_effect.value), revertAndWarn, null);

    var combo3 = ctx.comboBoxWithPayload(&font_sizes, ctx.selectionChanged("cbx3", pickFontSizeMsg), .{
        .header = "Font Size",
        .is_editable = true,
        .on_text_submitted = ctx.textSubmitted("cbx3-text", fontSizeSubmitted).action,
    });
    combo3 = ctx.ref(combo3.styled(.{ .width = 200, .selected_index = st.cbx3_selected_index }), cbx3_slot.value.?);
    const size_preview = ctx.text("You can set the font size used for this text.").styled(.{
        .font_family = "Segoe UI",
        .font_size = if (st.combo_font_size > 0) st.combo_font_size else 12,
        .apply_style = "OutputTextBlockStyle",
    });
    cards[2] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_editable, "header"),
        .example = ctx.vstack(0, &.{ combo3, size_preview }),
        .source = sample_def.section(source_editable, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    return model.pageAs(Msg, ctx, s, "ComboBox", "A drop-down list of items a user can select from.", cards, wrap);
}
