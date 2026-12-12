const std = @import("std");

const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;

pub const State = struct {
    send: *const fn (model.Msg) void,
    pips_index: i32 = 0,
    spp_orientation: i32 = 0,
    spp_prev_visibility: i32 = 0,
    spp_next_visibility: i32 = 0,
    spp_wrap_mode: i32 = 0,
};

pub const Msg = union(enum) {
    pips_index_changed: i32,
    spp_orientation_changed: i32,
    spp_prev_visibility_changed: i32,
    spp_next_visibility_changed: i32,
    spp_wrap_mode_changed: i32,
    scrolling_noop,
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
        .pips_index_changed => |v| {
            if (st.pips_index != v) st.pips_index = v;
        },
        .spp_orientation_changed => |v| st.spp_orientation = v,
        .spp_prev_visibility_changed => |v| st.spp_prev_visibility = v,
        .spp_next_visibility_changed => |v| st.spp_next_visibility = v,
        .spp_wrap_mode_changed => |v| st.spp_wrap_mode = v,
        .scrolling_noop => {},
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

const source1 = @embedFile("PipsPagerSource1.txt");
const source2 = @embedFile("PipsPagerSource2.txt");

const pictures = [_][]const u8{
    "LandscapeImage1.jpg", "LandscapeImage2.jpg", "LandscapeImage3.jpg", "LandscapeImage4.jpg",
    "LandscapeImage5.jpg", "LandscapeImage6.jpg", "LandscapeImage7.jpg", "LandscapeImage8.jpg",
};
const visibility_items = [_][]const u8{ "Visible", "VisibleOnPointerOver", "Collapsed" };

fn genVisibility(i: i32) model.gen_enums.PipsPagerButtonVisibility {
    return switch (i) {
        1 => .visible_on_pointer_over,
        2 => .collapsed,
        else => .visible,
    };
}

fn combo(ctx: anytype, header: []const u8, items: []const []const u8, key: []const u8, maker: anytype) View {
    return ctx.comboBoxWithPayload(items, ctx.selectionChanged(key, maker), .{ .header = header })
        .styled(.{ .selected_index = 0 });
}

fn pipsFromFlip(i: i32) Msg {
    return .{ .pips_index_changed = i };
}

fn pipsImageCell(_: *anyopaque, _: i32, uri: []const u8, arena: std.mem.Allocator) anyerror!View {
    return zw.ui.factories.image(try arena.dupe(u8, uri));
}

fn pipsFill(_: model.PayloadSink, sender: ?*anyopaque, _: ?*anyopaque) Msg {
    const idx = model.read.pipsPagerSelectedIndexOf(sender) orelse return .scrolling_noop;
    return .{ .pips_index_changed = idx };
}

fn orientationMsg(i: i32) Msg {
    return .{ .spp_orientation_changed = i };
}

fn prevVisibilityMsg(i: i32) Msg {
    return .{ .spp_prev_visibility_changed = i };
}

fn nextVisibilityMsg(i: i32) Msg {
    return .{ .spp_next_visibility_changed = i };
}

fn wrapModeMsg(i: i32) Msg {
    return .{ .spp_wrap_mode_changed = i };
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();

    const s = p.g;

    const cards = a.alloc(View, 2) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);

    var picture_uris: [pictures.len][]const u8 = undefined;
    for (pictures, 0..) |name, i| picture_uris[i] = ctx.fmt("{s}SampleMedia/{s}", .{ s.assets_base, name });
    const image_builder: zw.ui.view.CellBuilder = .{
        .ctx = @ptrCast(@constCast(s)),
        .build = pipsImageCell,
    };
    const flip = ctx.withEvents(
        ctx.flipView(.{
            .items = &picture_uris,
            .item_template = image_builder,
            .selected_index = st.pips_index,
        }).styled(.{
            .height = 270,
            .max_width = 400,
            .automation_control_type = .list,
            .localized_control_type = "list",
        }),
        &.{.{ .event = .selection_changed, .action = ctx.selectionChanged("pp-flip", pipsFromFlip).action }},
    );
    const pager1 = ctx.pipsPager(.{
        .number_of_pages = @intCast(pictures.len),
        .selected_page_index = st.pips_index,
        .on_selected_index_changed = ctx.payloadArgs("pp-pager1", pipsFill),
    }).styled(.{ .h_align = .center, .margin = .{ 0, 12, 0, 0 } });
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source1, "header"),
        .example = ctx.vstack(0, &.{ flip, pager1 }),
        .source = sample_def.section(source1, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    const orientation: model.gen_enums.Orientation = if (st.spp_orientation == 1) .vertical else .horizontal;
    const pager2 = ctx.pipsPager(.{
        .number_of_pages = 10,
        .orientation = orientation,
        .previous_button_visibility = genVisibility(st.spp_prev_visibility),
        .next_button_visibility = genVisibility(st.spp_next_visibility),
        .wrap_mode = if (st.spp_wrap_mode == 1) .wrap else .none,
    });
    const options = ctx.vstack(0, &.{
        combo(ctx, "Orientation", &.{ "Horizontal", "Vertical" }, "spp-orientation", orientationMsg),
        combo(ctx, "Previous Button Visibility", &visibility_items, "spp-prev", prevVisibilityMsg),
        combo(ctx, "Next Button Visibility", &visibility_items, "spp-next", nextVisibilityMsg),
        combo(ctx, "Wrap Mode", &.{ "None", "Wrap" }, "spp-wrap", wrapModeMsg),
    });
    cards[1] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source2, "header"),
        .example = pager2,
        .options = options,
        .source = sample_def.section(source2, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    return model.pageAs(Msg, ctx, s, "PipsPager", "A PipsPager allows the user to navigate through a paginated collection and is independent of the content shown. Use this control when the content in the layout is not explicitly ordered by relevancy or you desire a glyph-based representation of numbered pages. PipsPagers are commonly used in photo viewers, app lists, carousels, and when display space is limited.", cards, wrap);
}
