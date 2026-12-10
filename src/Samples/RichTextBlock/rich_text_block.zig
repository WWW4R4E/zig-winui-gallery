const std = @import("std");

const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");
const RefSlot = zw.ui.ir.RefSlot;

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;
const ri = @import("../../rich_inline.zig");
const rich = @import("../../SampleSupport/gallery_1to1_rich.zig");

pub const State = struct {
    send: *const fn (model.Msg) void,
    highlight_index: i32 = 0,
    highlight_tick: u64 = 0,
};

pub const Msg = union(enum) {
    highlight_changed: i32,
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
        .highlight_changed => |i| {
            st.highlight_index = i;
            st.highlight_tick +%= 1;
        },
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

fn makeHighlight(index: i32) Msg {
    return .{ .highlight_changed = index };
}

const HighlightCtx = struct {
    slot: *RefSlot,
    index: i32,
};

fn runHighlight(raw: ?*anyopaque) ?*anyopaque {
    const hc: *HighlightCtx = @ptrCast(@alignCast(raw.?));
    const color: u32 = switch (hc.index) {
        1 => 0xFFFF0000,
        2 => 0xFF0000FF,
        else => 0xFFFFFF00,
    };
    zw.ui.adapter.text_highlighter.apply(hc.slot, 28, 11, color) catch {};
    return null;
}

const hyperlink_uri = "https://learn.microsoft.com/windows/windows-app-sdk/api/winrt/microsoft.ui.xaml.Documents.Hyperlink";

const simple_paras = [_]ri.ParagraphSpec{
    .{ .runs = &.{.{ .text = "I am a RichTextBlock." }} },
};

const highlight_paras = [_]ri.ParagraphSpec{
    .{ .runs = &.{
        .{ .text = "RichTextBlock provides a rich text display container that supports" },
        .{ .text = "formatted text", .italic = true, .bold = true },
        .{ .text = ", " },
        .{ .text = "hyperlinks", .link = .{ .uri = hyperlink_uri } },
        .{ .text = ", inline images, and other rich content." },
    } },
    .{ .runs = &.{.{ .text = "RichTextBlock also supports a built-in overflow model." }} },
};

const overflow_para1 = "Linked text containers allow text which does not fit in one element to overflow into a different element on the page. Creative use of linked text containers enables basic multicolumn support and other advanced page layouts.";
const overflow_para2a = "Duis sed nulla metus, id hendrerit velit. Curabitur dolor purus, bibendum eu cursus lacinia, interdum vel augue. Aenean euismod eros et sapien vehicula dictum. Duis ullamcorper, turpis nec feugiat tincidunt, dui erat luctus risus, aliquam accumsan lacus est vel quam. Nunc lacus massa, varius eget accumsan id, congue sed orci. Duis dignissim hendrerit egestas. Proin ut turpis magna, sit amet porta erat. Nunc semper metus nec magna imperdiet nec vestibulum dui fringilla. Sed sed ante libero, nec porttitor mi. Ut luctus, neque vitae placerat egestas, urna leo auctor magna, sit amet ultricies ipsum felis quis sapien. Proin eleifend varius dui, at vestibulum nunc consectetur nec. Mauris nulla elit, ultrices a sodales non, aliquam ac est. Quisque sit amet risus nulla. Quisque vestibulum posuere velit, vitae vestibulum eros scelerisque sit amet. In in risus est, at laoreet dolor. Nullam aliquet pellentesque convallis. Ut vel tincidunt nulla. Mauris auctor tincidunt auctor.";
const overflow_para2b = "Aenean orci ante, vulputate ac sagittis sit amet, consequat at mi. Morbi elementum purus consectetur nisi adipiscing vitae blandit sapien placerat. Aliquam adipiscing tortor non sem lobortis consectetur mattis felis rhoncus. Nunc eu nunc rhoncus arcu sollicitudin ultrices. In vulputate eros in mauris aliquam id dignissim nisl laoreet.";
const overflow_long_para = overflow_para2a ++ " " ++ overflow_para2b;
const overflow_paras = [_]ri.ParagraphSpec{
    .{ .runs = &.{.{ .text = overflow_para1 }} },
    .{ .runs = &.{.{ .text = overflow_long_para }} },
};

const lorem = "Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua";
const highlight_text_paras = [_]ri.ParagraphSpec{
    .{ .runs = &.{.{ .text = lorem }} },
};

const source_simple = @embedFile("RichTextBlockSimple.txt");
const source_highlight = @embedFile("RichTextBlockHighlight.txt");
const source_overflow = @embedFile("RichTextBlockOverflow.txt");
const source_custom_highlight = @embedFile("RichTextBlockCustomHighlight.txt");

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();
    const s = p.g;

    const box1 = rich.block(ctx, "rtb-simple", &simple_paras, null);

    const hl2_slot = ctx.useRef(?*RefSlot, "rtb-highlight-slot", null);
    if (hl2_slot.value == null) hl2_slot.value = ctx.elementRef();
    const box2 = rich.blockWithRef(ctx, "rtb-highlight", &highlight_paras, null, hl2_slot.value.?, .{ .selection_highlight_color = .{ .solid = 0xFF008000 } });

    const of2_slot = ctx.useRef(?*RefSlot, "rtb-of2-slot", null);
    if (of2_slot.value == null) of2_slot.value = ctx.elementRef();
    const of1_slot = ctx.useRef(?*RefSlot, "rtb-of1-slot", null);
    if (of1_slot.value == null) of1_slot.value = ctx.elementRef();
    const main_slot = ctx.useRef(?*RefSlot, "rtb-overflow-main-slot", null);
    if (main_slot.value == null) main_slot.value = ctx.elementRef();

    const overflow2 = ctx.ref(zw.ui.generated_viewctx_full.richTextBlockOverflow_full(ctx, .{})
        .styled(.{ .margin = .{ 12, 0, 12, 0 } }), of2_slot.value.?);
    const overflow1 = ctx.ref(zw.ui.generated_viewctx_full.richTextBlockOverflow_full(ctx, .{})
        .styled(.{ .margin = .{ 12, 0, 12, 0 }, .overflow_target_ref = of2_slot.value.? }), of1_slot.value.?);
    const main = rich.blockWithRef(ctx, "rtb-overflow-main", &overflow_paras, null, main_slot.value.?, .{
        .overflow_target_ref = of1_slot.value.?,
        .text_alignment = .justify,
        .margin = .{ 12, 0, 12, 0 },
    });
    const cols = a.alloc(model.GridLength, 3) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    for (cols) |*c| c.* = .{ .star = 1 };
    const col_kids = a.alloc(View, 3) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    col_kids[0] = main.at(0, 0);
    col_kids[1] = overflow1.at(0, 1);
    col_kids[2] = overflow2.at(0, 2);
    const columns = ctx.grid(&.{}, cols, col_kids).styled(.{ .height = 300, .h_align = .stretch });

    const hl_slot = ctx.useRef(?*RefSlot, "rtb-hl-slot", null);
    if (hl_slot.value == null) hl_slot.value = ctx.elementRef();
    const hl_ctx = ctx.useRef(HighlightCtx, "rtb-hl-ctx", .{
        .slot = hl_slot.value.?,
        .index = st.highlight_index,
    });
    hl_ctx.value.slot = hl_slot.value.?;
    hl_ctx.value.index = st.highlight_index;
    ctx.useEffect("rtb-hl", st.highlight_tick, @ptrCast(&hl_ctx.value), runHighlight, null);
    const box4 = rich.blockWithRef(ctx, "rtb-text-highlight", &highlight_text_paras, null, hl_slot.value.?, null);
    const color_options = ctx.comboBoxWithPayload(&.{ "Yellow", "Red", "Blue" }, ctx.selectionChanged("rtb-hl-combo", makeHighlight), .{
        .header = "Text highlighting color",
    }).styled(.{ .selected_index = 0 });

    const cards = a.alloc(View, 4) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_simple, "header"),
        .example = box1,
        .source = sample_def.section(source_simple, "xaml"),
        .source_open = false,
    }, wrap);
    cards[1] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_highlight, "header"),
        .example = box2,
        .source = sample_def.section(source_highlight, "xaml"),
        .source_open = false,
    }, wrap);
    cards[2] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_overflow, "header"),
        .example = columns,
        .source = sample_def.section(source_overflow, "xaml"),
        .source_open = false,
    }, wrap);
    cards[3] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_custom_highlight, "header"),
        .example = box4,
        .options = color_options,
        .source = sample_def.section(source_custom_highlight, "xaml"),
        .source_open = false,
    }, wrap);
    return model.pageAs(Msg, ctx, s, "RichTextBlock", "RichTextBlock provides more advanced formatting features than the TextBlock control. You can apply character and paragraph formatting to the text in the RichTextBlock. For example, you can apply Bold, Italic, and Underline to any portion of the text in the control. You can use linked text containers (a RichTextBlock linked to RichTextBlockOverflow elements) to create advanced page layouts.", cards, wrap);
}
