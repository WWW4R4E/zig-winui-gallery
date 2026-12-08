const zw = @import("zig_winui_reactor");
const GridLength = zw.ui.view.GridLength;

const model = @import("../model.zig");
pub const View = model.View;

const lorem_title = "Lorem ipsum dolor sit amet, consectetur adipiscing elit";
const lorem =
    "Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris nisi ut aliquip ex ea commodo consequat. Duis aute irure dolor in reprehenderit in voluptate velit esse cillum dolore eu fugiat nulla pariatur. Excepteur sint occaecat cupidatat non proident, sunt in culpa qui officia deserunt mollit anim id est laborum.";

pub fn view(ctx: *model.VCtx) View {
    const rows = [_]GridLength{ .{ .auto = {} }, .{ .auto = {} } };
    const cols = [_]GridLength{ .{ .auto = {} }, .{ .star = 1 } };
    const panel = ctx.vstack(0, &.{
        ctx.text(lorem_title).styled(.{
            .apply_style = "TitleTextBlockStyle",
            .text_wrapping = .wrap,
            .margin = .{ 0, 0, 0, 12 },
        }),
        ctx.body(lorem).styled(.{ .text_wrapping = .wrap }),
    }).styled(.{ .min_height = 200, .margin = .{ 12, 12, 12, 12 } })
        .cell(.{ .row = 1, .column = 1 });
    const kids = [_]View{
        ctx.grid(&.{}, &.{}, &.{})
            .styled(.{ .background = .{ .theme = .{ .key = "SystemAccentColor" } }, .min_height = 150, .h_align = .stretch, .v_align = .stretch, .width = 150, .height = 200, .margin = .{ 12, 12, 12, 12 } })
            .cell(.{ .row = 1, .column = 0 }),
        panel,
    };
    return ctx.scrollViewer(ctx.grid(&rows, &cols, &kids));
}
