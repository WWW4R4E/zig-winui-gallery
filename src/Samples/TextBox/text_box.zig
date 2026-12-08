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

const source_simple = @embedFile("TextBoxSimple.txt");
const source_header = @embedFile("TextBoxHeader.txt");
const source_readonly = @embedFile("TextBoxReadonly.txt");
const source_multiline = @embedFile("TextBoxMultiline.txt");

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();
    const s = p.g;
    _ = st;

    const box1 = ctx.textBoxConfig(.{}).styled(.{ .width = 300, .h_align = .left });

    const box2 = ctx.textBoxConfig(.{
        .header = "Enter your name:",
    }).styled(.{ .width = 300, .placeholder_text = "Name", .h_align = .left });

    const box3 = ctx.textBoxConfig(.{
        .text = "I am super excited to be here!",
    }).styled(.{
        .is_read_only = true,
        .character_spacing = 200,
        .font_family = "Arial",
        .font_size = 24,
        .font_style = .italic,
        .foreground = .{ .solid = 0xFF5178BE },
        .width = 360,
        .h_align = .left,
    });

    const box4 = ctx.textBoxConfig(.{
        .accepts_return = true,
        .text_wrapping = .wrap,
    }).styled(.{
        .min_width = 400,
        .selection_highlight_color = .{ .solid = 0xFF008000 },
        .width = 480,
        .h_align = .left,
    });

    const cards = a.alloc(View, 4) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_simple, "header"),
        .example = box1,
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
        .header = sample_def.section(source_readonly, "header"),
        .example = box3,
        .source = sample_def.section(source_readonly, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[3] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_multiline, "header"),
        .example = box4,
        .source = sample_def.section(source_multiline, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    return model.pageAs(Msg, ctx, s, "TextBox", "", cards, wrap);
}
