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
        .{ .star = 2 }, .{ .star = 1 }, .{ .star = 1 },
    };
    const kids = [_]View{
        ctx.grid(&.{}, &.{}, &.{})
            .styled(.{ .background = .{ .solid = 0xFFD3D3D3 }, .min_height = 150, .h_align = .stretch, .v_align = .stretch, .margin = .{ 5, 5, 5, 5 } })
            .cell(.{ .row = 1, .column = 0 }),
        ctx.grid(&.{}, &.{}, &.{})
            .styled(.{ .background = .{ .solid = 0xFFD3D3D3 }, .min_height = 150, .h_align = .stretch, .v_align = .stretch, .margin = .{ 5, 5, 5, 5 } })
            .cell(.{ .row = 2, .column = 0 }),
        ctx.grid(&.{}, &.{}, &.{})
            .styled(.{ .background = .{ .solid = 0xFFA9A9A9 }, .min_height = 150, .h_align = .stretch, .v_align = .stretch, .margin = .{ 5, 5, 5, 5 } })
            .cell(.{ .row = 1, .column = 1 }),
        ctx.grid(&.{}, &.{}, &.{})
            .styled(.{ .background = .{ .solid = 0xFF808080 }, .min_height = 150, .h_align = .stretch, .v_align = .stretch, .margin = .{ 5, 5, 5, 5 } })
            .cell(.{ .row = 2, .column = 1 }),
        ctx.grid(&.{}, &.{}, &.{})
            .styled(.{ .background = .{ .solid = 0xFFD3D3D3 }, .min_height = 150, .h_align = .stretch, .v_align = .stretch, .margin = .{ 5, 5, 5, 5 } })
            .cell(.{ .row = 1, .column = 2 }),
        ctx.grid(&.{}, &.{}, &.{})
            .styled(.{ .background = .{ .solid = 0xFFA9A9A9 }, .min_height = 150, .h_align = .stretch, .v_align = .stretch, .margin = .{ 5, 5, 5, 5 } })
            .cell(.{ .row = 2, .column = 2 }),
    };
    const grid = ctx.grid(&rows, &cols, &kids);
    const lorem_view = ctx.body(lorem).styled(.{ .text_wrapping = .wrap, .h_align = .stretch, .margin = .{ 5, 5, 5, 5 } });
    return ctx.scrollViewer(ctx.vstack(0, &.{ grid, lorem_view }));
}
