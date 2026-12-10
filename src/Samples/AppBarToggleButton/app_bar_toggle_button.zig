const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;

pub const State = struct {
    send: *const fn (model.Msg) void,
    shuffle: ?bool = false,
    bitmap: ?bool = false,
    font: ?bool = false,
    path: ?bool = false,
    done: u8 = 0,
};

pub const Msg = union(enum) {
    cycle: model.AppBarToggleWhich,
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
        .cycle => |which| {
            const cur: ?bool = switch (which) {
                .shuffle => st.shuffle,
                .bitmap => st.bitmap,
                .font => st.font,
                .path => st.path,
            };
            const next: ?bool = if (cur == null) false else if (cur.?) (if (which == .path) null else false) else true;
            switch (which) {
                .shuffle => st.shuffle = next,
                .bitmap => st.bitmap = next,
                .font => st.font = next,
                .path => st.path = next,
            }
            st.done |= switch (which) {
                .shuffle => 1,
                .bitmap => 2,
                .font => 4,
                .path => 8,
            };
        },
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

const src_symbol = @embedFile("AppBarToggleButtonSymbol.txt");
const src_bitmap = @embedFile("AppBarToggleButtonBitmap.txt");
const src_font = @embedFile("AppBarToggleButtonFont.txt");
const src_path = @embedFile("AppBarToggleButtonPath.txt");

const path_data = "F1 M 20,20L 24,10L 24,24L 5,24";

fn checkedText(checked: ?bool) []const u8 {
    if (checked) |v| return if (v) "IsChecked = True" else "IsChecked = False";
    return "IsChecked = ";
}

fn checkState(checked: ?bool) model.Style {
    return .{ .is_checked = if (checked) |b| (if (b) .checked else .unchecked) else .indeterminate };
}

fn toggleExample(ctx: anytype, button: View, checked: ?bool, clicked: bool) View {
    return ctx.hstack(0, &.{
        button,
        ctx.text(if (clicked) checkedText(checked) else "").styled(.{ .margin = .{ 8, 0, 0, 0 }, .v_align = .center }),
    });
}

fn clickable(ctx: anytype, button: View, key: []const u8, which: model.AppBarToggleWhich) View {
    _ = key;
    return ctx.withEvents(button, &.{
        .{ .event = .click, .action = ctx.bindAuto(.{ .cycle = which }) },
    });
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();

    const s = p.g;

    const cards = a.alloc(View, 4) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);

    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_symbol, "header"),
        .example = toggleExample(ctx, clickable(ctx, ctx.appBarToggleButton(
            ctx.symbolIcon(.{ .symbol = .shuffle }),
            .{ .label = "SymbolIcon", .is_checked = st.shuffle, .is_three_state = false },
        ), "abt-btn1", .shuffle), st.shuffle, (st.done & 1) != 0),
        .source = sample_def.section(src_symbol, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    cards[1] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_bitmap, "header"),
        .example = toggleExample(ctx, clickable(ctx, ctx.appBarToggleButton(
            ctx.bitmapIcon(.{ .uri_source = "ms-appx:///SampleMedia/Slices2.png" }),
            .{ .label = "BitmapIcon", .is_checked = st.bitmap, .is_three_state = false },
        ), "abt-btn2", .bitmap), st.bitmap, (st.done & 2) != 0),
        .source = sample_def.section(src_bitmap, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    cards[2] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_font, "header"),
        .example = toggleExample(ctx, clickable(ctx, ctx.appBarToggleButton(
            ctx.fontIcon(.{ .glyph = "\u{03A3}", .font_family = "Candara" }),
            .{ .label = "FontIcon", .is_checked = st.font, .is_three_state = false },
        ), "abt-btn3", .font), st.font, (st.done & 4) != 0),
        .source = sample_def.section(src_font, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    cards[3] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_path, "header"),
        .example = toggleExample(ctx, clickable(ctx, ctx.appBarToggleButton(
            ctx.viewbox(ctx.pathIcon(.{ .data = path_data }), .{}),
            .{ .label = "PathIcon", .is_three_state = true },
        ).styled(checkState(st.path)), "abt-btn4", .path), st.path, (st.done & 8) != 0),
        .source = sample_def.section(src_path, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    return model.pageAs(
        Msg,
        ctx,
        s,
        "AppBarToggleButton",
        "An AppBarToggleButton looks like an AppBarButton, but works like a CheckBox. It typically has two states, checked (on) or unchecked (off), but can be indeterminate if the IsThreeState property is true. You can determine it's state by checking the IsChecked property.",
        cards,
        wrap,
    );
}
