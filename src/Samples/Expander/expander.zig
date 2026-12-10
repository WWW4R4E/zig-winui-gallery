const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const Gen = model.gen_enums;
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;

pub const State = struct {
    send: *const fn (model.Msg) void,
    dir_up: bool = false,
};

pub const Msg = union(enum) {
    dir_changed: i32,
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
        .dir_changed => |v| st.dir_up = v == 1,
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

fn dirPick(v: i32) Msg {
    return .{ .dir_changed = v };
}

const source_text = @embedFile("ExpanderText.txt");
const source_align = @embedFile("ExpanderAlign.txt");

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();

    const s = p.g;

    const dir: Gen.ExpandDirection = if (st.dir_up) .up else .down;
    const exp1 = ctx.expander(
        ctx.text("This text is in the header"),
        ctx.text("This is in the content"),
        .{ .is_expanded = false, .expand_direction = dir },
    ).styled(.{ .v_align = if (st.dir_up) .bottom else .top });

    const dir_combo = ctx.comboBoxWithPayload(&.{ "Down", "Up" }, ctx.selectionChanged("exp-dir", dirPick), .{ .header = "ExpandDirection" })
        .styled(.{ .selected_index = if (st.dir_up) 1 else 0, .h_align = .left });

    const exp2 = ctx.expander(
        ctx.text("This text is centered").styled(.{ .h_align = .center }),
        ctx.text("And this text is left aligned").styled(.{ .h_align = .left, .margin = .{ 4, 4, 4, 4 } }),
        .{ .is_expanded = false, .expand_direction = .down },
    ).styled(.{ .width = 500, .padding = .{ 0, 0, 0, 0 }, .horizontal_content_alignment = .left, .h_align = .left });

    const cards = a.alloc(View, 2) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_text, "header"),
        .example = exp1,
        .options = dir_combo,
        .source = sample_def.section(source_text, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[1] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_align, "header"),
        .example = exp2,
        .source = sample_def.section(source_align, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    return model.pageAs(Msg, ctx, s, "Expander", "The Expander has a header and can expand to show a body with more content. Use an Expander when some content is only relevant some of the time (for example to read more information or access additional options for an item).", cards, wrap);
}
