const zw = @import("zig_winui_reactor");
const RefSlot = zw.ui.ir.RefSlot;

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
const Theme = model.Theme;
pub const Props = @import("../../page_components.zig").Props;
const sample_def = @import("../../sample_def.zig");

pub const State = struct {
    send: *const fn (model.Msg) void,
    translation: f64 = 32,
};

pub const Msg = union(enum) {
    translation_changed: f64,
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
        .translation_changed => |v| st.translation = v,
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

const ShadowBind = struct {
    border: RefSlot = .{},
    receiver: RefSlot = .{},
};

fn shadowExample(ctx: anytype, z: f64) View {
    const b = ctx.useRef(ShadowBind, "ts-bind", .{});

    const receiver = ctx.ref(
        ctx.gridTemplate("*", "*", &.{}),
        &b.value.receiver,
    ).at(0, 0);

    const border = ctx.ref(
        ctx.themeShadowAttach(
            ctx.border(ctx.text(""), .{}).styled(.{
                .width = 200,
                .height = 200,
                .background = .{ .theme = Theme.card_background },
                .corner_radius_ref = Theme.ref("OverlayCornerRadius"),
            }),
            .{ .receivers = &.{&b.value.receiver}, .translation = z },
        ),
        &b.value.border,
    ).at(0, 0);

    return ctx.gridTemplate("*", "*", &.{ receiver, border }).styled(.{
        .padding = .{ 36, 36, 36, 36 },
    });
}

const src = @embedFile("ThemeShadowSrc.txt");

fn translationChanged(v: f64) Msg {
    return .{ .translation_changed = v };
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const s = p.g;

    const translation_slider = ctx.sliderPayload(ctx.valueChanged("ts-translation", translationChanged)).styled(.{
        .width = 200,
        .minimum = 0,
        .maximum = 64,
        .value = st.translation,

        .step_frequency = 1,
        .tick_frequency = 1,
        .h_align = .left,
        .automation_name = "shadow intensity",
        .header = "Z-translation",
    });

    return model.pageAs(Msg, ctx, s, "ThemeShadow", "", &.{
        ce.renderAs(Msg, ctx, .{
            .header = sample_def.section(src, "header"),
            .example = shadowExample(ctx, st.translation),
            .options = translation_slider,
            .source = sample_def.section(src, "xaml"),
            .source_open = s.source_open,
        }, wrap),
    }, wrap);
}
