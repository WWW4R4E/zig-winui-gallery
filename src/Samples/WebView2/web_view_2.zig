const zw = @import("zig_winui_reactor");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;
const sample_def = @import("../../sample_def.zig");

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

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    _ = st;
    const a = ctx.arena.allocator();
    const s = p.g;

    const example = ctx.gridTemplate("auto *", "*", &.{
        ctx.text("WebView2 is powered by the Chromium engine.").styled(.{
            .margin = .{ 0, 0, 12, 0 },
            .text_wrapping = .wrap,
            .grid_row = 0,
        }),
        ctx.webView2(.{
            .source = "https://learn.microsoft.com/windows/apps/winui/winui3/",
        }).styled(.{
            .grid_row = 1,
            .min_width = 200,
            .min_height = 200,
            .h_align = .stretch,
            .v_align = .stretch,
        }),
    });

    const cards = a.alloc(View, 1) catch
        return model.pageFillAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(@embedFile("WebView2ASimpleWebView2.txt"), "header"),
        .example = example,
        .horizontal_content_alignment = .stretch,
        .fill = true,
        .source = sample_def.section(@embedFile("WebView2ASimpleWebView2.txt"), "xaml"),
    }, wrap);
    return model.pageFillAs(Msg, ctx, s, "WebView2", "", cards, wrap);
}
