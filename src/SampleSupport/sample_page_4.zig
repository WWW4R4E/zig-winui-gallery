const zw = @import("zig_winui_reactor");
const GridLength = zw.ui.view.GridLength;

const model = @import("../model.zig");
pub const View = model.View;

const lorem =
    "Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris nisi ut aliquip ex ea commodo consequat. Duis aute irure dolor in reprehenderit in voluptate velit esse cillum dolore eu fugiat nulla pariatur. Excepteur sint occaecat cupidatat non proident, sunt in culpa qui officia deserunt mollit anim id est laborum.";

pub fn view(ctx: *model.VCtx) View {
    const rows1 = [_]GridLength{ .{ .auto = {} }, .{ .auto = {} } };
    const cols1 = [_]GridLength{ .{ .star = 2 }, .{ .star = 1 }, .{ .star = 1 } };
    const g1 = ctx.grid(&rows1, &cols1, &.{
        ctx.grid(&.{}, &.{}, &.{})
            .styled(.{ .background = .{ .solid = 0xFFE9967A }, .min_height = 150, .h_align = .stretch, .v_align = .stretch, .margin = .{ 5, 5, 5, 5 } })
            .cell(.{ .row = 1, .column = 0 }),
        ctx.grid(&.{}, &.{}, &.{})
            .styled(.{ .background = .{ .solid = 0xFF8B0000 }, .min_height = 150, .h_align = .stretch, .v_align = .stretch, .margin = .{ 5, 5, 5, 5 } })
            .cell(.{ .row = 1, .column = 1 }),
        ctx.grid(&.{}, &.{}, &.{})
            .styled(.{ .background = .{ .solid = 0xFFF08080 }, .min_height = 150, .h_align = .stretch, .v_align = .stretch, .margin = .{ 5, 5, 5, 5 } })
            .cell(.{ .row = 1, .column = 2 }),
    });

    const rows2 = [_]GridLength{ .{ .auto = {} }, .{ .auto = {} }, .{ .star = 1 } };
    const cols2 = [_]GridLength{ .{ .star = 1 }, .{ .star = 1 }, .{ .star = 2 } };
    const g2 = ctx.grid(&rows2, &cols2, &.{
        ctx.grid(&.{}, &.{}, &.{})
            .styled(.{ .background = .{ .solid = 0xFFF08080 }, .min_height = 150, .h_align = .stretch, .v_align = .stretch, .margin = .{ 5, 5, 5, 5 } })
            .cell(.{ .row = 1, .column = 0 }),
        ctx.grid(&.{}, &.{}, &.{})
            .styled(.{ .background = .{ .solid = 0xFF8B0000 }, .min_height = 150, .h_align = .stretch, .v_align = .stretch, .margin = .{ 5, 5, 5, 5 } })
            .cell(.{ .row = 1, .column = 1 }),
        ctx.grid(&.{}, &.{}, &.{})
            .styled(.{ .background = .{ .solid = 0xFFCD5C5C }, .min_height = 150, .h_align = .stretch, .v_align = .stretch, .margin = .{ 5, 5, 5, 5 } })
            .cell(.{ .row = 1, .column = 2 }),
    });
    const lorem_view = ctx.body(lorem).styled(.{ .text_wrapping = .wrap, .h_align = .stretch, .margin = .{ 5, 5, 5, 5 } });

    return ctx.scrollViewer(ctx.vstack(0, &.{ g1, g2, lorem_view }));
}
