const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");
const RefSlot = zw.ui.ir.RefSlot;

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
const Theme = model.Theme;
const read = model.read;
pub const Props = @import("../../page_components.zig").Props;
const rich_inline = @import("../../rich_inline.zig");

pub const State = struct {
    send: *const fn (model.Msg) void,
    mode: i32 = 0,
    first_name: read.Text = .{},
    last_name: read.Text = .{},
    password: read.Text = .{},
    confirm: read.Text = .{},
};

pub const Msg = union(enum) {
    mode_changed: i32,
    first_name_changed: read.Text,
    last_name_changed: read.Text,
    password_changed: read.Text,
    confirm_changed: read.Text,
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
        .mode_changed => |v| st.mode = v,
        .first_name_changed => |v| st.first_name = v,
        .last_name_changed => |v| st.last_name = v,
        .password_changed => |v| st.password = v,
        .confirm_changed => |v| st.confirm = v,
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

const intro_paras = [_]rich_inline.ParagraphSpec{
    .{ .runs = &.{.{ .text = "Controls that support compact styling:", .semi_bold = true }} },
    .{ .runs = &.{.{ .text = "• ListView" }} },
    .{ .runs = &.{.{ .text = "• TextBox" }} },
    .{ .runs = &.{.{ .text = "• PasswordBox" }} },
    .{ .runs = &.{.{ .text = "• AutoSuggestBox" }} },
    .{ .runs = &.{.{ .text = "• ComboBox" }} },
    .{ .runs = &.{.{ .text = "• DatePicker" }} },
    .{ .runs = &.{.{ .text = "• TimePicker" }} },
    .{ .runs = &.{.{ .text = "• TreeView" }} },
    .{ .runs = &.{.{ .text = "• NavigationView" }} },
    .{ .runs = &.{.{ .text = "• MenuBar" }} },
};

const src = @embedFile("CompactSizingSrc.txt");

const IntroCtx = struct {
    slot: *RefSlot,
    paragraphs: []const rich_inline.ParagraphSpec,
};

fn introFingerprint(paragraphs: []const rich_inline.ParagraphSpec) u64 {
    var h: u64 = 14695981039346656037;
    for (paragraphs) |p| {
        for (p.runs) |r| {
            for (r.text) |c| {
                h ^= c;
                h *%= 1099511628211;
            }
            if (r.image) |img| {
                for (img.uri) |c| {
                    h ^= c;
                    h *%= 1099511628211;
                }
            }
        }
    }
    return h;
}

fn runIntro(raw: ?*anyopaque) ?*anyopaque {
    const ic: *IntroCtx = @ptrCast(@alignCast(raw.?));
    const obj = ic.slot.obj orelse return null;
    rich_inline.fillParagraphs(obj, ic.paragraphs);
    return null;
}

fn introBlock(ctx: anytype) View {
    const key = "compact-intro";
    const slot = ctx.useRef(?*RefSlot, key, null);
    if (slot.value == null) slot.value = ctx.elementRef();
    const fx_key = key ++ "-fx";
    const ic = ctx.useRef(IntroCtx, fx_key, .{ .slot = slot.value.?, .paragraphs = &intro_paras });
    ic.value.slot = slot.value.?;
    ic.value.paragraphs = &intro_paras;
    ctx.useEffect(fx_key, introFingerprint(&intro_paras), @ptrCast(&ic.value), runIntro, null);
    return ctx.ref(ctx.richTextBlock(.{ .font_size = null, .text_wrapping = .wrap }), slot.value.?);
}

fn textField(
    ctx: anytype,
    comptime maker: *const fn ([]const u8) Msg,
    key: []const u8,
    header: []const u8,
    value: []const u8,
) View {
    return ctx.textBoxConfig(.{
        .key = key,
        .text = value,
        .header = header,
        .on_text_changed = ctx.textChanged(key, maker),
    });
}

fn firstNameMsg(text: []const u8) Msg {
    return .{ .first_name_changed = read.Text.fromSlice(text) };
}

fn lastNameMsg(text: []const u8) Msg {
    return .{ .last_name_changed = read.Text.fromSlice(text) };
}

fn sizingChanged(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .mode_changed = model.read.radioButtonsSelectedIndexOf(sender) orelse 0 };
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();

    const s = p.g;
    const compact = st.mode == 1;

    const spacing: f64 = if (compact) 8 else 16;

    const intro = introBlock(ctx)
        .styled(.{ .margin = .{ 0, 8, 0, 0 } });

    const form = ctx.vstack(spacing, &.{
        ctx.text(if (compact) "Compact Size" else "Standard Size").styled(.{
            .font_size = 18,
            .foreground = .{ .theme = Theme.primary_text },
            .h_align = .left,
        }),
        textField(ctx, firstNameMsg, "cs-first", "First Name:", st.first_name.slice()),
        textField(ctx, lastNameMsg, "cs-last", "Last Name:", st.last_name.slice()),
        ctx.passwordBox(.{
            .header = "Password:",
            .password = st.password.slice(),
        }),
        ctx.passwordBox(.{
            .header = "Confirm Password:",
            .password = st.confirm.slice(),
        }),
        ctx.datePicker(.{ .header = "Pick a date" }).styled(.{ .h_align = .left }),
    });

    const opts = ctx.radioButtons(.{
        .items = &.{ "Standard", "Compact" },
        .selected_index = st.mode,
        .max_columns = null,
        .header = "Fluent Standard and Compact Sizing",
        .on_change = ctx.payload("cs-sizing", sizingChanged),
    }).styled(.{ .h_align = .left });

    const card = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src, "header"),
        .example = form,
        .options = opts,
        .source = sample_def.section(src, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    const cards = a.alloc(View, 2) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = intro;
    cards[1] = card;
    return model.pageAs(Msg, ctx, s, "Compact Sizing", "Enables the creation of compact, smaller apps by adding a style resource at the app, page or control level.", cards, wrap);
}
