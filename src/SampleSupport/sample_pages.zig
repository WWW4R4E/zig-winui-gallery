const model = @import("../model.zig");
pub const View = model.View;
const p1 = @import("sample_page_1.zig");
const p2 = @import("sample_page_2.zig");
const p3 = @import("sample_page_3.zig");
const p4 = @import("sample_page_4.zig");
const p5 = @import("sample_page_5.zig");
const p6 = @import("sample_page_6.zig");
const settings = @import("sample_settings_page.zig");

pub const lorem =
    "Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris nisi ut aliquip ex ea commodo consequat. Duis aute irure dolor in reprehenderit in voluptate velit esse cillum dolore eu fugiat nulla pariatur. Excepteur sint occaecat cupidatat non proident, sunt in culpa qui officia deserunt mollit anim id est laborum.";
pub const lorem_title = "Lorem ipsum dolor sit amet, consectetur adipiscing elit";

pub fn byTag(ctx: *model.VCtx, tag: []const u8, is_settings: bool) View {
    if (is_settings) return settings.view(ctx);
    if (tag.len == 0) return p1.view(ctx);
    const d = tag[tag.len - 1];
    if (d < '1' or d > '6') return p1.view(ctx);
    return byIndex(ctx, d - '1');
}

pub fn byIndex(ctx: *model.VCtx, index: usize) View {
    return switch (index) {
        0 => p1.view(ctx),
        1 => p2.view(ctx),
        2 => p3.view(ctx),
        3 => p4.view(ctx),
        4 => p5.view(ctx),
        5 => p6.view(ctx),
        else => p1.view(ctx),
    };
}
