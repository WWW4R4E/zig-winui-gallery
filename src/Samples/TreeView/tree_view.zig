const zw = @import("zig_winui_reactor");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;
const sample_def = @import("../../sample_def.zig");

const nodes_windows = [_][]const u8{
    "Work Documents",
    "  XYZ Functional Spec",
    "  Feature Schedule",
    "Home Remodel",
    "  Contractor Contact Info",
    "  Paint Color Scheme",
    "Personal Documents",
};

const nodes_data = [_][]const u8{
    "Documents",
    "  ProjectProposal",
    "  BudgetReport",
    "Projects",
    "  Project Plan",
};
const source_drag_drop = @embedFile("TreeViewDragDrop.txt");
const source_multi_selection = @embedFile("TreeViewMultiSelection.txt");
const source_databinding = @embedFile("TreeViewDatabinding.txt");
const source_template_selector = @embedFile("TreeViewTemplateSelector.txt");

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

    const tree1 = ctx.treeView(.{ .items = &nodes_windows, .selection_mode = .single, .can_drag_items = true, .can_reorder_items = true }).styled(.{
        .height = 280,
        .width = 360,
    });
    const tree2 = ctx.treeView(.{ .items = &nodes_windows, .selection_mode = .multiple, .can_drag_items = false, .can_reorder_items = false }).styled(.{
        .height = 280,
        .width = 360,
    });
    const tree3 = ctx.treeView(.{ .items = &nodes_data, .selection_mode = .single, .can_drag_items = false, .can_reorder_items = false }).styled(.{
        .height = 200,
        .width = 360,
    });
    const tree4 = ctx.treeView(.{ .items = &nodes_data, .selection_mode = .single, .can_drag_items = false, .can_reorder_items = false }).styled(.{
        .height = 200,
        .width = 360,
    });

    const cards = a.alloc(View, 4) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_drag_drop, "header"),
        .example = tree1,
        .source = sample_def.section(source_drag_drop, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[1] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_multi_selection, "header"),
        .example = tree2,
        .source = sample_def.section(source_multi_selection, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[2] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_databinding, "header"),
        .example = tree3,
        .source = sample_def.section(source_databinding, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[3] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_template_selector, "header"),
        .example = tree4,
        .source = sample_def.section(source_template_selector, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    return model.pageAs(Msg, ctx, s, "TreeView", "", cards, wrap);
}
