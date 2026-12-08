const zw = @import("zig_winui_reactor");

const model = @import("../model.zig");
pub const View = model.View;

pub fn view(ctx: *model.VCtx) View {
    return ctx.text("Sample Settings Page").styled(.{
        .apply_style = "TitleTextBlockStyle",
        .h_align = .center,
        .v_align = .center,
    });
}
