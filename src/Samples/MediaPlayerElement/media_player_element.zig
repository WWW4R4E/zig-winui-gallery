const std = @import("std");

const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;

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

fn fileUriFromPick(allocator: std.mem.Allocator, result: []const u8) ?[]const u8 {
    const prefix = "Picked: ";
    if (!std.mem.startsWith(u8, result, prefix)) return null;
    const path = std.mem.trim(u8, result[prefix.len..], " \t\r\n");
    if (path.len == 0 or std.mem.eql(u8, path, "No file selected.")) return null;
    const out = allocator.alloc(u8, path.len + 8) catch return null;
    @memcpy(out[0..8], "file:///");
    for (path, 0..) |c, i| out[8 + i] = if (c == '\\') '/' else c;
    return out;
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();
    const s = p.g;
    const cards = a.alloc(View, 2) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);

    const picked = fileUriFromPick(a, s.sp_single_result);
    const source1 = picked orelse "ms-appx:///SampleMedia/ladybug.wmv";

    const player1 = ctx.mediaPlayerElement(.{
        .are_transport_controls_enabled = true,
        .auto_play = false,
        .source = source1,
        .playing = false,
    }).styled(.{ .max_width = 400 });
    const open_button = ctx.button("Open a file", wrap(.sp_pick_single));
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(@embedFile("MediaPlayerElementAMediaPlayerElementWithTransportControls.txt"), "header"),
        .example = player1,
        .options = open_button,
        .source = sample_def.section(@embedFile("MediaPlayerElementAMediaPlayerElementWithTransportControls.txt"), "xaml"),
        .source_open = s.source_open,
    }, wrap);

    const player2 = ctx.mediaPlayerElement(.{
        .auto_play = true,
        .source = "ms-appx:///SampleMedia/fishes.wmv",
        .playing = true,
    }).styled(.{ .max_width = 400 });
    cards[1] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(@embedFile("MediaPlayerElementAMediaPlayerElementThatAutoplaysTheVideo.txt"), "header"),
        .example = player2,
        .source = sample_def.section(@embedFile("MediaPlayerElementAMediaPlayerElementThatAutoplaysTheVideo.txt"), "xaml"),
        .source_open = s.source_open,
    }, wrap);

    _ = st;
    return model.pageAs(Msg, ctx, s, "MediaPlayerElement", "A control to display video and image content.", cards, wrap);
}
