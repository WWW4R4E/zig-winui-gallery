const std = @import("std");

const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
const Gen = model.gen_enums;
pub const Props = @import("../../page_components.zig").Props;

const source_simple = @embedFile("PasswordBoxSimple.txt");
const source_header = @embedFile("PasswordBoxHeader.txt");
const source_reveal = @embedFile("PasswordBoxReveal.txt");

pub const State = struct {
    send: *const fn (model.Msg) void,
    typed: []const u8 = "",
    reveal: bool = false,
};

pub const Msg = union(enum) {
    reveal_toggle,
    password_changed: model.read.Text,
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
        .reveal_toggle => st.reveal = !st.reveal,
        .password_changed => |t| {
            const pw = t.slice();
            if (pw.len == 0 or std.mem.eql(u8, pw, "Password")) {
                st.typed = "";
            } else {
                st.typed = std.heap.page_allocator.dupe(u8, pw) catch "";
            }
        },
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

fn pwChanged(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    var t = model.read.Text{};
    t.len = model.read.passwordOf(sender, &t.buf, &t.truncated);
    return .{ .password_changed = t };
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();

    const s = p.g;

    const reveal_mode: Gen.PasswordRevealMode = if (st.reveal) .visible else .hidden;

    const pw_invalid = st.typed.len == 0 or std.mem.eql(u8, st.typed, "Password");
    const pw_output: []const u8 = if (pw_invalid) "'Password' is not allowed." else "";

    const box1 = ctx.passwordBox(.{
        .password = st.typed,
        .on_password_changed = ctx.payloadClick("pw-simple", pwChanged),
    }).styled(.{ .width = 300, .h_align = .left });
    const out1 = ctx.text(pw_output).styled(.{
        .apply_style = "OutputTextBlockStyle",
        .visibility = if (pw_invalid) .visible else .collapsed,
    });
    const row1 = ctx.hstack(8, &.{ box1, out1 });

    const box2 = ctx.passwordBox(.{
        .header = "Password",
        .password_char = "#",
        .placeholder_text = "Enter your password",
    }).styled(.{ .width = 300, .h_align = .left });

    const box3 = ctx.passwordBox(.{
        .password_reveal_mode = reveal_mode,
    }).styled(.{ .width = 250, .h_align = .left, .margin = .{ 0, 0, 8, 0 } });
    const show_check = ctx.checkBox(
        "Show password",
        .reveal_toggle,
        .reveal_toggle,
    ).styled(.{ .is_checked = if (st.reveal) .checked else .unchecked });
    const reveal_row = ctx.hstack(0, &.{ box3, show_check });

    const cards = a.alloc(View, 3) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_simple, "header"),
        .example = row1,
        .source = sample_def.section(source_simple, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[1] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_header, "header"),
        .example = box2,
        .source = sample_def.section(source_header, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[2] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_reveal, "header"),
        .example = reveal_row,
        .source = sample_def.section(source_reveal, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    return model.pageAs(Msg, ctx, s, "PasswordBox", "A user can enter a single line of non-wrapping text in a PasswordBox control. The text is masked by characters that you can specify by using the PasswordChar property, and you can specify the maximum number of characters that the user can enter by setting the MaxLength property.", cards, wrap);
}
