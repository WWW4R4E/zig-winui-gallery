const zw = @import("zig_winui_reactor");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const wsp = @import("../../windowing_support.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;
const sample_def = @import("../../sample_def.zig");

pub const State = struct {
    send: *const fn (model.Msg) void,
    g: *const model.State,
};

pub const Msg = union(enum) {
    show_window,
    root: model.Msg,
};

fn wrap(m: model.Msg) Msg {
    return .{ .root = m };
}

pub fn create(p: Props, _: *anyopaque) !State {
    return .{ .send = p.send, .g = p.g };
}

pub fn update(st: *State, m: Msg, _: *anyopaque) void {
    switch (m) {
        .show_window => wsp.open(.backdrop, .{
            .title = "System Backdrop demo",
            .body = "This window uses the selected system backdrop material.",
            .backdrop = @intCast(st.g.backdrop_kind),
        }),
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

const intro1 =
    "A window can use one of the following system backdrops:\n" ++
    "1. Mica — An opaque material that samples the desktop wallpaper once to tint the window background. Best for main app windows.\n" ++
    "2. Mica Alt — A variant of Mica with stronger tinting. Recommended for apps with a tabbed title bar.\n" ++
    "3. Desktop Acrylic (Base) — A semi-transparent material that shows a blurred view of the content behind the window.\n" ++
    "4. Desktop Acrylic (Thin) — A lighter variant of Desktop Acrylic with more transparency.\n\n" ++
    "Mica vs. Acrylic: Mica is opaque and renders the desktop wallpaper within the window background. " ++
    "Desktop Acrylic is semi-transparent and reveals a blurred view of what is behind the window in real-time. " ++
    "Mica is more performant because it captures the wallpaper only once, while Acrylic updates continuously.\n\n" ++
    "There are three backdrop types in the API:\n" ++
    "• SystemBackdrop — The base class of every backdrop type.\n" ++
    "• MicaBackdrop — Applies the Mica material. Set the Kind property to switch between Base and Alt.\n" ++
    "• DesktopAcrylicBackdrop — Applies the Desktop Acrylic material (Base type only).\n\n" ++
    "All Mica variants require Windows 11 build 22000 or later. In-app acrylic (AcrylicBrush) is a separate XAML brush used within UI elements, not a window backdrop.";

const intro2 =
    "MicaController provides a customizable way to apply the Mica material. You can modify: FallbackColor, Kind, LuminosityOpacity, TintColor, and TintOpacity.\n\n" ++
    "There are 2 kinds of Mica:\n" ++
    "1. Base — The default, lighter appearance.\n" ++
    "2. Alt — A darker appearance with stronger tinting of the desktop wallpaper.\n";

const intro3 =
    "DesktopAcrylicController provides a customizable way to apply the Desktop Acrylic material. It supports the same customization properties as MicaController.\n\n" ++
    "There are 2 kinds of Desktop Acrylic:\n" ++
    "1. Base — The default, darker appearance with less transparency.\n" ++
    "2. Thin — A lighter appearance with more transparency.\n\n" ++
    "Note: DesktopAcrylicBackdrop always uses the Base kind. To use the Thin kind, you must use DesktopAcrylicController directly.";

const src1 = @embedFile("SystemBackdropsSrc1.txt");
const src2 = @embedFile("SystemBackdropsSrc2.txt");
const src3 = @embedFile("SystemBackdropsSrc3.txt");

fn exampleCard(ctx: *zw.ui.component.ViewCtx(Msg), s: *const model.State, intro: []const u8, source: []const u8) View {
    return ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source, "header"),
        .example = ctx.vstack(0, &.{
            ctx.text(intro).styled(.{ .text_wrapping = .wrap_whole_words }),
            ctx.button("Show window", .show_window)
                .styled(.{ .margin = .{ 0, 10, 0, 0 } }),
        }),
        .source = sample_def.section(source, "xaml"),
        .source_open = s.source_open,
    }, wrap);
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    _ = st;
    const a = ctx.arena.allocator();
    const s = p.g;
    const cards = a.alloc(View, 3) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = exampleCard(ctx, s, intro1, src1);
    cards[1] = exampleCard(ctx, s, intro2, src2);
    cards[2] = exampleCard(ctx, s, intro3, src3);
    return model.pageAs(Msg, ctx, s, "System Backdrops (Mica/Acrylic)", "", cards, wrap);
}
