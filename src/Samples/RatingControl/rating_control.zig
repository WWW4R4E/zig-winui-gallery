const std = @import("std");

const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");
const ir = zw.ui.ir;

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;

pub const State = struct {
    send: *const fn (model.Msg) void,
    val: f64 = -1,
    placeholder: f64 = 2.5,
    clear: bool = false,
    readonly: bool = false,
    rated: bool = false,
};

pub const Msg = union(enum) {
    val_changed: f64,
    placeholder_changed: f64,
    clear_toggle,
    readonly_toggle,
    caption_changed,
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
        .val_changed => |v| st.val = v,
        .placeholder_changed => |v| st.placeholder = v,
        .clear_toggle => st.clear = !st.clear,
        .readonly_toggle => st.readonly = !st.readonly,
        .caption_changed => st.rated = true,
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

const source_simple = @embedFile("RatingControlSimple.txt");
const source_placeholder = @embedFile("RatingControlPlaceholder.txt");

fn captionChanged(_: model.PayloadSink, _: ?*anyopaque) Msg {
    return .caption_changed;
}
fn placeholderChanged(v: f64) Msg {
    return .{ .placeholder_changed = v };
}

fn ratingWithEvent(ctx: anytype, value: f64, caption: []const u8, clear: bool, readonly: bool) View {
    const props = [_]ir.GeneratedProp{
        .{ .slot = 6, .value = .{ .number = value } },
        .{ .slot = 2, .value = .{ .flag = @intFromBool(clear) } },
        .{ .slot = 3, .value = .{ .flag = @intFromBool(readonly) } },
        .{ .slot = 0, .value = .{ .text = caption } },
    };
    var v = ctx.generated(zw.ui.generated_controls.Desc.rating_control, &props);
    v = ctx.withEvents(v, &.{
        .{ .event = .rating_value_changed, .action = ctx.payload("rating1", captionChanged) },
    });
    return v;
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();

    const s = p.g;
    const caption: []const u8 = if (st.rated) "Your rating" else "312 ratings";
    const cards = a.alloc(View, 2) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);

    const rating = ratingWithEvent(ctx, st.val, caption, st.clear, st.readonly).styled(.{
        .h_align = .left,
    });
    const output = ctx.text(ctx.fmt("{d}", .{st.val})).styled(.{ .font_weight = 700 });
    const clear_check = ctx.checkBox("IsClearEnabled", .clear_toggle, .clear_toggle).styled(.{
        .is_checked = if (st.clear) .checked else .unchecked,
    });
    const hint = ctx.text("Swipe left or click again to clear your rating.").styled(.{
        .text_wrapping = .wrap_whole_words,
    });
    const readonly_check = ctx.checkBox("IsReadOnly", .readonly_toggle, .readonly_toggle).styled(.{
        .margin = .{ 0, 12, 0, 0 },
        .is_checked = if (st.readonly) .checked else .unchecked,
    });
    const options = ctx.vstack(0, &.{ clear_check, hint, readonly_check }).styled(.{ .width = 220 });
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_simple, "header"),
        .example = ctx.vstack(0, &.{rating}).styled(.{ .v_align = .top }),
        .output = output,
        .options = options,
        .source = sample_def.section(source_simple, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    const props = [_]ir.GeneratedProp{
        .{ .slot = 5, .value = .{ .number = st.placeholder } },
    };
    const ph = ctx.generated(zw.ui.generated_controls.Desc.rating_control, &props).styled(.{ .h_align = .left, .v_align = .top });
    const slider = ctx.sliderPayload(ctx.valueChanged("rating-ph", placeholderChanged)).styled(.{
        .minimum = 0,
        .maximum = 5,
        .value = st.placeholder,
        .step_frequency = 0.5,
        .small_change = 0.5,
        .header = "PlaceholderValue",
    });
    cards[1] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_placeholder, "header"),
        .example = ph,
        .options = ctx.vstack(0, &.{slider}).styled(.{ .width = 220 }),
        .source = sample_def.section(source_placeholder, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    return model.pageAs(Msg, ctx, s, "RatingControl", "Rate something 1 to 5 stars.", cards, wrap);
}
