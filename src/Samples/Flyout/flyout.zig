const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");
const RefSlot = zw.ui.ir.RefSlot;

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;

pub const State = struct {
    send: *const fn (model.Msg) void,
    note: []const u8 = "",
    hide_tick: u64 = 0,
};

pub const Msg = union(enum) {
    confirm,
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
        .confirm => {
            st.note = "";
            st.hide_tick +%= 1;
        },
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

const HideCtx = struct { slot: *RefSlot, tick: u64 };

fn hideOnConfirm(raw: ?*anyopaque) ?*anyopaque {
    const c: *HideCtx = @ptrCast(@alignCast(raw.?));
    if (c.tick == 0) return null;
    const obj = c.slot.obj orelse return null;
    const abi = zw.abi;
    const gen = zw.generated;
    const base = abi.ComPtr(abi.IInspectable_Vtbl).init(obj, abi.currentThreadId());
    var out: *anyopaque = undefined;
    abi.check(base.vtbl.base.QueryInterface(base.ptr, &gen.IID_IFlyoutBase, &out)) catch return null;
    var flyout = abi.ComPtr(gen.IFlyoutBase_Vtbl).init(out, abi.currentThreadId());
    defer flyout.deinit();
    abi.check(flyout.vtbl.Hide(flyout.ptr)) catch |e| {
        zw.log.err("flyout: IFlyoutBase.Hide failed: {s}\n", .{@errorName(e)});
    };
    return null;
}

const src = @embedFile("FlyoutSrc.txt");

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();
    const s = p.g;

    const fslot = ctx.useRef(?*RefSlot, "fly-cart-slot", null);
    if (fslot.value == null) fslot.value = ctx.elementRef();
    const hide_ctx = ctx.useRef(HideCtx, "fly-hide-fx", .{ .slot = fslot.value.?, .tick = st.hide_tick });
    hide_ctx.value.slot = fslot.value.?;
    hide_ctx.value.tick = st.hide_tick;
    ctx.useEffect("fly-hide-fx", st.hide_tick, @ptrCast(&hide_ctx.value), hideOnConfirm, null);

    const flyout_content = ctx.vstack(0, &.{
        ctx.text("All items will be removed. Do you want to continue?")
            .styled(.{ .apply_style = "BaseTextBlockStyle", .margin = .{ 0, 0, 0, 12 }, .max_width = 280 }),
        ctx.button("Yes, empty my cart", .confirm),
    });
    const cart = ctx.buttonWithFlyout(
        ctx.text("Empty cart"),
        ctx.ref(ctx.flyout(flyout_content, .{ .placement = .bottom }), fslot.value.?),
        null,
    );

    const out1 = ctx.text(st.note)
        .styled(.{ .apply_style = "OutputTextBlockStyle" });

    const cards = a.alloc(View, 1) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src, "header"),
        .example = cart,
        .output = out1,
        .source = sample_def.section(src, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    return model.pageAs(Msg, ctx, s, "Flyout", "Shows contextual information and enables user interaction.", cards, wrap);
}
