const zw = @import("zig_winui_reactor");
const GridLength = zw.ui.view.GridLength;

const model = @import("../model.zig");
pub const View = model.View;

const lorem =
    "Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris nisi ut aliquip ex ea commodo consequat. Duis aute irure dolor in reprehenderit in voluptate velit esse cillum dolore eu fugiat nulla pariatur. Excepteur sint occaecat cupidatat non proident, sunt in culpa qui officia deserunt mollit anim id est laborum.";

pub fn view(ctx: *model.VCtx) View {
    const rows = [_]GridLength{
        .{ .auto = {} }, .{ .auto = {} }, .{ .auto = {} }, .{ .auto = {} },
    };
    const cols = [_]GridLength{
        .{ .star = 1 }, .{ .star = 1 }, .{ .star = 4 },
    };
    const kids = [_]View{
        ctx.ellipse(.{ .stroke_thickness = null })
            .styled(.{ .fill = .{ .solid = 0xFF48D1CC }, .width = 20, .height = 20 })
            .cell(.{ .row = 0, .column = 0 }),
        ctx.ellipse(.{ .stroke_thickness = null })
            .styled(.{ .fill = .{ .solid = 0xFF4682B4 }, .width = 50, .height = 50 })
            .cell(.{ .row = 0, .column = 1 }),
        ctx.grid(&.{}, &.{}, &.{})
            .styled(.{ .background = .{ .solid = 0xFF87CEEB }, .min_height = 150, .h_align = .stretch, .v_align = .stretch, .margin = .{ 5, 5, 5, 5 } })
            .cell(.{ .row = 0, .column = 2 }),
        ctx.ellipse(.{ .stroke_thickness = null })
            .styled(.{ .fill = .{ .solid = 0xFFB0E0E6 }, .width = 50, .height = 50 })
            .cell(.{ .row = 1, .column = 0 }),
        ctx.ellipse(.{ .stroke_thickness = null })
            .styled(.{ .fill = .{ .solid = 0xFF48D1CC }, .width = 20, .height = 20 })
            .cell(.{ .row = 1, .column = 1 }),
        ctx.grid(&.{}, &.{}, &.{})
            .styled(.{ .background = .{ .solid = 0xFF4682B4 }, .min_height = 150, .h_align = .stretch, .v_align = .stretch, .margin = .{ 5, 5, 5, 5 } })
            .cell(.{ .row = 1, .column = 2 }),
    };
    const grid = ctx.grid(&rows, &cols, &kids);
    const lorem_view = ctx.body(lorem).styled(.{ .text_wrapping = .wrap, .h_align = .stretch, .margin = .{ 5, 5, 5, 5 } });
    return ctx.scrollViewer(ctx.vstack(0, &.{ grid, lorem_view }));
}
