const zw = @import("zig_winui_reactor");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const g = model.gen_enums;
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;
const sample_def = @import("../../sample_def.zig");

pub const State = struct {
    send: *const fn (model.Msg) void,
    ib1_open: bool = true,
    ib1_severity: i32 = 0,
    ib2_open: bool = true,
    ib2_msg_index: i32 = 1,
    ib2_action_index: i32 = 0,
    ib3_open: bool = true,
    ib3_icon_visible: bool = true,
    ib3_closable: bool = true,
};

pub const Msg = union(enum) {
    ib1_open_set: bool,
    ib1_severity_changed: i32,
    ib2_open_set: bool,
    ib2_msg_changed: i32,
    ib2_action_changed: i32,
    ib3_open_set: bool,
    ib3_icon_set: bool,
    ib3_closable_set: bool,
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
        .ib1_open_set => |v| st.ib1_open = v,
        .ib1_severity_changed => |v| st.ib1_severity = v,
        .ib2_open_set => |v| st.ib2_open = v,
        .ib2_msg_changed => |v| st.ib2_msg_index = v,
        .ib2_action_changed => |v| st.ib2_action_index = v,
        .ib3_open_set => |v| st.ib3_open = v,
        .ib3_icon_set => |v| st.ib3_icon_visible = v,
        .ib3_closable_set => |v| st.ib3_closable = v,
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

const essential = "Essential app message for your users to be informed of, acknowledge, or take action on.";
const long_msg = "A long essential app message for your users to be informed of, acknowledge, or take action on. Lorem ipsum dolor sit amet, consectetur adipiscing elit. Proin dapibus dolor vitae justo rutrum, ut lobortis nibh mattis. Aenean id elit commodo, semper felis nec.";
const short_msg = "A short essential app message.";

const severity_names = [_][]const u8{ "Informational", "Success", "Warning", "Error" };
const severities = [_]g.InfoBarSeverity{ .informational, .success, .warning, .@"error" };

const src1 = @embedFile("InfoBarSrc1.txt");
const src2 = @embedFile("InfoBarSrc2.txt");
const src3 = @embedFile("InfoBarSrc3.txt");

fn closeMsg(tag: anytype) *const fn (model.PayloadSink, ?*anyopaque) Msg {
    return struct {
        fn fill(_: model.PayloadSink, _: ?*anyopaque) Msg {
            return @unionInit(Msg, @tagName(tag), false);
        }
    }.fill;
}

fn checkedMsg(tag: anytype) *const fn (model.PayloadSink, ?*anyopaque) Msg {
    return struct {
        fn fill(_: model.PayloadSink, sender: ?*anyopaque) Msg {
            return @unionInit(Msg, @tagName(tag), model.read.isCheckedOf(sender) orelse false);
        }
    }.fill;
}

const ib1ClosePayload = closeMsg(.ib1_open_set);
const ib2ClosePayload = closeMsg(.ib2_open_set);
const ib3ClosePayload = closeMsg(.ib3_open_set);
const ib1OpenChecked = checkedMsg(.ib1_open_set);
const ib2OpenChecked = checkedMsg(.ib2_open_set);
const ib3OpenChecked = checkedMsg(.ib3_open_set);
const ib3IconChecked = checkedMsg(.ib3_icon_set);
const ib3ClosableChecked = checkedMsg(.ib3_closable_set);

fn severityChanged(i: i32) Msg {
    return .{ .ib1_severity_changed = i };
}

fn msgLenChanged(i: i32) Msg {
    return .{ .ib2_msg_changed = i };
}

fn actionChanged(i: i32) Msg {
    return .{ .ib2_action_changed = i };
}

fn checkBox(ctx: anytype, key: []const u8, label: []const u8, checked: bool, fill: *const fn (model.PayloadSink, ?*anyopaque) Msg) View {
    return ctx.checkBoxPayload(label, ctx.payloadClick(key, fill), ctx.payloadClick(key, fill)).styled(.{
        .is_checked = if (checked) .checked else .unchecked,
    });
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();

    const s = p.g;

    const ib1 = ctx.infoBarPayloadWith("Title", essential, .{
        .severity = severities[@intCast(st.ib1_severity)],
        .is_open = st.ib1_open,
        .on_closed = ctx.payloadClick("ib1-closed", ib1ClosePayload),
    });
    const opts1 = ctx.vstack(0, &.{
        checkBox(ctx, "ib1-open", "Is Open", st.ib1_open, ib1OpenChecked),
        ctx.comboBoxWithPayload(&severity_names, ctx.selectionChanged("ib1-severity", severityChanged), .{ .header = "Severity" })
            .styled(.{ .selected_index = st.ib1_severity, .h_align = .stretch }),
    }).styled(.{ .width = 150 });

    const action: ?View = switch (st.ib2_action_index) {
        1 => ctx.button("Action", null),
        2 => ctx.hyperlinkButton(ctx.text("Informational link"), .{ .uri = "http://www.microsoft.com/" }),
        else => null,
    };
    const ib2 = ctx.infoBarPayloadWith("Title", if (st.ib2_msg_index == 0) short_msg else long_msg, .{
        .is_open = st.ib2_open,
        .action_button = action,
        .on_closed = ctx.payloadClick("ib2-closed", ib2ClosePayload),
    });
    const opts2 = ctx.vstack(0, &.{
        checkBox(ctx, "ib2-open", "Is Open", st.ib2_open, ib2OpenChecked),
        ctx.comboBoxWithPayload(&.{ "Short", "Long" }, ctx.selectionChanged("ib2-msg", msgLenChanged), .{ .header = "Message Length" })
            .styled(.{ .selected_index = st.ib2_msg_index, .h_align = .stretch }),
        ctx.comboBoxWithPayload(&.{ "None", "Button", "Hyperlink" }, ctx.selectionChanged("ib2-action", actionChanged), .{ .header = "Action Button" })
            .styled(.{ .selected_index = st.ib2_action_index, .h_align = .stretch }),
    }).styled(.{ .width = 150 });

    const ib3 = ctx.infoBarPayloadWith("Title", essential, .{
        .is_open = st.ib3_open,
        .is_closable = st.ib3_closable,
        .is_icon_visible = st.ib3_icon_visible,
        .on_closed = ctx.payloadClick("ib3-closed", ib3ClosePayload),
    });
    const opts3 = ctx.vstack(0, &.{
        checkBox(ctx, "ib3-open", "Is Open", st.ib3_open, ib3OpenChecked),
        checkBox(ctx, "ib3-icon", "Is Icon Visible", st.ib3_icon_visible, ib3IconChecked),
        checkBox(ctx, "ib3-closable", "Is Closable", st.ib3_closable, ib3ClosableChecked),
    }).styled(.{ .width = 150 });

    const cards = a.alloc(View, 3) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = "A closable InfoBar with options to change its Severity.",
        .example = ib1,
        .options = opts1,
        .source = src1,
        .source_open = s.source_open,
    }, wrap);
    cards[1] = ce.renderAs(Msg, ctx, .{
        .header = "A closable InfoBar with a long or short message and various buttons",
        .example = ib2,
        .options = opts2,
        .source = src2,
        .source_open = s.source_open,
    }, wrap);
    cards[2] = ce.renderAs(Msg, ctx, .{
        .header = "A closable InfoBar with options to display the close button and icon",
        .example = ib3,
        .options = opts3,
        .source = src3,
        .source_open = s.source_open,
    }, wrap);
    return model.pageAs(Msg, ctx, s, "InfoBar", "Use an InfoBar control when a user should be informed of, acknowledge, or take action on a changed application state. By default the notification will remain in the content area until closed by the user but will not necessarily break user flow.", cards, wrap);
}
