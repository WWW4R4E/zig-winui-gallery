const std = @import("std");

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
    oneway: read.Text = .{},
    twoway: read.Text = .{},
    converter: read.Text = .{},
    listview_selected: i32 = -1,
    dp_selected_ticks: i64 = 0,
};

pub const Msg = union(enum) {
    oneway_changed: read.Text,
    twoway_changed: read.Text,
    converter_changed: read.Text,
    listview_selection: i32,
    dp_date_changed: i64,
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
        .oneway_changed => |t| st.oneway = t,
        .twoway_changed => |t| st.twoway = t,
        .converter_changed => |t| st.converter = t,
        .listview_selection => |i| st.listview_selected = i,
        .dp_date_changed => |ticks| st.dp_selected_ticks = ticks,
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

fn oneWayChanged(text: []const u8) Msg {
    return .{ .oneway_changed = read.Text.fromSlice(text) };
}
fn twoWayChanged(text: []const u8) Msg {
    return .{ .twoway_changed = read.Text.fromSlice(text) };
}
fn converterChanged(text: []const u8) Msg {
    return .{ .converter_changed = read.Text.fromSlice(text) };
}
fn listViewSelection(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .listview_selection = read.listViewSelectedIndexOf(sender) orelse -1 };
}
fn datePickerChanged(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .dp_date_changed = read.datePickerDateOf(sender) orelse 0 };
}

const page_title = "Binding";
const page_description = "Binding in WinUI 3 is a way to connect a property of a control to a source, such as another property, a data object, or a view model. It keeps the data synchronized between the source and the target control, enabling dynamic updates.";

const InlineCtx = struct { slot: *RefSlot, paragraphs: []const rich_inline.ParagraphSpec };

fn runIntroFill(raw: ?*anyopaque) ?*anyopaque {
    const ic: *InlineCtx = @ptrCast(@alignCast(raw.?));
    const obj = ic.slot.obj orelse return null;
    rich_inline.fillParagraphs(obj, ic.paragraphs);
    return null;
}

fn inlineRtb(ctx: anytype, key: []const u8, paragraphs: []const rich_inline.ParagraphSpec) View {
    const slot_key = std.fmt.allocPrint(ctx.arena.allocator(), "bind-rtb-slot-{s}", .{key}) catch key;
    const fx_key = std.fmt.allocPrint(ctx.arena.allocator(), "bind-rtb-fx-{s}", .{key}) catch key;
    const slot = ctx.useRef(?*RefSlot, slot_key, null);
    if (slot.value == null) slot.value = ctx.elementRef();
    const ic = ctx.useRef(InlineCtx, fx_key, .{ .slot = slot.value.?, .paragraphs = paragraphs });
    ic.value.slot = slot.value.?;
    ic.value.paragraphs = paragraphs;
    ctx.useEffect(fx_key, 0, @ptrCast(&ic.value), runIntroFill, null);
    return ctx.ref(ctx.richTextBlock(.{ .text_wrapping = .wrap }), slot.value.?);
}

const key_concepts = [_]rich_inline.ParagraphSpec{
    .{ .runs = &.{.{ .text = "Key concepts", .semi_bold = true }} },
    .{ .runs = &.{.{ .text = "• Target: The property of a control to which data is bound (e.g., Text, Background, Visibility)." }} },
    .{ .runs = &.{.{ .text = "• Source: The data being bound, such as a property in a class, another control, or a static resource." }} },
    .{ .runs = &.{.{ .text = "• Binding Modes:" }} },
    .{ .runs = &.{.{ .text = "    ◦ OneWay updates the target when the source changes." }} },
    .{ .runs = &.{.{ .text = "    ◦ TwoWay updates both the target and the source." }} },
    .{ .runs = &.{.{ .text = "    ◦ OneTime sets the target once and does not update afterward." }} },
};

const learn_more = [_]rich_inline.ParagraphSpec{
    .{ .runs = &.{
        .{ .text = "Learn more about the differences between" },
        .{ .text = "x:Bind", .font_family = "Consolas" },
        .{ .text = "and" },
        .{ .text = "Binding", .font_family = "Consolas" },
        .{ .text = "by visiting" },
        .{ .text = "Microsoft Learn", .link = .{ .uri = "https://learn.microsoft.com/windows/apps/develop/data-binding/data-binding-in-depth#xbind-and-binding-feature-comparison" } },
        .{ .text = "." },
    } },
};

const oneway_twoway_paras = [_]rich_inline.ParagraphSpec{
    .{ .runs = &.{
        .{ .text = "In " },
        .{ .text = "OneWay", .semi_bold = true },
        .{ .text = "binding mode, changes in the source (SourceTextBox) are reflected in the target, but not vice versa." },
    } },
    .{ .runs = &.{
        .{ .text = "In " },
        .{ .text = "TwoWay", .semi_bold = true },
        .{ .text = "binding mode, changes in either box update the other." },
    } },
};

