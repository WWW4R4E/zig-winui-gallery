const zw = @import("zig_winui_reactor");
const GridLength = zw.ui.view.GridLength;

const model = @import("../model.zig");
pub const View = model.View;

const lorem =
    "Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris nisi ut aliquip ex ea commodo consequat. Duis aute irure dolor in reprehenderit in voluptate velit esse cillum dolore eu fugiat nulla pariatur. Excepteur sint occaecat cupidatat non proident, sunt in culpa qui officia deserunt mollit anim id est laborum.";

pub fn view(ctx: *model.VCtx) View {
    const rows = [_]GridLength{
        .{ .auto = {} }, .{ .auto = {} }, .{ .auto = {} }, .{ .star = 1 },
    };
    const cols = [_]GridLength{
        .{ .auto = {} }, .{ .star = 1 }, .{ .star = 1 },
    };
    const kids = [_]View{
        ctx.grid(&.{}, &.{}, &.{})
            .styled(.{ .background = .{ .solid = 0xFFA9A9A9 }, .min_height = 150, .h_align = .stretch, .v_align = .stretch, .margin = .{ 6, 6, 6, 6 } })
            .cell(.{ .row = 1, .column = 1 }),
        ctx.grid(&.{}, &.{}, &.{})
            .styled(.{ .background = .{ .solid = 0xFFD3D3D3 }, .min_height = 150, .h_align = .stretch, .v_align = .stretch, .margin = .{ 6, 6, 6, 6 } })
            .cell(.{ .row = 1, .column = 2 }),
        ctx.grid(&.{}, &.{}, &.{})
            .styled(.{ .background = .{ .solid = 0xFFD3D3D3 }, .min_height = 150, .h_align = .stretch, .v_align = .stretch, .margin = .{ 6, 6, 6, 6 } })
            .cell(.{ .row = 2, .column = 1 }),
        ctx.grid(&.{}, &.{}, &.{})
            .styled(.{ .background = .{ .solid = 0xFFA9A9A9 }, .min_height = 150, .h_align = .stretch, .v_align = .stretch, .margin = .{ 6, 6, 6, 6 } })
            .cell(.{ .row = 2, .column = 2 }),
        ctx.grid(&.{}, &.{}, &.{})
            .styled(.{ .background = .{ .theme = .{ .key = "SystemAccentColor" } }, .min_height = 150, .h_align = .stretch, .v_align = .stretch, .width = 250, .margin = .{ 5, 5, 5, 5 } })
            .cell(.{ .row = 1, .column = 0, .row_span = 2, .column_span = 1 }),
        ctx.body(lorem).styled(.{ .text_wrapping = .wrap, .h_align = .stretch, .margin = .{ 6, 12, 6, 12 } })
            .cell(.{ .row = 3, .column = 0, .row_span = 1, .column_span = 3 }),
    };
    return ctx.scrollViewer(ctx.grid(&rows, &cols, &kids));
}
