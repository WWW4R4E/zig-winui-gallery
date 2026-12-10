const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;

const src_indet = @embedFile("ProgressRingIndet.txt");

const src_det = @embedFile("ProgressRingDet.txt");

const bg_items = [_][]const u8{ "Transparent", "LightGray" };

fn ringBg(index: i32) model.Style {
    return .{ .background = if (index == 1) .{ .solid = 0xFFD3D3D3 } else .{ .solid = 0x00000000 } };
}

pub const State = struct {
    send: *const fn (model.Msg) void,
    pr_active: bool = true,
    pr_bg1_index: i32 = -1,
    pr_bg2_index: i32 = -1,
};

pub const Msg = union(enum) {
    pr_active_toggled: bool,
    pr_bg1_changed: i32,
    pr_bg2_changed: i32,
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
        .pr_active_toggled => |v| st.pr_active = v,
        .pr_bg1_changed => |v| st.pr_bg1_index = v,
        .pr_bg2_changed => |v| st.pr_bg2_index = v,
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

fn prActiveToggled(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .pr_active_toggled = model.read.isOnOf(sender) orelse false };
}

fn bg1Changed(v: i32) Msg {
    return .{ .pr_bg1_changed = v };
}

fn bg2Changed(v: i32) Msg {
    return .{ .pr_bg2_changed = v };
}

fn nbProgress(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return wrap(.{ .slid = zw.ui.read.numberBoxValueOf(sender) });
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const s = p.g;
    const a = ctx.arena.allocator();

    var indet_ring_style = ringBg(st.pr_bg1_index);
    indet_ring_style.width = 60;
    indet_ring_style.height = 60;
    indet_ring_style.margin = .{ 10, 10, 0, 0 };
    indet_ring_style.v_align = .top;
    indet_ring_style.is_active = st.pr_active;
    indet_ring_style.automation_name = "Progress image";
    const indet = ctx.progressRing(.{}).styled(indet_ring_style);
    const indet_options = ctx.vstack(0, &.{
        ctx.toggleSwitchWithPayload(ctx.payloadClick("pr-active", prActiveToggled), .{
            .header = "Progress Options",
            .on_content = "Working",
            .off_content = "Do work",
        }).styled(.{ .is_on = st.pr_active, .automation_name = "Progress Options" }),
        ctx.comboBoxWithPayload(&bg_items, ctx.selectionChanged("pr-bg1", bg1Changed), .{
            .header = "Background color",
            .placeholder_text = "Pick a color",
        }).styled(.{ .width = 200, .selected_index = st.pr_bg1_index }),
    });

    var det_ring_style = ringBg(st.pr_bg2_index);
    det_ring_style.width = 60;
    det_ring_style.height = 60;
    det_ring_style.margin = .{ 0, 0, 60, 0 };
    det_ring_style.is_indeterminate = false;
    det_ring_style.value = s.progress;
    det_ring_style.minimum = 0;
    det_ring_style.maximum = 100;
    det_ring_style.automation_name = "Progress image";
    const det_row = ctx.hstack(0, &.{
        ctx.progressRing(.{}).styled(det_ring_style),
        ctx.numberBox(.{
            .value = s.progress,
            .minimum = 0,
            .maximum = 100,
            .spin_button_placement = .@"inline",
            .header = "Progress",
            .on_value_changed = ctx.payloadClick("pr-nb", nbProgress),
        }).styled(.{
            .min_width = 120,
            .v_align = .center,
            .automation_name = "Progress amount",
        }),
    });
    const det_options = ctx.comboBoxWithPayload(&bg_items, ctx.selectionChanged("pr-bg2", bg2Changed), .{
        .header = "Background color",
        .placeholder_text = "Pick a color",
    }).styled(.{ .width = 200, .selected_index = st.pr_bg2_index });

    const cards = a.alloc(View, 2) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_indet, "header"),
        .example = indet,
        .options = indet_options,
        .source = sample_def.section(src_indet, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[1] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_det, "header"),
        .example = det_row,
        .options = det_options,
        .source = sample_def.section(src_det, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    return model.pageAs(Msg, ctx, s, "ProgressRing", "The ProgressRing has two different visual representations:\nIndeterminate - shows that a task is ongoing, but blocks user interaction.\nDeterminate - shows how much progress has been made on a known amount of work.", cards, wrap);
}
