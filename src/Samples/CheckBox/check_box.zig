const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;

const source_two = @embedFile("CheckBoxTwo.txt");
const source_three = @embedFile("CheckBoxThree.txt");
const source_select = @embedFile("CheckBoxSelect.txt");

fn checkState(v: ?bool) model.Style {
    return .{ .is_checked = if (v) |b| (if (b) .checked else .unchecked) else .indeterminate };
}

pub const State = struct {
    send: *const fn (model.Msg) void,
    two_state_output: []const u8 = "",
    three_state_output: []const u8 = "",
    option_all: ?bool = null,
    option1: bool = false,
    option2: bool = true,
    option3: bool = false,
};

pub const Msg = union(enum) {
    two_state_changed: bool,
    three_state_set: i8,
    select_all_set: ?bool,
    option_set: struct { index: u8, value: bool },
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
        .two_state_changed => |v| st.two_state_output = if (v)
            "You checked the box."
        else
            "You unchecked the box.",
        .three_state_set => |v| st.three_state_output = switch (v) {
            1 => "CheckBox is checked.",
            0 => "CheckBox is unchecked.",
            else => "CheckBox state is indeterminate.",
        },
        .select_all_set => |v| {
            st.option_all = v;
            st.option1 = v orelse false;
            st.option2 = v orelse false;
            st.option3 = v orelse false;
        },
        .option_set => |o| {
            switch (o.index) {
                1 => st.option1 = o.value,
                2 => st.option2 = o.value,
                3 => st.option3 = o.value,
                else => {},
            }
            st.option_all = if (st.option1 and st.option2 and st.option3)
                true
            else if (!st.option1 and !st.option2 and !st.option3)
                false
            else
                null;
        },
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const s = p.g;

    const two = ctx.checkBox(
        "Two-state CheckBox",
        .{ .two_state_changed = true },
        .{ .two_state_changed = false },
    );
    const two_output = ctx.text(st.two_state_output).styled(model.body_style);

    var three = ctx.checkBoxConfig(.{
        .label = "Three-state CheckBox",
        .on_checked = .{ .three_state_set = 1 },
        .on_unchecked = .{ .three_state_set = 0 },
        .on_indeterminate = .{ .three_state_set = -1 },
    });
    three = three.styled(.{ .is_three_state = true });
    const three_output = ctx.text(st.three_state_output).styled(model.body_style);

    const indent: [4]f32 = .{ 24, 0, 0, 0 };
    var select_all = ctx.checkBoxConfig(.{
        .label = "Select all",
        .on_checked = .{ .select_all_set = true },
        .on_unchecked = .{ .select_all_set = false },
        .on_indeterminate = .{ .select_all_set = @as(?bool, null) },
    });
    select_all = select_all.styled(.{ .is_three_state = true, .is_checked = checkState(st.option_all).is_checked.? });
    const option1 = ctx.checkBox(
        "Option 1",
        .{ .option_set = .{ .index = 1, .value = true } },
        .{ .option_set = .{ .index = 1, .value = false } },
    ).styled(.{ .margin = indent, .is_checked = if (st.option1) .checked else .unchecked });
    const option2 = ctx.checkBox(
        "Option 2",
        .{ .option_set = .{ .index = 2, .value = true } },
        .{ .option_set = .{ .index = 2, .value = false } },
    ).styled(.{ .margin = indent, .is_checked = if (st.option2) .checked else .unchecked });
    const option3 = ctx.checkBox(
        "Option 3",
        .{ .option_set = .{ .index = 3, .value = true } },
        .{ .option_set = .{ .index = 3, .value = false } },
    ).styled(.{ .margin = indent, .is_checked = if (st.option3) .checked else .unchecked });
    const select_example = ctx.vstack(0, &.{ select_all, option1, option2, option3 });

    const cards = ctx.arena.allocator().alloc(View, 3) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_two, "header"),
        .example = ctx.hstack(0, &.{two}),
        .output = two_output,
        .source = sample_def.section(source_two, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[1] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_three, "header"),
        .example = ctx.hstack(0, &.{three}),
        .output = three_output,
        .source = sample_def.section(source_three, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[2] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_select, "header"),
        .example = select_example,
        .source = sample_def.section(source_select, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    return model.pageAs(Msg, ctx, s, "CheckBox", "A control that a user can select or clear.", cards, wrap);
}
