const std = @import("std");

const zw = @import("zig_winui_reactor");

const model = @import("../../model.zig");
const View = model.View;
const Theme = model.Theme;
pub const Props = @import("../../page_components.zig").Props;
const rich_inline = @import("../../rich_inline.zig");
const rtb = @import("../../SampleSupport/gallery_1to1_rich.zig");

pub const State = struct {
    send: *const fn (model.Msg) void,
};

pub const Msg = union(enum) {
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
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

const r_intro = [_]rich_inline.RunSpec{
    .{ .text = "The use of consistently sized spacing and gutters semantically groups an experience into separate components. These values map to our rounded corner logic and together help create a cohesive and usable layout." },
    .{ .text = "A best practice in design is to use a 4px grid. This means that any spacing or sizing should be a multiple of 4. This helps to create a consistent and harmonious layout and these values are easy to scale." },
    .{ .text = "\nBelow, you can find a few examples of common layout types with highlighted spacing values (in epx)." },
};
const p_intro = [_]rich_inline.ParagraphSpec{.{ .runs = &r_intro }};

const caption_style: model.Style = .{
    .apply_style = "CaptionTextBlockStyle",
    .foreground = .{ .theme = Theme.secondary_text },
};

const Row = struct { value: []const u8, width: f64, usage: []const u8, light: bool, first: bool = false };
const rows = [_]Row{
    .{ .value = "4epx", .width = 4, .usage = "Spacing used for compact sizing.", .light = true, .first = true },
    .{ .value = "8epx", .width = 8, .usage = "Spacing between UI controls, control + label.", .light = false },
    .{ .value = "12epx", .width = 12, .usage = "Spacing between control + header, surface and edge text, text sections.", .light = true },
    .{ .value = "16epx", .width = 16, .usage = "Padding used in list styles, cards.", .light = false },
    .{ .value = "24epx", .width = 24, .usage = "Spacing between content sections.", .light = true },
    .{ .value = "36epx", .width = 36, .usage = "Padding on pages.", .light = false },
    .{ .value = "48epx", .width = 48, .usage = "Spacing between page sections with title.", .light = true },
};

fn valueStyle() model.Style {
    return .{
        .margin = .{ 16, 0, 0, 0 },
        .v_align = .center,
    };
}

fn descriptionStyle() model.Style {
    return .{
        .apply_style = "CaptionTextBlockStyle",
        .text_wrapping = .wrap,
        .v_align = .center,
    };
}

fn rowCardStyle(r: Row) model.Style {
    return .{
        .background = if (r.light) .{ .theme = Theme.ref("CardBackgroundFillColorDefaultBrush") } else null,
        .corner_radius_ref = Theme.ref("ControlCornerRadius"),
        .min_height = 68,
        .h_align = .stretch,
        .margin = if (r.first) .{ 0, 24, 0, 0 } else null,
    };
}

fn ladderRow(ctx: anytype, r: Row) View {
    const visual = ctx.border(.{ .empty = {} }, .{}).styled(.{
        .width = r.width,
        .height = 20,
        .h_align = .left,
        .background = .{ .theme = Theme.accent },
        .corner_radius_ref = Theme.ref("ControlCornerRadius"),
        .v_align = .center,
    });
    return ctx.gridTemplate("*", "86px 136px *", &.{
        ctx.text(r.value).styled(valueStyle()).at(0, 0),
        visual.at(0, 1),
        ctx.text(r.usage).styled(descriptionStyle()).at(0, 2),
    }).styled(rowCardStyle(r));
}

fn designBoard(ctx: anytype, image_key: []const u8, title: []const u8, name: []const u8) View {
    var board = ctx.gridTemplate("auto auto", "*", &.{
        ctx.text(title).styled(.{
            .apply_style = "SubtitleTextBlockStyle",
            .h_align = .center,
        }).at(0, 0),
        ctx.image("").styled(.{
            .image_source_ref = Theme.ref(image_key),
            .automation_name = name,
        }).at(1, 0),
    });
    board.grid.row_spacing = 12;
    return board.styled(.{ .v_align = .top });
}

fn designBoards(ctx: anytype) View {
    const boards = ctx.hstack(36, &.{
        designBoard(ctx, "DesignCardsImage", "Page with cards layout", "Example of spacing in a page with cards layout"),
        designBoard(ctx, "DesignDialogImage", "Form layout", "Example of spacing in a form layout"),
    }).styled(.{ .margin = .{ 0, 0, 0, 16 }, .v_align = .top });
    return ctx.scrollView(boards, .{}).styled(.{ .margin = .{ 0, 24, 0, 0 } });
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    _ = st;
    const a = ctx.arena.allocator();
    const s = p.g;
    const header = ctx.gridTemplate("*", "206px *", &.{
        ctx.text("Value").styled(caption_style).at(0, 0),
        ctx.text("Usage").styled(caption_style).at(0, 1),
    }).styled(.{ .margin = .{ 16, 0, 0, 0 }, .h_align = .stretch });
    const list = a.alloc(View, rows.len + 1) catch return model.pageAs(Msg, ctx, s, "Spacing", "", &.{}, wrap);
    list[0] = header;
    for (rows, 0..) |r, i| list[i + 1] = ladderRow(ctx, r);
    const ladder = ctx.scrollViewer(ctx.vstack(0, list).styled(.{
        .padding = .{ 12, 24, 12, 12 },
    })).styled(.{
        .scroll_horizontal_bar = .auto,
        .scroll_vertical_bar = .hidden,
    });
    const table = ctx.gridTemplate("auto", "*", &.{ladder}).styled(.{
        .apply_style = "GalleryTileGridStyle",
        .margin = .{ 0, 36, 0, 0 },
        .h_align = .stretch,
    });
    return model.pageAs(Msg, ctx, s, "Spacing", "", &.{
        ctx.vstack(0, &.{ rtb.block(ctx, "spacing-intro", &p_intro, null), designBoards(ctx), table }),
    }, wrap);
}
