const std = @import("std");

const zw = @import("zig_winui_reactor");
const RefSlot = zw.ui.ir.RefSlot;

const model = @import("../model.zig");
const View = model.View;
const rich_inline = @import("../rich_inline.zig");

const InlineCtx = struct {
    slot: *RefSlot,
    paragraphs: []const rich_inline.ParagraphSpec,
};

fn runFill(raw: ?*anyopaque) ?*anyopaque {
    const ic: *InlineCtx = @ptrCast(@alignCast(raw.?));
    const obj = ic.slot.obj orelse return null;
    rich_inline.fillParagraphs(obj, ic.paragraphs);
    return null;
}

fn fingerprint(paragraphs: []const rich_inline.ParagraphSpec) u64 {
    var h: u64 = 14695981039346656037;
    for (paragraphs) |p| {
        for (p.runs) |r| {
            for (r.text) |c| {
                h ^= c;
                h *%= 1099511628211;
            }
            if (r.image) |img| {
                for (img.uri) |c| {
                    h ^= c;
                    h *%= 1099511628211;
                }
            }
        }
    }
    return h;
}

pub fn block(ctx: anytype, key: []const u8, paragraphs: []const rich_inline.ParagraphSpec, font_size: ?f64) View {
    const slot = ctx.useRef(?*RefSlot, key, null);
    if (slot.value == null) slot.value = ctx.elementRef();
    return blockWithRef(ctx, key, paragraphs, font_size, slot.value.?, null);
}

pub fn blockWithRef(
    ctx: anytype,
    key: []const u8,
    paragraphs: []const rich_inline.ParagraphSpec,
    font_size: ?f64,
    slot: *RefSlot,
    extra: ?model.Style,
) View {
    const fx_key = std.fmt.allocPrint(ctx.arena.allocator(), "{s}-fx", .{key}) catch key;
    const ic = ctx.useRef(InlineCtx, fx_key, .{ .slot = slot, .paragraphs = paragraphs });
    ic.value.slot = slot;
    ic.value.paragraphs = paragraphs;
    ctx.useEffect(fx_key, fingerprint(paragraphs), @ptrCast(&ic.value), runFill, null);
    var base = ctx.richTextBlock(.{ .font_size = font_size, .text_wrapping = .wrap });
    if (extra) |st| base = base.styled(st);
    return ctx.ref(base, slot);
}
