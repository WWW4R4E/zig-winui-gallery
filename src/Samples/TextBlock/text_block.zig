const std = @import("std");

const zw = @import("zig_winui_reactor");
const RefSlot = zw.ui.ir.RefSlot;

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;
const sample_def = @import("../../sample_def.zig");
const text_inline = @import("../../text_inline.zig");

pub const State = struct {
    send: *const fn (model.Msg) void,
    selectable: bool = false,
};

pub const Msg = union(enum) {
    selectable_toggle,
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
        .selectable_toggle => st.selectable = !st.selectable,
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

const source_simple = @embedFile("TextBlockSimple.txt");
const source_style = @embedFile("TextBlockStyle.txt");
const source_various = @embedFile("TextBlockVarious.txt");
const source_inline = @embedFile("TextBlockInline.txt");
const source_selectable = @embedFile("TextBlockSelectable.txt");

const inline_specs = [_]text_inline.RunSpec{
    .{ .text = "Text in a TextBlock doesn't have to be a simple string.", .font_family = "Times New Roman", .foreground = 0xFFA9A9A9 },
    .{ .text = "\n" },
    .{ .text = "Text can be " },
    .{ .text = "bold", .bold = true },
    .{ .text = ", " },
    .{ .text = "italic", .italic = true },
    .{ .text = ", or " },
    .{ .text = "underlined", .underline = true },
    .{ .text = "." },
};

const InlineCtx = struct {
    slot: *RefSlot,
};

fn runInlineFill(raw: ?*anyopaque) ?*anyopaque {
    const ic: *InlineCtx = @ptrCast(@alignCast(raw.?));
    const obj = ic.slot.obj orelse return null;
    text_inline.fill(obj, &inline_specs);
    return null;
}

fn inlineText(ctx: anytype) View {
    const slot_key = "tb-inline-slot";
    const fx_key = "tb-inline-fx";
    const slot = ctx.useRef(?*RefSlot, slot_key, null);
    if (slot.value == null) slot.value = ctx.elementRef();
    const ic = ctx.useRef(InlineCtx, fx_key, .{ .slot = slot.value.? });
    ic.value.slot = slot.value.?;
    ctx.useEffect(fx_key, @as(u64, @intFromPtr(&inline_specs)), @ptrCast(&ic.value), runInlineFill, null);
    return ctx.ref(ctx.text("").styled(.{ .h_align = .left }), slot.value.?);
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();
    const s = p.g;

    const box1 = ctx.text("I am a TextBlock.").styled(.{ .h_align = .left });

    const box2 = ctx.text("I am a styled TextBlock.").styled(.{
        .font_family = "Comic Sans MS",
        .font_style = .italic,
        .h_align = .left,
    });

    const box3 = ctx.text("I am super excited to be here!").styled(.{
        .character_spacing = 200,
        .font_family = "Arial",
        .font_size = 24,
        .font_style = .italic,
        .foreground = .{ .solid = 0xFF6495ED },
        .text_wrapping = .wrap_whole_words,
        .h_align = .left,
    });

    const box4 = inlineText(ctx);

    const box5 = ctx.text("I am a selectable TextBlock with custom SelectionHighlightColor.").styled(.{
        .is_text_selection_enabled = st.selectable,
        .selection_highlight_color = .{ .solid = 0xFFFFA500 },
        .h_align = .left,
    });
    const select_switch = ctx.toggleSwitchWith(
        .selectable_toggle,
        .{ .header = "IsTextSelectionEnabled" },
    ).styled(.{ .is_on = st.selectable });

    const cards = a.alloc(View, 5) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_simple, "header"),
        .example = box1,
        .source = sample_def.section(source_simple, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[1] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_style, "header"),
        .example = box2,
        .source = sample_def.section(source_style, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[2] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_various, "header"),
        .example = box3,
        .source = sample_def.section(source_various, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[3] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_inline, "header"),
        .example = box4,
        .source = sample_def.section(source_inline, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[4] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_selectable, "header"),
        .example = box5,
        .options = select_switch,
        .source = sample_def.section(source_selectable, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    return model.pageAs(Msg, ctx, s, "TextBlock", "", cards, wrap);
}
