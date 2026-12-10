const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;

const profile_picture_uri =
    "https://learn.microsoft.com/windows/uwp/contacts-and-calendar/images/shoulder-tap-static-payload.png";

pub const State = struct {
    send: *const fn (model.Msg) void,
    look: i32 = 0,
};

pub const Msg = union(enum) {
    look_changed: i32,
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
        .look_changed => |v| st.look = v,
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

const looks = [_][]const u8{ "Profile Image", "Display Name", "Initials" };

const src = @embedFile("PersonPictureSrc.txt");

fn lookChanged(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .look_changed = model.read.radioButtonsSelectedIndexOf(sender) orelse 0 };
}

fn personPicture(st: *const State, ctx: anytype) View {
    const idx: usize = @intCast(@max(st.look, 0));
    return switch (@min(idx, looks.len - 1)) {
        0 => ctx.personPicture(.{ .key = "pp-image", .profile_picture = profile_picture_uri }),
        1 => ctx.personPicture(.{ .key = "pp-name", .display_name = "Jane Doe" }),
        else => ctx.personPicture(.{ .key = "pp-initials", .initials = "SB" }),
    }.styled(.{ .height = 300, .v_align = .top });
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();
    const s = p.g;

    const selector = ctx.radioButtons(.{
        .items = &looks,
        .selected_index = st.look,
        .max_columns = 1,
        .header = "Profile type",
        .on_change = ctx.payload("person-look", lookChanged),
    });

    const cards = a.alloc(View, 1) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src, "header"),
        .example = personPicture(st, ctx),
        .options = selector,
        .source = sample_def.section(src, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    return model.pageAs(Msg, ctx, s, "PersonPicture", "Displays the picture of a person/contact.", cards, wrap);
}
