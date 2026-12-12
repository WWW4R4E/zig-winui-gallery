const std = @import("std");

const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");
const RefSlot = zw.ui.ir.RefSlot;

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;

pub const State = struct {
    send: *const fn (model.Msg) void,
    cbf_clicks: u32 = 0,
    cbf_context_gen: u64 = 0,
    mf_pick: []const u8 = "",
};

pub const Msg = union(enum) {
    cbf_click,
    cbf_context_requested,
    mf_pick: []const u8,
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
        .cbf_click => st.cbf_clicks += 1,
        .cbf_context_requested => st.cbf_context_gen +%= 1,
        .mf_pick => |v| st.mf_pick = v,
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

const src = @embedFile("CommandBarFlyoutSrc.txt");

const cbf_labels = [_][]const u8{ "Share", "Save", "Delete", "Resize", "Move" };

fn pickedLabel(st: *const State) ?[]const u8 {
    for (cbf_labels) |label| {
        if (std.mem.eql(u8, st.mf_pick, label)) return label;
    }
    return null;
}

fn commandSpec(ctx: anytype, label: []const u8, glyph: ?[]const u8, secondary: bool) model.MenuItemSpec {
    return .{
        .text = label,
        .glyph = glyph,
        .is_secondary = secondary,
        .click = ctx.bindAuto(.{ .mf_pick = label }),
    };
}

const OpenCtx = struct {
    flyout: *RefSlot,
    image: *RefSlot,
    tick: u64 = 0,
    transient: bool = false,
    hide_first: bool = false,
};

fn showMenuAt(raw: ?*anyopaque) ?*anyopaque {
    const c: *OpenCtx = @ptrCast(@alignCast(raw.?));
    if (c.tick == 0) return null;
    if (c.hide_first) zw.ui.flyout_show.hide(c.flyout) catch {};
    const mode: zw.ui.generated_controls.FlyoutShowMode = if (c.transient) .transient else .standard;
    zw.ui.flyout_show.showAtWithOptions(
        std.heap.page_allocator,
        c.flyout,
        c.image,
        @backingInt(zw.ui.generated_controls.FlyoutPlacementMode.right_edge_aligned_top),
        @backingInt(mode),
    ) catch {};
    return null;
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();

    const s = p.g;

    var specs = std.ArrayListUnmanaged(model.MenuItemSpec).empty;
    specs.append(a, commandSpec(ctx, "Share", "\u{E72D}", false)) catch {};
    specs.append(a, commandSpec(ctx, "Save", "\u{E74E}", false)) catch {};
    specs.append(a, commandSpec(ctx, "Delete", "\u{E74D}", false)) catch {};
    specs.append(a, commandSpec(ctx, "Resize", null, true)) catch {};
    specs.append(a, commandSpec(ctx, "Move", null, true)) catch {};
    const flyout_slot = ctx.useRef(?*RefSlot, "cbf-flyout-slot", null);
    if (flyout_slot.value == null) flyout_slot.value = ctx.elementRef();
    const image_slot = ctx.useRef(?*RefSlot, "cbf-image-slot", null);
    if (image_slot.value == null) image_slot.value = ctx.elementRef();
    const left_ctx = ctx.useRef(OpenCtx, "cbf-left-fx", .{
        .flyout = flyout_slot.value.?,
        .image = image_slot.value.?,
        .transient = true,
        .hide_first = true,
    });
    left_ctx.value.flyout = flyout_slot.value.?;
    left_ctx.value.image = image_slot.value.?;
    left_ctx.value.tick = st.cbf_clicks;
    ctx.useEffect("cbf-left-fx", st.cbf_clicks, @ptrCast(&left_ctx.value), showMenuAt, null);

    const right_ctx = ctx.useRef(OpenCtx, "cbf-right-fx", .{
        .flyout = flyout_slot.value.?,
        .image = image_slot.value.?,
        .transient = false,
        .hide_first = false,
    });
    right_ctx.value.flyout = flyout_slot.value.?;
    right_ctx.value.image = image_slot.value.?;
    right_ctx.value.tick = st.cbf_context_gen;
    ctx.useEffect("cbf-right-fx", st.cbf_context_gen, @ptrCast(&right_ctx.value), showMenuAt, null);

    const flyout = ctx.ref(ctx.commandBarFlyout(.{
        .placement = .right_edge_aligned_top,
        .show_mode = .transient,
        .items = specs.items,
    }), flyout_slot.value.?);

    const image = ctx.ref(
        ctx.image(ctx.fmt("{s}SampleMedia/rainier.jpg", .{s.assets_base})).styled(.{ .height = 300 }),
        image_slot.value.?,
    );
    const image_button = ctx.buttonWithFlyout(image, flyout, .cbf_click)
        .styled(.{
        .margin = .{ 0, 12, 0, 12 },
        .padding = .{ 0, 0, 0, 0 },
        .automation_name = "mountain",
    });

    const image_with_context = ctx.withEvents(
        ctx.border(image_button, .{}),
        &ctx.contextRequested("cbf-context", .cbf_context_requested),
    );

    const example = ctx.vstack(0, &.{
        ctx.text("Click or right click the image to open a CommandBarFlyout"),
        image_with_context,
        ctx.text(if (pickedLabel(st)) |label| ctx.fmt("You clicked: {s}", .{label}) else ""),
    });

    const cards = a.alloc(View, 1) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src, "header"),
        .example = example,
        .source = sample_def.section(src, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    return model.pageAs(Msg, ctx, s, "CommandBarFlyout", "A mini-toolbar which displays a set of proactive commands, as well as a secondary menu of commands if desired.", cards, wrap);
}
