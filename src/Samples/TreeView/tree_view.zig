const std = @import("std");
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

const explorer_folder_names = [_][]const u8{ "Documents", "Projects" };

const explorer_tree = [_]zw.ui.ir.TreeNodeSpec{
    .{
        .key = "Documents",
        .token = "Documents",
        .is_expanded = true,
        .children = &[_]zw.ui.ir.TreeNodeSpec{
            .{ .key = "ProjectProposal", .token = "ProjectProposal" },
            .{ .key = "BudgetReport", .token = "BudgetReport" },
        },
    },
    .{
        .key = "Projects",
        .token = "Projects",
        .is_expanded = true,
        .children = &[_]zw.ui.ir.TreeNodeSpec{
            .{ .key = "Project Plan", .token = "Project Plan" },
        },
    },
};

const ExplorerCellCtx = struct {
    assets_base: []const u8 = "",
    folder_names: []const []const u8 = &.{},
};
var explorer_cell_ctx: ExplorerCellCtx = .{};

fn isExplorerFolder(name: []const u8) bool {
    for (explorer_cell_ctx.folder_names) |folder| {
        if (std.mem.eql(u8, name, folder)) return true;
    }
    return false;
}

fn explorerCell(
    vc: *model.VCtx,
    c: *ExplorerCellCtx,
    _: i32,
    text: []const u8,
    arena: std.mem.Allocator,
    _: zw.ui.view.CellPayload,
) anyerror!View {
    const label = vc.text(try arena.dupe(u8, text));
    const spacer = vc.text("").styled(.{ .margin = .{ 0, 0, 10, 0 } });

    if (isExplorerFolder(text)) {
        const uri = try std.fmt.allocPrint(arena, "{s}SampleMedia/folder.png", .{c.assets_base});
        const image = vc.image(uri).styled(.{ .width = 20 });
        return vc.hstack(0, &.{ image, spacer, label });
    }
    const icon = vc.fontIcon(.{ .glyph = "\u{E8A5}" });
    return vc.hstack(0, &.{ icon, spacer, label });
}

const source_drag_drop = @embedFile("TreeViewDragDrop.txt");
const source_multi_selection = @embedFile("TreeViewMultiSelection.txt");
const source_databinding = @embedFile("TreeViewDatabinding.txt");
const source_template_selector = @embedFile("TreeViewTemplateSelector.txt");

pub const State = struct {
    send: *const fn (model.Msg) void,
    drag_start_count: u64 = 0,
};

pub const Msg = union(enum) {
    item_drag_starting,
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
        .item_drag_starting => st.drag_start_count +%= 1,
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

fn onItemDragStarting(_: model.PayloadSink, _: ?*anyopaque) Msg {
    return .item_drag_starting;
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();

    const s = p.g;

    explorer_cell_ctx = .{ .assets_base = s.assets_base, .folder_names = &explorer_folder_names };
    const explorer_builder = zw.ui.component.typedCellBuilderFor(model.Msg, ExplorerCellCtx, &explorer_cell_ctx, explorerCell);

    const tree1 = ctx.vstack(0, &.{
        ctx.treeView(.{
            .items = &nodes_windows,
            .selection_mode = .single,
            .can_drag_items = true,
            .can_reorder_items = true,
            .on_item_drag_starting = ctx.payload("tv1-drag-start", onItemDragStarting),
        }).styled(.{ .height = 280, .width = 360 }),
        ctx.text(ctx.fmt("Drag starting events: {d}", .{st.drag_start_count})),
    });
    const tree2 = ctx.treeView(.{ .items = &nodes_windows, .selection_mode = .multiple, .can_drag_items = false, .can_reorder_items = false }).styled(.{
        .height = 280,
        .width = 360,
    });
    const tree3 = ctx.treeView(.{ .items = &nodes_data, .selection_mode = .single, .can_drag_items = false, .can_reorder_items = false }).styled(.{
        .height = 200,
        .width = 360,
    });
    const tree4 = ctx.treeView(.{
        .nodes = &explorer_tree,
        .selection_mode = .single,
        .can_drag_items = false,
        .can_reorder_items = false,
        .item_template = explorer_builder,
    }).styled(.{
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
