const std = @import("std");

const zw = @import("zig_winui_reactor");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;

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

const source_simple = @embedFile("FlipViewSimple.txt");

const source_bound = @embedFile("FlipViewBound.txt");

const source_vertical = @embedFile("FlipViewVertical.txt");

const image_names = [_][]const u8{ "Cliff", "Grapes", "Rainier", "Sunset", "Valley" };

const bound_titles = [_][]const u8{
    "Resources", "Style", "Binding", "Templates", "Custom & User Controls",
};

fn imageCell(app: *anyopaque, _: i32, name: []const u8, arena: std.mem.Allocator) anyerror!View {
    const s: *const model.State = @ptrCast(@alignCast(app));
    const lower = try std.ascii.allocLowerString(arena, name);
    const uri = try std.fmt.allocPrint(arena, "{s}SampleMedia/{s}.jpg", .{ s.assets_base, lower });
    return zw.ui.factories.image(uri).styled(.{ .automation_name = name });
}

fn boundCell(app: *anyopaque, _: i32, title: []const u8, arena: std.mem.Allocator) anyerror!View {
    const s: *const model.State = @ptrCast(@alignCast(app));
    const gp = zw.ui.factories;
    const icon = if (std.mem.eql(u8, title, "Custom & User Controls"))
        "CustomControls.png"
    else
        "CodeTagIcon.png";
    const uri = try std.fmt.allocPrint(arena, "{s}ControlImages/{s}", .{ s.assets_base, icon });
    const img = gp.image(uri).styled(.{
        .width = 36,
        .image_stretch = .uniform,
        .v_align = .center,
    });
    const text = gp.text(title).styled(.{
        .padding = .{ 12, 12, 12, 12 },
        .h_align = .center,
        .foreground = .{ .solid = 0xFF000000 },
        .apply_style = "TitleTextBlockStyle",
    }).named("Control2Text");
    const text_ptr = try arena.create(View);
    text_ptr.* = text;
    const kids_border = try arena.alloc(zw.ui.view.GeneratedChild, 1);
    kids_border[0] = .{ .slot = 0, .view = text_ptr };
    const border: View = .{ .generated = .{
        .descriptor = zw.ui.generated_controls.Desc.border,
        .children = kids_border,
    } };
    const border_styled = border.styled(.{
        .grid_row = 1,
        .height = 60,
        .background = .{ .solid = 0xA5FFFFFF },
    });
    const kids = try arena.alloc(View, 2);
    kids[0] = img;
    kids[1] = border_styled;
    return gp.gridTemplate("* auto", "*", kids);
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    _ = st;
    const a = ctx.arena.allocator();
    const s = p.g;

    const app: *anyopaque = @ptrCast(@constCast(s));
    const image_builder: zw.ui.view.CellBuilder = .{ .ctx = app, .build = imageCell };
    const bound_builder: zw.ui.view.CellBuilder = .{ .ctx = app, .build = boundCell };

    const flip_simple = ctx.flipView(.{ .items = &image_names, .item_template = image_builder }).styled(.{
        .height = 270,
        .max_width = 400,
        .localized_control_type = "list",
    });
    const flip_bound = ctx.flipView(.{ .items = &bound_titles, .item_template = bound_builder }).styled(.{
        .height = 180,
        .max_width = 400,
        .localized_control_type = "list",
        .border_brush = .{ .solid = 0xFF000000 },
        .border_thickness = .{ 1, 1, 1, 1 },
    });
    const flip_vertical = ctx.flipView(.{ .items = &image_names, .item_template = image_builder, .items_panel = "virtualizing_stack:v" }).styled(.{
        .height = 270,
        .max_width = 400,
        .localized_control_type = "list",
    });

    const cards = a.alloc(View, 3) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = "A simple FlipView with items declared inline.",
        .example = flip_simple,
        .source = source_simple,
        .source_open = s.source_open,
    }, wrap);
    cards[1] = ce.renderAs(Msg, ctx, .{
        .header = "A FlipView showing bound data with a data template.",
        .example = flip_bound,
        .source = source_bound,
        .source_open = s.source_open,
    }, wrap);
    cards[2] = ce.renderAs(Msg, ctx, .{
        .header = "Vertical FlipView",
        .example = flip_vertical,
        .source = source_vertical,
        .source_open = s.source_open,
    }, wrap);

    return model.pageAs(Msg, ctx, s, "FlipView", "The FlipView lets you flip through a collection of items, one at a time. It's great for displaying images from a gallery, pages of a magazine, or similar items.", cards, wrap);
}
