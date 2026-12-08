const std = @import("std");

const zw = @import("zig_winui_reactor");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
const Gen = model.gen_enums;
pub const Props = @import("../../page_components.zig").Props;

pub const State = struct {
    send: *const fn (model.Msg) void,
    spin: i32 = 1,
};

pub const Msg = union(enum) {
    spin_changed: i32,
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
        .spin_changed => |v| st.spin = v,
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

const spin_labels = [_][]const u8{ "Inline", "Compact" };

fn spinChanged(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    const idx = model.read.radioButtonsSelectedIndexOf(sender) orelse 0;
    return .{ .spin_changed = idx };
}

const source_expr = @embedFile("NumberBoxExpr.txt");
const source_spin = @embedFile("NumberBoxSpin.txt");
const source_format = @embedFile("NumberBoxFormat.txt");

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();

    const s = p.g;

    const placement: Gen.NumberBoxSpinButtonPlacementMode = switch (st.spin) {
        0 => .@"inline",
        else => .compact,
    };

    const box1 = ctx.numberBox(.{
        .accepts_expression = true,
        .header = "Enter an expression:",
        .placeholder_text = "1 + 2^2",
        .value = std.math.nan(f64),
    }).styled(.{ .width = 300, .h_align = .left });

    const box2 = ctx.numberBox(.{
        .header = "Enter an integer:",
        .large_change = 100,
        .small_change = 10,
        .spin_button_placement = placement,
        .value = 10,
    }).styled(.{
        .width = 300,
        .h_align = .left,

        .v_align = .top,
        .automation_name = "NumberBox with spin button",
    });
    const spin_options = ctx.radioButtons(.{
        .items = &spin_labels,
        .selected_index = 0,
        .max_columns = null,
        .header = "SpinButton placement",
        .on_change = ctx.payload("nb-spin", spinChanged),
    });

    const box3 = ctx.numberBox(.{
        .header = "Enter a dollar amount:",
        .placeholder_text = "0.00",
        .number_formatter = "0.25,1,2",
    }).styled(.{ .width = 300, .h_align = .left });

    const cards = a.alloc(View, 3) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = "A NumberBox that evaluates expressions.",
        .example = box1,
        .source = source_expr,
        .source_open = s.source_open,
    }, wrap);
    cards[1] = ce.renderAs(Msg, ctx, .{
        .header = "A NumberBox with a spin button.",
        .example = box2,
        .options = spin_options,
        .source = source_spin,
        .source_open = s.source_open,
    }, wrap);
    cards[2] = ce.renderAs(Msg, ctx, .{
        .header = "A formatted NumberBox that rounds to the nearest 0.25.",
        .example = box3,
        .source = source_format,
        .source_open = s.source_open,
    }, wrap);
    return model.pageAs(Msg, ctx, s, "NumberBox", "Use NumberBox to allow users to enter algebraic equations and numeric input in your app.", cards, wrap);
}
