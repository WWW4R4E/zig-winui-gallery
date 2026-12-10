const std = @import("std");

const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");
const NavItemSpec = zw.ui.view.NavItemSpec;

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;
const sample_pages = @import("../../SampleSupport/sample_pages.zig");
const support = @import("../../SampleSupport/selector_bar_support.zig");

pub const State = struct {
    send: *const fn (model.Msg) void,
    page_index: usize = 0,
    collection_index: usize = 0,
};

pub const Msg = union(enum) {
    page_changed: usize,
    collection_changed: usize,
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
        .page_changed => |i| st.page_index = i,
        .collection_changed => |i| st.collection_index = i,
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

const page_description = "SelectorBar is used to modify the content shown by allowing users to select and switch between a small, finite set of data.";

const basic_items = [_]NavItemSpec{
    .{ .header = "Recent", .key = "Recent", .icon = .{ .kind = .symbol, .value = "Clock" } },
    .{ .header = "Shared", .key = "Shared", .icon = .{ .kind = .symbol, .value = "Share" } },
    .{ .header = "Favorites", .key = "Favorites", .icon = .{ .kind = .symbol, .value = "Favorite" } },
};
const page_specs = [_]NavItemSpec{
    .{ .header = "Page1", .key = "Page1" },
    .{ .header = "Page2", .key = "Page2" },
    .{ .header = "Page3", .key = "Page3" },
    .{ .header = "Page4", .key = "Page4" },
    .{ .header = "Page5", .key = "Page5" },
};
const color_specs = [_]NavItemSpec{
    .{ .header = "Pink", .key = "Pink" },
    .{ .header = "Plum", .key = "Plum" },
    .{ .header = "PowderBlue", .key = "PowderBlue" },
};

const source_basic = @embedFile("SelectorBarBasic.txt");

const source_frame = @embedFile("SelectorBarFrame.txt");

const source_collections = @embedFile("SelectorBarCollections.txt");

const ScopedSamplePage = struct {
    index: usize,

    fn build(ctx: *zw.ui.component.ViewCtx(Msg), c: *ScopedSamplePage) View {
        return sample_pages.byIndex(@ptrCast(ctx), c.index);
    }
};

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const s = p.g;
    const basic_bar = ctx.selectorBarWithIcons(.{}, &basic_items);
    const card1 = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_basic, "header"),
        .example = basic_bar,
        .source = sample_def.section(source_basic, "xaml"),
    }, wrap);

    const page_bar = support.selectFirst(
        ctx,
        ctx.selectorBarWithIcons(
            .{ .on_change = ctx.payload("selectorbar-page", support.pageIndexMsg) },
            &page_specs,
        ),
        "selectorbar-page-ref",
        "selectorbar-page-fx",
    );
    var scoped_sample = ScopedSamplePage{ .index = st.page_index };

    const scoped_page = ctx.scopedAuto(ScopedSamplePage, ScopedSamplePage.build, &scoped_sample);
    const example2 = ctx.vstack(0, &.{ page_bar, scoped_page });
    const card2 = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_frame, "header"),
        .example = example2,
        .source = sample_def.section(source_frame, "xaml"),
    }, wrap);

    const color_bar = support.selectFirst(
        ctx,
        ctx.selectorBarWithIcons(
            .{ .on_change = ctx.payload("selectorbar-collection", support.collectionIndexMsg) },
            &color_specs,
        ),
        "selectorbar-collection-ref",
        "selectorbar-collection-fx",
    );
    const color_items: []const []const u8 = switch (st.collection_index) {
        0 => &support.pink_items,
        1 => &support.plum_items,
        else => &support.powder_items,
    };
    const items_view = ctx.itemsView(.{
        .items = color_items,
        .layout = "stack:h:0",
        .item_template = support.swatch_builder,
    });
    const example3 = ctx.vstack(0, &.{ color_bar, items_view });
    const card3 = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_collections, "header"),
        .example = example3,
        .source = sample_def.section(source_collections, "xaml"),
    }, wrap);

    return model.pageAs(Msg, ctx, s, "SelectorBar", page_description, &.{ card1, card2, card3 }, wrap);
}
