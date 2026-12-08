const std = @import("std");

const zw = @import("zig_winui_reactor");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;

pub const State = struct {
    send: *const fn (model.Msg) void,
    extend: bool = true,
    tall: bool = false,
};

pub const Msg = union(enum) {
    extend_toggle,
    tall_toggle,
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
        .extend_toggle => st.extend = !st.extend,
        .tall_toggle => st.tall = !st.tall,
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

fn toggleRow(ctx: anytype, key: []const u8, header: []const u8, m: Msg, on: bool) View {
    _ = key;
    return ctx.vstack(2, &.{
        ctx.text(header).styled(model.secondary_style),
        ctx.toggleSwitch(m).styled(.{ .is_on = on }),
    });
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();
    const s = p.g;
    var cards = std.ArrayListUnmanaged(View).empty;

    const color_options = ctx.vstack(8, &.{
        ctx.text("BackgroundColor").styled(model.secondary_style),
        ctx.colorPicker(.{ .color = "#FFF2F6FA" }),
        ctx.text("ForegroundColor").styled(model.secondary_style),
        ctx.colorPicker(.{ .color = "#FF1E2933" }),
        ctx.text("ButtonBackgroundColor").styled(model.secondary_style),
        ctx.colorPicker(.{ .color = "#FF3B82F6" }),
        ctx.text("ButtonHoverBackgroundColor").styled(model.secondary_style),
        ctx.colorPicker(.{ .color = "#FF2563EB" }),
    });
    const color_example = ctx.vstack(12, &.{
        ctx.text("For the default title bar and basic scenarios, use the TitleBar control.").styled(model.body_style),
        ctx.button("Show window", wrap(.tb_show)),
    });
    const bg: u32 = 0xFFF2F6FA;
    const fg: u32 = 0xFF1E2933;
    const color_caption = ctx.vstack(6, &.{
        ctx.text(ctx.fmt("Default ARGB — background: #{X:0>8}, foreground: #{X:0>8}", .{ bg, fg })).styled(model.secondary_style),
    });
    cards.append(a, ce.renderAs(Msg, ctx, .{
        .header = "AppWindowTitleBar — color customization",
        .description = "Fine-grained control of the native title bar appearance, system button colors and active/inactive states.",
        .example = color_example,
        .output = color_caption,
        .options = color_options,
        .source = "// AppWindow.TitleBar.BackgroundColor = ... (IReference<Color> not projected)",
        .source_open = s.source_open,
    }, wrap)) catch {};

    const extend_options = ctx.vstack(8, &.{
        toggleRow(ctx, "tb-extend", "Extend content into title bar", .extend_toggle, st.extend),
        toggleRow(ctx, "tb-tall", "TitleBarHeightOption = Tall", .tall_toggle, st.tall),
    });
    cards.append(a, ce.renderAs(Msg, ctx, .{
        .header = "Extending content into the AppWindowTitleBar area",
        .description = "Extend client content into the caption area and choose a Standard or Tall caption height.",
        .example = ctx.vstack(12, &.{
            ctx.text("The order matters: extend content first, then set the preferred height option.").styled(model.body_style),
            ctx.button("Show window", wrap(.tb_show)),
        }),
        .output = ctx.text(ctx.fmt("Extended: {s}, Height: {s}", .{
            if (st.extend) "true" else "false",
            if (st.tall) "Tall" else "Standard",
        })).styled(model.body_style),
        .options = extend_options,
        .source = "window.setExtendsContentIntoTitleBar(extend); window.setTitleBarHeightOption(tall ? .tall : .standard);",
        .source_open = s.source_open,
    }, wrap)) catch {};

    return model.pageAs(Msg, ctx, s, "AppWindowTitleBar", "Deep, fine-grained customization of the app window title bar.", cards.items, wrap);
}