const src_controls = @embedFile("BindingControls.txt");
const src_property = @embedFile("BindingProperty.txt");
const src_function = @embedFile("BindingFunction.txt");
const src_converter = @embedFile("BindingConverter.txt");
const src_viewmodel = @embedFile("BindingViewmodel.txt");
const src_targetnull = @embedFile("BindingTargetnull.txt");
const src_collection = @embedFile("BindingCollection.txt");

fn cardControls(ctx: anytype, st: *const State) View {
    const one_way = ctx.vstack(8, &.{
        ctx.text("OneWay binding").styled(.{ .font_weight = 600, .foreground = .{ .theme = Theme.primary_text } }),
        ctx.textBoxPayload(st.oneway.slice(), ctx.textChanged("bind-ow-src", oneWayChanged)).styled(.{
            .min_width = 380,
            .h_align = .left,
            .placeholder_text = "Enter text here",
        }),

        ctx.textBox(st.oneway.slice(), null).styled(.{
            .min_width = 380,
            .h_align = .left,
            .placeholder_text = "Mirrors above text",
        }),
    });
    const two_way = ctx.vstack(8, &.{
        ctx.text("TwoWay binding").styled(.{ .font_weight = 600, .foreground = .{ .theme = Theme.primary_text } }),
        ctx.textBoxPayload(st.twoway.slice(), ctx.textChanged("bind-tw-src", twoWayChanged)).styled(.{
            .min_width = 380,
            .h_align = .left,
            .placeholder_text = "Enter text here",
        }),
        ctx.textBoxPayload(st.twoway.slice(), ctx.textChanged("bind-tw-tgt", twoWayChanged)).styled(.{
            .min_width = 380,
            .h_align = .left,
            .placeholder_text = "Mirrors and edits above text",
        }),
    });
    var grid = ctx.gridTemplate("auto", "auto auto auto", &.{
        one_way,
        ctx.appBarSeparator(.{}).at(0, 1),
        two_way.at(0, 2),
    });
    grid.grid.column_spacing = 12;
    return ctx.vstack(12, &.{ grid, inlineRtb(ctx, "modes", &oneway_twoway_paras) });
}

fn cardFunction(ctx: anytype, st: *const State) View {
    const picker = ctx.datePicker(.{
        .header = "Select a date",
        .on_date_changed = .{ .key = "bind-date", .action = ctx.payload("bind-date", datePickerChanged) },
    });
    var date_buf: [64]u8 = undefined;
    const formatted = formatDate(&date_buf, st.dp_selected_ticks);
    return ctx.vstack(8, &.{ picker, ctx.text(formatted).styled(model.body_style) });
}

fn formatDate(buf: []u8, ticks: i64) []const u8 {
    if (ticks <= 0) return "No date selected";
    const unix_secs: i64 = @divFloor(ticks, 10_000_000) - 11_644_473_600;
    if (unix_secs < 0) return "No date selected";
    const es = std.time.epoch.EpochSeconds{ .secs = @intCast(unix_secs) };
    const epoch_day = es.getEpochDay();
    const yd = epoch_day.calculateYearDay();
    const md = yd.calculateMonthDay();

    const weekday: u8 = @intCast((epoch_day.day + 4) % 7);
    return std.fmt.bufPrint(buf, "Selected date is: {s}, {s} {d}, {d}", .{
        weekdayName(weekday),
        monthName(md.month.numeric()),
        @as(u32, md.day_index) + 1,
        yd.year,
    }) catch "No date selected";
}

fn weekdayName(w: u8) []const u8 {
    return switch (w) {
        0 => "Sunday",
        1 => "Monday",
        2 => "Tuesday",
        3 => "Wednesday",
        4 => "Thursday",
        5 => "Friday",
        6 => "Saturday",
        else => "Sunday",
    };
}

fn monthName(m: u4) []const u8 {
    return switch (m) {
        1 => "January",
        2 => "February",
        3 => "March",
        4 => "April",
        5 => "May",
        6 => "June",
        7 => "July",
        8 => "August",
        9 => "September",
        10 => "October",
        11 => "November",
        12 => "December",
        else => "January",
    };
}

fn mvvmInfoBar(ctx: anytype) View {
    return ctx.infoBarWith(
        "MVVM Toolkit",
        "The MVVM Toolkit, part of the .NET Community Toolkit, is designed to simplify the implementation of the Model-View-ViewModel (MVVM) pattern in applications. The toolkit includes a sample app to demonstrate its features and usage.",
        .{
            .is_closable = false,
            .action_button = ctx.hyperlinkButton(ctx.text("Go to the MVVM Toolkit repository"), .{
                .uri = "https://github.com/CommunityToolkit/MVVM-Samples",
            }),
        },
    ).styled(.{ .margin = .{ 0, 8, 0, 0 } });
}

