const std = @import("std");

const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");
const RefSlot = zw.ui.ir.RefSlot;

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
const Theme = model.Theme;
pub const Props = @import("../../page_components.zig").Props;
const rich_inline = @import("../../rich_inline.zig");

pub const State = struct {
    send: *const fn (model.Msg) void,
};

pub const Msg = union(enum) {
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
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

const page_title = "Style";
const page_description = "XAML Styles in WinUI 3 are reusable sets of property values that you can apply to multiple controls. They help maintain a consistent look and feel across your app. Instead of setting the same properties on every control, you define a style once and then reuse it wherever needed.";

const r_definition = [_]rich_inline.RunSpec{
    .{ .text = "The definition of styles is similiar to other resources: app-level, page-level, control-level." },
};
const p_definition = [_]rich_inline.ParagraphSpec{.{ .runs = &r_definition }};

const r_bullet_styles = [_]rich_inline.RunSpec{
    .{ .text = "• " },
    .{ .text = "Styles ", .semi_bold = true },
    .{ .text = "are reusable collections of property settings for a specific control type." },
};
const r_bullet_keyed = [_]rich_inline.RunSpec{
    .{ .text = "• A " },
    .{ .text = "keyed style ", .semi_bold = true },
    .{ .text = "is used for explicit application, while an " },
    .{ .text = "implicit style ", .semi_bold = true },
    .{ .text = "is used for automatic application to all controls of a type." },
};
const r_bullet_improve = [_]rich_inline.RunSpec{
    .{ .text = "• Styles improve maintainability, consistency, and reduce repetition in XAML code." },
};
const p_bullets = [_]rich_inline.ParagraphSpec{
    .{ .runs = &r_bullet_styles },
    .{ .runs = &r_bullet_keyed },
    .{ .runs = &r_bullet_improve },
};

const RichCtx = struct {
    slot: *RefSlot,
    paragraphs: []const rich_inline.ParagraphSpec,
};

fn runRichFill(raw: ?*anyopaque) ?*anyopaque {
    const rc: *RichCtx = @ptrCast(@alignCast(raw.?));
    const obj = rc.slot.obj orelse return null;
    rich_inline.fillParagraphs(obj, rc.paragraphs);
    return null;
}

fn richBlock(ctx: anytype, slot_key: []const u8, fx_key: []const u8, paragraphs: []const rich_inline.ParagraphSpec) View {
    const slot = ctx.useRef(?*RefSlot, slot_key, null);
    if (slot.value == null) slot.value = ctx.elementRef();
    const rc = ctx.useRef(RichCtx, fx_key, .{ .slot = slot.value.?, .paragraphs = paragraphs });
    rc.value.slot = slot.value.?;
    rc.value.paragraphs = paragraphs;
    const fp: u64 = @intCast(@intFromPtr(paragraphs.ptr));
    ctx.useEffect(fx_key, fp, @ptrCast(&rc.value), runRichFill, null);
    return ctx.ref(ctx.richTextBlock(.{ .text_wrapping = .wrap }), slot.value.?);
}

const custom_button_accent: model.Style = .{
    .apply_style = "ButtonRevealStyle",
    .background = .{ .theme = Theme.ref("AccentAcrylicBackgroundFillColorDefaultBrush") },
    .min_width = 200,
};
const custom_button_critical: model.Style = .{
    .apply_style = "ButtonRevealStyle",
    .background = .{ .theme = Theme.system_critical_background },
    .min_width = 200,
};

const implicit_text_style: model.Style = .{
    .font_size = 16,
    .font_family = "Consolas",
    .font_weight = 700,
    .text_wrapping = .wrap,
};

const src_creating = @embedFile("XamlStylesCreating.txt");
const src_implicit = @embedFile("XamlStylesImplicit.txt");

pub fn view(_: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();

    const s = p.g;

    const intro = ctx.vstack(12, &.{
        richBlock(ctx, "xs-def-slot", "xs-def-fx", &p_definition),
        richBlock(ctx, "xs-bullets-slot", "xs-bullets-fx", &p_bullets),
    }).styled(.{ .margin = .{ 0, 12, 0, 0 } });

    const card1 = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_creating, "header"),
        .example = ctx.vstack(8, &.{
            ctx.button("Default style", null),
            ctx.button("Custom style", null).styled(custom_button_accent),
            ctx.button("Custom style with overridden background", null).styled(custom_button_critical),
        }),
        .source = sample_def.section(src_creating, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    const card2 = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_implicit, "header"),
        .example = ctx.vstack(0, &.{
            ctx.text("This style is applied automatically!").styled(implicit_text_style),
            ctx.text("No need to set a key.").styled(implicit_text_style),
        }),
        .source = sample_def.section(src_implicit, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    const cards = a.alloc(View, 3) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = intro;
    cards[1] = card1;
    cards[2] = card2;
    return model.pageAs(Msg, ctx, s, page_title, page_description, cards, wrap);
}
