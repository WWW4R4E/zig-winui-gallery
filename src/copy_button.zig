const std = @import("std");

const zw = @import("zig_winui_reactor");
const Brush = zw.ui.view.Brush;

const model = @import("model.zig");
const View = model.View;
const Style = model.Style;

pub const Config = struct {
    glyph: []const u8 = "\u{E8C8}",
    font_size: f64 = 16,
    label: []const u8 = "Copy to clipboard",
    foreground: ?Brush = null,
    extra: Style = .{},
    copy_text: ?[]const u8 = null,
    key: []const u8 = "copy-btn",
};

fn identity(m: model.Msg) model.Msg {
    return m;
}

pub fn copyButton(ctx: *model.VCtx, cfg: Config) View {
    return copyButtonAs(model.Msg, ctx, cfg, identity);
}

pub fn copyButtonAs(comptime Msg: type, ctx: anytype, cfg: Config, comptime wrap: fn (model.Msg) Msg) View {
    var glyph_style = Style{
        .font_size = cfg.font_size,
    };
    if (cfg.foreground) |fg| glyph_style.foreground = fg;

    const base = Style{
        .background = .{ .solid = 0x00000000 },
        .border_brush = .{ .solid = 0x00000000 },
        .tool_tip = cfg.label,
        .automation_name = cfg.label,
    };

    const click: ?Msg = if (cfg.copy_text) |t| blk: {
        const owned = std.heap.page_allocator.dupe(u8, t) catch break :blk null;
        break :blk wrap(.{ .copy_button_click = owned });
    } else null;

    return ctx.buttonWith(
        ctx.fontIcon(.{ .glyph = cfg.glyph, .font_size = cfg.font_size }).styled(glyph_style),
        click,
    ).styled(base).styled(cfg.extra);
}
