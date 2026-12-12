const std = @import("std");

const zw = @import("zig_winui_reactor");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;

pub const State = struct {
    send: *const fn (model.Msg) void,
    cb_secondary: bool = false,
    cb_open: bool = false,
    cb_sticky: bool = false,
    mf_pick: []const u8 = "",
};

pub const Msg = union(enum) {
    cb_secondary_add,
    cb_secondary_remove,
    cb_open,
    cb_close,
    mf_pick: []const u8,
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
        .cb_secondary_add => st.cb_secondary = true,
        .cb_secondary_remove => st.cb_secondary = false,
        .cb_open => {
            st.cb_open = true;
            st.cb_sticky = true;
        },
        .cb_close => {
            st.cb_open = false;
            st.cb_sticky = false;
        },
        .mf_pick => |v| st.mf_pick = v,
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

const src_template = @embedFile("CommandBarTemplate.txt");

const multiple_buttons_secondary = @embedFile("CommandBarMultipleButtonsSecondary.txt");

const cb_labels = [_][]const u8{
    "Add",      "Edit",     "Share",    "Settings",
    "Button 1", "Button 2", "Button 3", "Button 4",
};

fn replaceAll(a: std.mem.Allocator, input: []const u8, needle: []const u8, replacement: []const u8) []const u8 {
    var out = std.ArrayListUnmanaged(u8).empty;
    var pos: usize = 0;
    while (std.mem.indexOfPos(u8, input, pos, needle)) |at| {
        out.appendSlice(a, input[pos..at]) catch return input;
        out.appendSlice(a, replacement) catch return input;
        pos = at + needle.len;
    }
    out.appendSlice(a, input[pos..]) catch return input;
    return out.items;
}

fn resolvedSource(a: std.mem.Allocator, st: *const State) []const u8 {
    var text = replaceAll(a, src_template, "$(IsOpen)", if (st.cb_open) "True" else "False");
    text = replaceAll(a, text, "$(IsSticky)", if (st.cb_sticky) " IsSticky=\"True\" " else "");
    text = replaceAll(a, text, "$(MultipleButtonsSecondaryCommands)", if (st.cb_secondary) multiple_buttons_secondary else "");
    return text;
}

fn pickedLabel(st: *const State) ?[]const u8 {
    for (cb_labels) |label| {
        if (std.mem.eql(u8, st.mf_pick, label)) return label;
    }
    return null;
}

fn commandSpec(ctx: anytype, label: []const u8, glyph: []const u8, secondary: bool) model.MenuItemSpec {
    return .{
        .text = label,
        .glyph = glyph,
        .is_secondary = secondary,
        .click = ctx.bindAuto(.{ .mf_pick = label }),
    };
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();

    const s = p.g;

    var specs = std.ArrayListUnmanaged(model.MenuItemSpec).empty;
    specs.append(a, commandSpec(ctx, "Add", "\u{E710}", false)) catch {};
    specs.append(a, commandSpec(ctx, "Edit", "\u{E70F}", false)) catch {};
    specs.append(a, commandSpec(ctx, "Share", "\u{E72D}", false)) catch {};
    specs.append(a, commandSpec(ctx, "Settings", "\u{E713}", true)) catch {};
    if (st.cb_secondary) {
        specs.append(a, commandSpec(ctx, "Button 1", "\u{E710}", true)) catch {};
        specs.append(a, commandSpec(ctx, "Button 2", "\u{E74D}", true)) catch {};
        specs.append(a, .{ .text = "", .kind = .separator, .is_secondary = true }) catch {};
        specs.append(a, commandSpec(ctx, "Button 3", "\u{E8E7}", true)) catch {};
        specs.append(a, commandSpec(ctx, "Button 4", "\u{E8E8}", true)) catch {};
    }
    const bar = ctx.commandBar(.{
        .items = specs.items,
        .default_label_position = .right,
        .is_open = st.cb_open,
        .is_sticky = st.cb_sticky,
        .is_dynamic_overflow_enabled = true,
    }).styled(.{ .background = .{ .solid = 0x00FFFFFF } });

    const example = ctx.vstack(0, &.{
        bar,
        ctx.text(if (pickedLabel(st)) |label| ctx.fmt("You clicked: {s}", .{label}) else "").styled(.{ .padding = .{ 0, 8, 0, 0 } }),
    });

    const options = ctx.vstack(0, &.{
        ctx.text("Show or hide"),
        ctx.button("Open command bar", .cb_open).styled(.{ .margin = .{ 0, 12, 0, 0 } }),
        ctx.button("Close command bar", .cb_close).styled(.{ .margin = .{ 0, 12, 0, 0 } }),
        ctx.text("Modify content").styled(.{ .margin = .{ 0, 16, 0, 0 } }),
        ctx.button("Add secondary commands", .cb_secondary_add).styled(.{ .margin = .{ 0, 12, 0, 0 } }),
        ctx.button("Remove secondary commands", .cb_secondary_remove).styled(.{ .margin = .{ 0, 12, 0, 0 } }),
    });

    const cards = a.alloc(View, 1) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = "A command bar with labels on the side free floating in a page",
        .example = example,
        .options = options,
        .source = resolvedSource(a, st),
        .source_open = s.source_open,
    }, wrap);
    return model.pageAs(Msg, ctx, s, "CommandBar", "Command bars provide users with easy access to your app's most common tasks. Command bars can provide access to app-level or page-specific commands and can be used with any navigation pattern. By default, the command bar shows a row of icon buttons and an optional \"see more\" button, which is represented by an ellipsis [...].", cards, wrap);
}
