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
        ctx.grid(&.{}, &.{}, &.{})
            .styled(.{ .background = .{ .solid = 0xFFF0E68C }, .min_height = 150, .h_align = .stretch, .v_align = .stretch, .margin = .{ 5, 5, 5, 5 } })
            .cell(.{ .row = 0, .column = 0 }),
        ctx.grid(&.{}, &.{}, &.{})
            .styled(.{ .background = .{ .solid = 0xFFBDB76B }, .min_height = 150, .h_align = .stretch, .v_align = .stretch, .margin = .{ 5, 5, 5, 5 } })
            .cell(.{ .row = 0, .column = 1 }),
        ctx.ellipse(.{ .stroke_thickness = null })
            .styled(.{ .fill = .{ .solid = 0xFF8FBC8F }, .width = 150, .height = 150 })
            .cell(.{ .row = 0, .column = 2 }),
        ctx.ellipse(.{ .stroke_thickness = null })
            .styled(.{ .fill = .{ .solid = 0xFF3CB371 }, .width = 75, .height = 75 })
            .cell(.{ .row = 1, .column = 0 }),
        ctx.grid(&.{}, &.{}, &.{})
            .styled(.{ .background = .{ .solid = 0xFF556B2F }, .min_height = 150, .h_align = .stretch, .v_align = .stretch, .margin = .{ 5, 5, 5, 5 } })
            .cell(.{ .row = 1, .column = 2 }),
    };
    const grid = ctx.grid(&rows, &cols, &kids);
    const lorem_view = ctx.body(lorem).styled(.{ .text_wrapping = .wrap, .h_align = .stretch, .margin = .{ 5, 5, 5, 5 } });
    return ctx.scrollViewer(ctx.vstack(0, &.{ grid, lorem_view }));
}
