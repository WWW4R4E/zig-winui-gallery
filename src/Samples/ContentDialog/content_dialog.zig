const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");
const RefSlot = zw.ui.ir.RefSlot;
const dlg = zw.ui.content_dialog;

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;

pub const State = struct {
    send: *const fn (model.Msg) void,
    open: bool = false,
    which: u8 = 0,
    tick: u32 = 0,
    result_0: []const u8 = "",
    result_1: []const u8 = "",
};

pub const Msg = union(enum) {
    show: u8,
    hide: u8,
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
        .show => |which| {
            st.open = true;
            st.which = which;
            st.tick += 1;
        },
        .hide => |which| {
            st.open = false;
            st.which = which;
            st.tick += 1;
        },
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

const body_xaml = @embedFile("ContentDialogBodyXaml.txt");

const src_basic = @embedFile("ContentDialogBasic.txt");

const src_no_default = @embedFile("ContentDialogNoDefault.txt");

const EffectCtx = struct {
    slot: ?*RefSlot = null,
    open: bool = false,
    which: u8 = 0,
};

fn onEffect(raw: ?*anyopaque) ?*anyopaque {
    const ec: *EffectCtx = @ptrCast(@alignCast(raw.?));
    const anchor: ?*anyopaque = if (ec.slot) |s| s.obj else null;
    dlg.sync(ec.open, if (ec.which == 0) .{
        .title = "Save your work?",
        .body_xaml = body_xaml,
        .primary_button = "Save",
        .secondary_button = "Don't Save",
        .close_button = "Cancel",
        .default_button = 1,
        .result_tag = 0,
    } else .{
        .title = "Replace file?",
        .body_xaml = body_xaml,
        .primary_button = "Replace",
        .secondary_button = "Keep",
        .close_button = "Cancel",
        .default_button = 0,
        .result_tag = 1,
    }, anchor);
    return null;
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();

    const s = p.g;

    const slot = ctx.useRef(?*RefSlot, "cd-anchor", null);
    if (slot.value == null) slot.value = ctx.elementRef();
    const ec = ctx.useRef(EffectCtx, "cd-effect-ctx", .{});
    ec.value.slot = slot.value.?;
    ec.value.open = st.open;
    ec.value.which = st.which;

    const fp = (@as(u64, st.which) << 40) | (@as(u64, @intFromBool(st.open)) << 32) | st.tick;
    ctx.useEffect("cd-lifecycle", fp, @ptrCast(&ec.value), onEffect, null);

    const showing = dlg.isShowing();
    const btn0 = ctx.button("Show dialog", if (showing and dlg.currentTag() == 0)
        .{ .hide = 0 }
    else
        .{ .show = 0 });
    const btn1 = ctx.button("Show dialog without a default action", if (showing and dlg.currentTag() == 1)
        .{ .hide = 1 }
    else
        .{ .show = 1 });

    const cards = a.alloc(View, 2) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_basic, "header"),
        .example = ctx.ref(ctx.hstack(0, &.{btn0}), slot.value.?),
        .output = ctx.text(st.result_0),
        .source = sample_def.section(src_basic, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[1] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_no_default, "header"),
        .example = ctx.ref(ctx.hstack(0, &.{btn1}), slot.value.?),
        .output = ctx.text(st.result_1),
        .source = sample_def.section(src_no_default, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    return model.pageAs(Msg, ctx, s, "ContentDialog", "A dialog box that can be customized to contain any XAML content.", cards, wrap);
}
