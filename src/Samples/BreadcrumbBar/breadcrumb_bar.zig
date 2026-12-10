const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;

const folders_string = [_][]const u8{
    "Home", "Documents", "Design", "Northwind", "Images", "Folder1", "Folder2", "Folder3",
};

const default_folders = [_][]const u8{ "Home", "Folder1", "Folder2", "Folder3" };

const source_1 = @embedFile("BreadcrumbBar1.txt");

const source_2 = @embedFile("BreadcrumbBar2.txt");

pub const State = struct {
    send: *const fn (model.Msg) void,
    count: usize = 4,
    announce: []const u8 = "",
};

pub const Msg = union(enum) {
    item_clicked: i32,
    reset,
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
        .item_clicked => |idx| {
            if (idx >= 0 and @as(usize, @intCast(idx)) < st.count) {
                st.count = @as(usize, @intCast(idx)) + 1;
            }
        },
        .reset => {
            st.count = 4;
            st.announce = "BreadcrumbBar sample reset successful.";
        },
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();

    const s = p.g;

    const bar1 = ctx.breadcrumbBar(.{ .items = &folders_string });
    const count = @min(st.count, default_folders.len);
    const bar2 = ctx.breadcrumbBar(.{
        .items = default_folders[0..count],
        .on_item_clicked = ctx.payloadArgs("breadcrumb2-click", struct {
            fn fill(_: model.PayloadSink, _: ?*anyopaque, args: ?*anyopaque) Msg {
                return .{ .item_clicked = model.read.breadcrumbItemClickedIndexOf(args) };
            }
        }.fill),
    });

    const reset_button = ctx.button("Reset sample", .reset);

    const announcement = ctx.text(st.announce).styled(.{
        .opacity = 0,
        .live_setting = .polite,
    });

    const cards = a.alloc(View, 2) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_1, "header"),
        .example = bar1,
        .source = sample_def.section(source_1, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    cards[1] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_2, "header"),
        .example = ctx.vstack(0, &.{ bar2, announcement }),
        .options = reset_button,
        .source = sample_def.section(source_2, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    return model.pageAs(Msg, ctx, s, "BreadcrumbBar", "The BreadcrumbBar control provides a common horizontal layout to display the trail of navigation taken to the current location. Resize to see the nodes crumble, starting at the root.", cards, wrap);
}
