const std = @import("std");

const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;

pub const State = struct {
    send: *const fn (model.Msg) void,
    done: u8 = 0,
};

pub const Msg = union(enum) {
    done: u8,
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
        .done => |bit| st.done |= bit,
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

const src_symbol = @embedFile("AppBarButtonSymbol.txt");
const src_bitmap = @embedFile("AppBarButtonBitmap.txt");
const src_font = @embedFile("AppBarButtonFont.txt");
const src_path = @embedFile("AppBarButtonPath.txt");
const src_accel = @embedFile("AppBarButtonAccel.txt");
const src_flyout = @embedFile("AppBarButtonFlyout.txt");

const path_data = "F1 M 20,20L 24,10L 24,24L 5,24";

fn appBarButtonWithFlyout(ctx: anytype, content: View, flyout_view: View, cfg: zw.ui.component.AppBarButtonConfig) View {
    var v = ctx.appBarButton(content, cfg);
    if (v != .generated or v.generated.children.len == 0) return v;
    const kids = ctx.arena.allocator().alloc(zw.ui.view.GeneratedChild, 2) catch return v;
    kids[0] = .{ .slot = 0, .view = v.generated.children[0].view };
    kids[1] = .{ .slot = 1, .view = ctx.child(flyout_view) };
    v.generated.children = kids;
    return v;
}

fn iconExample(ctx: anytype, button: View, clicked: bool, label: []const u8) View {
    const output: []const u8 = if (clicked) label else "";
    return ctx.hstack(0, &.{
        button,
        ctx.text(output).styled(.{ .margin = .{ 8, 0, 0, 0 }, .v_align = .center }),
    });
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();
    const s = p.g;

    const cards = a.alloc(View, 6) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);

    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_symbol, "header"),
        .example = iconExample(ctx, ctx.appBarButton(
            ctx.symbolIcon(.{ .symbol = .like }),
            .{ .label = "SymbolIcon", .on_click = ctx.bindAuto(.{ .done = 1 }) },
        ), (st.done & 1) != 0, "You clicked: Button1"),
        .source = sample_def.section(src_symbol, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    cards[1] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_bitmap, "header"),
        .example = iconExample(ctx, ctx.appBarButton(
            ctx.bitmapIcon(.{ .uri_source = "ms-appx:///SampleMedia/Slices2.png" }),
            .{ .label = "BitmapIcon", .on_click = ctx.bindAuto(.{ .done = 2 }) },
        ), (st.done & 2) != 0, "You clicked: Button2"),
        .source = sample_def.section(src_bitmap, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    cards[2] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_font, "header"),
        .example = iconExample(ctx, ctx.appBarButton(
            ctx.fontIcon(.{ .glyph = "\u{03A3}", .font_family = "Candara" }),
            .{ .label = "FontIcon", .on_click = ctx.bindAuto(.{ .done = 4 }) },
        ), (st.done & 4) != 0, "You clicked: Button3"),
        .source = sample_def.section(src_font, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    cards[3] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_path, "header"),
        .example = iconExample(ctx, ctx.appBarButton(
            ctx.viewbox(ctx.pathIcon(.{ .data = path_data }), .{ .stretch = .uniform }),
            .{ .label = "PathIcon", .on_click = ctx.bindAuto(.{ .done = 8 }) },
        ), (st.done & 8) != 0, "You clicked: Button4"),
        .source = sample_def.section(src_path, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    cards[4] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_accel, "header"),
        .example = iconExample(ctx, ctx.appBarButton(
            ctx.symbolIcon(.{ .symbol = .save }),
            .{
                .label = "Save",
                .on_click = ctx.bindAuto(.{ .done = 16 }),
                .keyboard_accelerator_text_override = "Ctrl+S",
            },
        ), (st.done & 16) != 0, "You clicked: Button5"),
        .source = sample_def.section(src_accel, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    const input = ctx.textBox("", null).styled(.{
        .min_width = 240,
        .placeholder_text = "Input text here",
    });
    const flyout_btn = appBarButtonWithFlyout(
        ctx,
        ctx.symbolIcon(.{ .symbol = .edit }),
        ctx.flyout(input, .{}),
        .{ .label = "Edit", .allow_focus_on_interaction = true },
    );
    cards[5] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_flyout, "header"),
        .example = flyout_btn,
        .source = sample_def.section(src_flyout, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    return model.pageAs(Msg, ctx, s, "AppBarButton", "AppBarButton differs from standard buttons in several ways:\n- Their default appearance is a transparent background with a smaller size.\n- You use the Label and Icon properties to set the content instead of the Content property. The Content property is ignored.\n- The button's IsCompact property controls its size.", cards, wrap);
}
