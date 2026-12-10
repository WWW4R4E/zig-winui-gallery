const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;
const rich_inline = @import("../../rich_inline.zig");
const rtb = @import("../../SampleSupport/gallery_1to1_rich.zig");

const intro = [_]rich_inline.ParagraphSpec{.{ .runs = &.{
    .{ .text = "Follow instructions " },
    .{ .text = "here", .link = .{ .uri = "https://learn.microsoft.com/azure/azure-maps/how-to-manage-account-keys" } },
    .{ .text = " to obtain your MapServiceToken." },
} }};

pub const State = struct {
    send: *const fn (model.Msg) void,
    token: []const u8 = "",
};

pub const Msg = union(enum) {
    token_changed: []const u8,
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
        .token_changed => |v| st.token = v,
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

fn tokenChanged(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    var buf: [256]u8 = undefined;
    var truncated: bool = false;
    const n = model.read.passwordOf(sender, &buf, &truncated);
    return .{ .token_changed = buf[0..n] };
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();
    const s = p.g;

    const token = a.dupe(u8, st.token) catch "";
    const token_box = ctx.passwordBox(.{
        .placeholder_text = "Map service token",
        .on_password_changed = ctx.payloadClick("map-token", tokenChanged),
    }).styled(.{ .min_width = 200 });

    const set_token = ctx.button("Set token", wrap(.nav_noop));
    const row = ctx.hstack(8, &.{ token_box, set_token });

    const map = ctx.mapControl(.{
        .zoom_level = 1,
        .center = "0,0",
        .map_service_token = token,
        .layers = "icon:-30.034647,-51.217659",
    }).styled(.{ .height = 400, .h_align = .stretch });

    const example = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(@embedFile("MapControlShowingAPinOnTheMap.txt"), "header"),
        .example = ctx.vstack(12, &.{ row, map }),
        .horizontal_content_alignment = .stretch,
        .source = sample_def.section(@embedFile("MapControlShowingAPinOnTheMap.txt"), "xaml"),
        .source_open = s.source_open,
    }, wrap);

    const content = ctx.vstack(0, &.{
        rtb.block(ctx, "map-intro", &intro, 14).styled(.{ .margin = .{ 0, 0, 12, 0 } }),
        ctx.image(ctx.fmt("{s}SampleMedia/MapExample.png", .{s.assets_base})).styled(.{ .height = 320, .h_align = .left }),
        example,
    });

    const cards = a.alloc(View, 1) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = content;
    return model.pageAs(Msg, ctx, s, "MapControl", "Displays a symbolic map of the Earth.", cards, wrap);
}
