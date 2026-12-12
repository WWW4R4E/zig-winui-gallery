const std = @import("std");

const zw = @import("zig_winui_reactor");
const RefSlot = zw.ui.ir.RefSlot;

const copy_button = @import("copy_button.zig");
const model = @import("model.zig");
const View = model.View;
const Style = model.Style;
const Theme = model.Theme;
const source_highlight = @import("source_highlight.zig");

pub const SampleType = enum {
    xaml,
    csharp,
    inline_sample,
};

pub const Config = struct {
    vertical_content_alignment: zw.ui.view.VAlign = .top,
    padding: zw.ui.view.Four = .{ 0, 0, 0, 0 },
    sample_type: SampleType = .xaml,
    show_copy_button: bool = true,
    copy_label: []const u8 = "Copy to clipboard",
    key: []const u8 = "scp",
    root: Style = .{},
    code: Style = .{},
};

const CodeCtx = struct {
    code: []const u8,
    slot: *RefSlot,
};

fn runHighlight(raw: ?*anyopaque) ?*anyopaque {
    const c: *const CodeCtx = @ptrCast(@alignCast(raw.?));
    const obj = c.slot.obj orelse return null;
    source_highlight.fill(obj, c.code, source_highlight.isDark(obj));
    return null;
}

pub fn codeView(ctx: anytype, code: []const u8, key: []const u8, base_style: Style, plain: bool) View {
    const code_style = Style{
        .font_family = "Consolas, Cascadia Code",
        .font_size = 14,
        .is_text_selection_enabled = true,
        .text_trimming = .character_ellipsis,
    };
    if (plain) return ctx.text(code).styled(code_style).styled(base_style);

    const slot_key = std.fmt.allocPrint(ctx.arena.allocator(), "{s}-slot", .{key}) catch key;
    const fx_key = std.fmt.allocPrint(ctx.arena.allocator(), "{s}-fx", .{key}) catch key;
    const slot = ctx.useRef(?*RefSlot, slot_key, null);
    if (slot.value == null) slot.value = ctx.elementRef();
    const cc = ctx.useRef(CodeCtx, fx_key, .{ .code = "", .slot = slot.value.? });
    cc.value.code = code;
    cc.value.slot = slot.value.?;
    var fp: u64 = 14695981039346656037;
    for (code) |c| {
        fp ^= c;
        fp *%= 1099511628211;
    }
    ctx.useEffect(fx_key, fp, @ptrCast(&cc.value), runHighlight, null);

    return ctx.ref(ctx.text("").styled(code_style).styled(base_style), slot.value.?);
}

pub fn presenter(ctx: *model.VCtx, code: []const u8, cfg: Config) View {
    return presenterAs(model.Msg, ctx, code, cfg, identity);
}

fn identity(m: model.Msg) model.Msg {
    return m;
}

pub fn presenterAs(comptime Msg: type, ctx: anytype, code: []const u8, cfg: Config, comptime wrap: fn (model.Msg) Msg) View {
    var children = std.array_list.Managed(View).init(ctx.arena.allocator());

    const code_view = codeView(ctx, code, cfg.key, cfg.code, cfg.sample_type == .inline_sample);
    const scroll_style = Style{ .v_align = cfg.vertical_content_alignment };
    children.append(ctx.scrollViewer(
        ctx.contentPresenter(code_view, .{}).styled(.{
            .padding = cfg.padding,
            .min_height = 30,
        }),
    ).styled(scroll_style)) catch {};

    if (cfg.show_copy_button) {
        const copy_key = std.fmt.allocPrint(ctx.arena.allocator(), "{s}-copy", .{cfg.key}) catch cfg.key;
        children.append(ctx.border(
            copy_button.copyButtonAs(Msg, ctx, .{
                .label = cfg.copy_label,
                .copy_text = code,
                .key = copy_key,
            }, wrap),
            .{},
        ).styled(.{
            .margin = .{ 0, 0, 8, 0 },
            .h_align = .right,
            .v_align = .top,
            .background = .{ .theme = Theme.ref("ControlOnImageFillColorDefaultBrush") },
            .corner_radius_ref = Theme.ref("ControlCornerRadius"),
        })) catch {};
    }

    const root = Style{};
    return ctx.gridTemplate("*", "*", children.items).styled(root).styled(cfg.root);
}

pub fn inlineCode(ctx: *model.VCtx, code: []const u8, base: Style) View {
    const code_style = Style{
        .font_size = 14,
        .font_family = "Consolas, Cascadia Code",
        .text_wrapping = .wrap,
        .is_text_selection_enabled = true,
        .min_height = 32,
    };
    return ctx.text(code).styled(code_style).styled(base);
}
