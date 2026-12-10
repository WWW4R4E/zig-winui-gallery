const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;

pub const State = struct {
    send: *const fn (model.Msg) void,
    xuc_fires: u32 = 0,
};

pub const Msg = union(enum) {
    xuc_fire,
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
        .xuc_fire => st.xuc_fires += 1,
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

const source = @embedFile("XamlUICommandSource.txt");
const prose = "XamlUICommand allows the sharing of the UX associated with a command. " ++
    "In this instance we create a simple Custom Command with a label, icon, shortcut, and description. " ++
    "It's defined as a resource and could be used in many controls, like this AppBarButton. " ++
    "The button (and other controls) automatically gets all these UI properties, without the need to define the properties again.";

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();
    const s = p.g;

    const command = ctx.xamlUICommand(.{
        .label = "Custom XamlUICommand",
        .description = "This is a custom command",
        .icon_source = .{ .kind = .symbol, .value = "Favorite" },
        .keyboard_accelerators = &.{zw.ui.ir.accelerator(68, 2)},
        .on_execute = ctx.bindAuto(.xuc_fire),
    });
    _ = command;

    const button = ctx.appBarButton(
        ctx.symbolIcon(.{ .symbol = .favorite }).styled(.{ .width = 20, .height = 20 }),
        .{
            .label = "Custom XamlUICommand",
            .on_click = ctx.bindAuto(.xuc_fire),
            .keyboard_accelerator_text_override = "Ctrl+D",
        },
    ).styled(.{ .h_align = .left }).named("CustomButton");

    const out = ctx.text(if (st.xuc_fires > 0) "You fired the custom command" else "").styled(.{
        .margin = .{ 8, 0, 0, 0 },
        .font_family = "Global User Interface",
        .h_align = .left,
        .v_align = .center,
    }).named("XamlUICommandOutput").rightOf("CustomButton").alignVerticalCenterWith("CustomButton");

    const relative = ctx.relativePanel(&.{ button, out }, .{}).styled(.{ .h_align = .left });

    const example = ctx.vstack(12, &.{
        ctx.text(prose).styled(.{
            .margin = .{ 0, 0, 0, 12 },
            .text_wrapping = .wrap,
            .h_align = .left,
        }),
        relative,
    });

    const cards = a.alloc(View, 1) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source, "header"),
        .example = example,
        .source = sample_def.section(source, "xaml"),
        .source_open = s.source_open,
        .horizontal_content_alignment = .stretch,
    }, wrap);

    return model.pageAs(Msg, ctx, s, "XamlUICommand", "An object which is used to define the look and feel of a given command, which can be reused across your app, and which is understood natively by the standard XAML controls.", cards, wrap);
}