const detail_rows = [_][]const u8{
    "Item 1|Jun 15, 2025 9:30 AM",
    "Item 2|Jul 22, 2025 2:15 PM",
    "Item 3|Aug 3, 2025 11:00 AM",
    "Item 4|Sep 10, 2025 4:45 PM",
};
const detail_title = [_][]const u8{ "Item 1", "Item 2", "Item 3", "Item 4" };
const detail_date = [_][]const u8{ "Jun 15, 2025 9:30 AM", "Jul 22, 2025 2:15 PM", "Aug 3, 2025 11:00 AM", "Sep 10, 2025 4:45 PM" };
const detail_text = [_][]const u8{
    "Lorem ipsum dolor sit amet, consectetur adipiscing elit. Integer id facilisis lectus. Cras nec convallis ante, quis pulvinar tellus.",
    "Quisque accumsan pretium ligula in faucibus. Mauris sollicitudin augue vitae lorem cursus condimentum quis ac mauris.",
    "Ut consequat magna luctus justo egestas vehicula. Integer pharetra risus libero, et posuere justo mattis et.",
    "Duis facilisis, quam ut laoreet commodo, elit ex aliquet massa, non varius tellus lectus et nunc.",
};

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();
    const s = p.g;

    const card1 = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_controls, "header"),
        .example = cardControls(ctx, st),
        .source = sample_def.section(src_controls, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    const card2 = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_property, "header"),
        .example = ctx.vstack(8, &.{
            ctx.text("Hello, WinUI 3!").styled(.{
                .font_size = 24,
                .h_align = .center,
                .v_align = .center,
                .foreground = .{ .theme = Theme.primary_text },
            }),
        }),
        .source = sample_def.section(src_property, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    const card3 = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_function, "header"),
        .example = cardFunction(ctx, st),
        .source = sample_def.section(src_function, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    const card4 = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_converter, "header"),
        .example = ctx.vstack(8, &.{
            ctx.text("Enter Text:").styled(.{ .foreground = .{ .theme = Theme.primary_text } }),
            ctx.textBoxPayload(st.converter.slice(), ctx.textChanged("bind-conv", converterChanged)).styled(.{ .width = 300 }),
            ctx.text("The input is not empty.").styled(.{
                .visibility = if (st.converter.slice().len != 0) .visible else .collapsed,
                .foreground = .{ .theme = Theme.primary_text },
            }),
        }),
        .source = sample_def.section(src_converter, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    const card5 = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_viewmodel, "header"),
        .example = ctx.vstack(8, &.{
            ctx.text("Title:").styled(.{ .font_weight = 600, .foreground = .{ .theme = Theme.primary_text } }),
            ctx.text("Welcome to WinUI 3").styled(.{ .font_size = 16, .foreground = .{ .theme = Theme.primary_text } }),
            ctx.text("Description:").styled(.{ .font_weight = 600, .foreground = .{ .theme = Theme.primary_text } }),
            ctx.text("This is an example of binding to a view model.").styled(.{ .font_size = 16, .foreground = .{ .theme = Theme.primary_text } }),
        }),
        .source = sample_def.section(src_viewmodel, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    const infobar = mvvmInfoBar(ctx);

    const bind_null: []const u8 = "";
    const card6 = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_targetnull, "header"),
        .example = ctx.vstack(8, &.{
            ctx.text(if (bind_null.len == 0) "Anonymous User" else bind_null).styled(model.body_style),
        }),
        .source = sample_def.section(src_targetnull, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    const list = ctx.listViewTwoLine(
        &detail_rows,
        1,
        ctx.payload("bind-list", listViewSelection),
    ).styled(.{
        .width = 200,
        .border_brush = .{ .theme = Theme.ref("CardStrokeColorDefaultBrush") },
        .border_thickness = .{ 1, 1, 1, 1 },
        .corner_radius = .{ 4, 4, 4, 4 },
    });
    const idx = st.listview_selected;
    const sel: usize = if (idx >= 0 and idx < detail_title.len) @intCast(idx) else 0;
    const detail = ctx.vstack(8, &.{
        ctx.text(detail_title[sel]).styled(.{ .font_size = 20, .font_weight = 600, .foreground = .{ .theme = Theme.primary_text } }),
        ctx.text(detail_date[sel]).styled(.{ .foreground = .{ .theme = Theme.secondary_text }, .apply_style = "CaptionTextBlockStyle" }),
        ctx.text(detail_text[sel]).styled(.{ .text_wrapping = .wrap, .foreground = .{ .theme = Theme.primary_text } }),
    });
    var master = ctx.gridTemplate("auto", "200 *", &.{
        list.at(0, 0),
        detail.styled(.{ .padding = .{ 16, 16, 16, 16 } }).at(0, 1),
    });
    master.grid.column_spacing = 16;
    const card7 = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src_collection, "header"),
        .example = master.styled(.{ .min_height = 250 }),
        .source = sample_def.section(src_collection, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    const body = a.alloc(View, 9) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    body[0] = ctx.vstack(12, &.{
        inlineRtb(ctx, "concepts", &key_concepts),
        inlineRtb(ctx, "learn", &learn_more),
    }).styled(.{ .margin = .{ 0, 12, 0, 0 } });
    body[1] = card1;
    body[2] = card2;
    body[3] = card3;
    body[4] = card4;
    body[5] = card5;
    body[6] = infobar;
    body[7] = card6;
    body[8] = card7;

    return model.pageAs(Msg, ctx, s, page_title, page_description, body, wrap);
}
