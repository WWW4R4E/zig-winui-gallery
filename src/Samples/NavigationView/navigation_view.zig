const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");
const NavItemSpec = zw.ui.view.NavItemSpec;
const NavIconSpec = zw.ui.ir.NavIconSpec;
const Symbol = zw.generated.Symbol;

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const gen_controls = model.gen_enums;
const View = model.View;
const NavItem = View.NavItem;
const Read = model.read;
const PaneMode = gen_controls.NavigationViewPaneDisplayMode;
const BackVisible = gen_controls.NavigationViewBackButtonVisible;
const FollowsFocus = gen_controls.NavigationViewSelectionFollowsFocus;
pub const Props = @import("../../page_components.zig").Props;
const sample_pages = @import("../../SampleSupport/sample_pages.zig");

pub const State = struct {
    send: *const fn (model.Msg) void,
    tags: [8]Read.Text = .{ .{}, .{}, .{}, .{}, .{}, .{}, .{}, .{} },
    settings: [8]bool = .{ false, false, false, false, false, false, false, false },
    pane6: i32 = 0,
    pane7: i32 = 0,
    pane8: i32 = 0,
    v8_settings: bool = true,
    back_visible: bool = true,
    back_enabled: bool = false,
    asb: bool = true,
    header: Read.Text = Read.Text.fromSlice("Header"),
    always_header: bool = true,
    pane_title: Read.Text = Read.Text.fromSlice("Pane Title"),
    pane_custom: bool = false,
    pane_footer: bool = false,
    sff: bool = false,
    suppress: bool = false,
};

pub const Msg = union(enum) {
    selection_changed: struct { which: u8, settings: bool, tag: Read.Text },
    pane6_changed: i32,
    pane7_changed: i32,
    pane8_changed: i32,
    text: struct { key: u8, value: Read.Text },
    toggle: struct { key: u8, value: bool },
    root: model.Msg,
};

fn wrap(m: model.Msg) Msg {
    return .{ .root = m };
}

pub fn create(p: Props, _: *anyopaque) !State {
    return .{ .send = p.send, .v8_settings = p.g.nv_settings_visible };
}

pub fn update(st: *State, m: Msg, _: *anyopaque) void {
    switch (m) {
        .selection_changed => |v| {
            if (v.which < st.tags.len) {
                st.tags[v.which] = v.tag;
                st.settings[v.which] = v.settings;
            }
            if (!v.settings and v.tag.slice().len != 0) {
                const t = v.tag.slice();
                const d = t[t.len - 1];
                const headers = [_][]const u8{
                    "",              "Sample Page 1", "Sample Page 2", "Sample Page 3",
                    "Sample Page 4", "Sample Page 5", "Sample Page 6", "Sample Page 7",
                    "Sample Page 8", "Sample Page 9",
                };
                if (d >= '1' and d <= '9')
                    st.header = Read.Text.fromSlice(headers[d - '0']);
            }
        },
        .pane6_changed => |v| st.pane6 = v,
        .pane7_changed => |v| st.pane7 = v,
        .pane8_changed => |v| st.pane8 = v,
        .text => |v| switch (v.key) {
            0 => st.header = v.value,
            1 => st.pane_title = v.value,
            else => {},
        },
        .toggle => |v| switch (v.key) {
            0 => {
                st.v8_settings = v.value;
                st.send(.{ .nv_settings_visible = v.value });
            },
            1 => st.back_visible = v.value,
            2 => st.back_enabled = v.value,
            3 => st.asb = v.value,
            4 => st.always_header = v.value,
            5 => st.pane_custom = v.value,
            6 => st.pane_footer = v.value,
            7 => st.sff = v.value,
            8 => st.suppress = v.value,
            else => {},
        },
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

fn NvSelectionMaker(comptime which: u8) type {
    return struct {
        pub fn make(snap: Read.NavSelectionSnapshot) Msg {
            return .{ .selection_changed = .{
                .which = which,
                .settings = snap.is_settings_selected,
                .tag = snap.selected_tag,
            } };
        }
    };
}

fn nvPane6Msg(i: i32) Msg {
    return .{ .pane6_changed = i };
}

fn nvPane7Msg(i: i32) Msg {
    return .{ .pane7_changed = i };
}

fn nvPane8Msg(i: i32) Msg {
    return .{ .pane8_changed = i };
}

fn nv8HeaderText(text: []const u8) Msg {
    return .{ .text = .{ .key = 0, .value = Read.Text.fromSlice(text) } };
}

fn nv8PaneTitleText(text: []const u8) Msg {
    return .{ .text = .{ .key = 1, .value = Read.Text.fromSlice(text) } };
}

fn nv8ToggleMsg(comptime key: u8, comptime value: bool) Msg {
    return .{ .toggle = .{ .key = key, .value = value } };
}

const src1 = @embedFile("NavigationViewSrc1.txt");

const src2 = @embedFile("NavigationViewSrc2.txt");

const src3 = @embedFile("NavigationViewSrc3.txt");

const src4 = @embedFile("NavigationViewSrc4.txt");

const src5 = @embedFile("NavigationViewSrc5.txt");

const src6 = @embedFile("NavigationViewSrc6.txt");

const src7 = @embedFile("NavigationViewSrc7.txt");

const src8 = @embedFile("NavigationViewSrc8.txt");

const items5 = [_]NavItem{
    .{ .label = "Menu Item1", .tag = "SamplePage1", .icon = Symbol.Play },
    .{ .label = "Menu Item2", .tag = "SamplePage2", .icon = Symbol.Save },
    .{ .label = "Menu Item3", .tag = "SamplePage3", .icon = Symbol.Refresh },
    .{ .label = "Menu Item4", .tag = "SamplePage4", .icon = Symbol.Download },
};
const items6 = [_]NavItem{
    .{ .label = "Menu Item1", .tag = "SamplePage1" },
    .{ .label = "Menu Item2", .tag = "SamplePage2" },
    .{ .label = "Menu Item3", .tag = "SamplePage3" },
    .{ .label = "Menu Item4", .tag = "SamplePage3" },
};
const items2 = [_]NavItem{
    .{ .label = "Menu Item1", .tag = "SamplePage1" },
    .{ .label = "Menu Item2", .tag = "SamplePage2" },
    .{ .label = "Menu Item3", .tag = "SamplePage3" },
    .{ .label = "Menu Item4", .tag = "SamplePage4" },
};
const items7 = [_]NavItem{
    .{ .label = "Item1", .tag = "SamplePage1" },
    .{ .label = "Item2", .tag = "SamplePage2" },
    .{ .label = "Item3", .tag = "SamplePage3" },
    .{ .label = "Item4", .tag = "SamplePage4" },
};

const items4 = [_]NavItem{
    .{ .label = "Category 1", .tag = "Category 1", .icon = Symbol.Home, .tooltip = "This is category 1" },
    .{ .label = "Category 2", .tag = "Category 2", .icon = Symbol.Keyboard, .tooltip = "This is category 2" },
    .{ .label = "", .tag = "", .separator = true },
    .{ .label = "More categories", .tag = "More categories", .is_header = true },
    .{ .label = "Category 3", .tag = "Category 3", .icon = Symbol.Library, .tooltip = "This is category 3" },
    .{ .label = "Category 4", .tag = "Category 4", .icon = Symbol.Mail, .tooltip = "This is category 4" },
};
const items9 = [_]NavItem{
    .{ .label = "Browse", .tag = "SamplePage1", .icon = Symbol.Library },
    .{ .label = "Track an Order", .tag = "SamplePage2", .icon = Symbol.Map },
    .{ .label = "Order History", .tag = "SamplePage3", .icon = Symbol.Tag },
};
const footer9 = [_]NavItem{
    .{ .label = "Account", .tag = "SamplePage4", .icon = Symbol.Contact },
    .{ .label = "Your Cart", .tag = "SamplePage5", .icon = Symbol.Shop },
    .{ .label = "Help", .tag = "SamplePage5", .icon = Symbol.Help },
};
const items8 = [_]NavItem{
    .{ .label = "Home", .tag = "SamplePage1", .icon = Symbol.Home, .tooltip = "Home" },
    .{
        .label = "Account",
        .tag = "SamplePage2",
        .icon = Symbol.Contact,
        .tooltip = "Account",
        .children = &.{
            .{ .label = "Mail", .tag = "SamplePage3", .icon = Symbol.Mail, .tooltip = "Mail" },
            .{ .label = "Calendar", .tag = "SamplePage4", .icon = Symbol.Calendar, .tooltip = "Calendar" },
        },
    },
    .{
        .label = "Document options",
        .tag = "",
        .icon = Symbol.Page2,
        .tooltip = "Document options",
        .selects_on_invoked = false,
        .children = &.{
            .{ .label = "Create new", .tag = "SamplePage5", .icon = Symbol.NewFolder, .tooltip = "Create new" },
            .{ .label = "Upload file", .tag = "SamplePage6", .icon = Symbol.OpenLocal, .tooltip = "Upload file" },
        },
    },
};
fn symbolIcon(name: []const u8) NavIconSpec {
    return .{ .kind = .symbol, .value = name };
}

const api_specs = [_]NavItemSpec{
    .{ .header = "Menu Item1", .key = "api-1", .tag = "SamplePage1", .icon = symbolIcon("Play") },
    .{ .header = "Actions", .key = "api-actions", .tag = "", .is_header = true },
    .{ .header = "Menu Item2", .key = "api-2", .tag = "SamplePage2", .icon = symbolIcon("Save"), .selects_on_invoked = true },
    .{ .header = "Menu Item3", .key = "api-3", .tag = "SamplePage3", .icon = symbolIcon("Refresh") },
};

const FrameStandInCtx = struct {
    tag: []const u8,
    settings: bool,

    fn build(ctx: *zw.ui.component.ViewCtx(Msg), c: *FrameStandInCtx) View {
        return sample_pages.byTag(@ptrCast(ctx), c.tag, c.settings);
    }
};

fn frameStandIn(ctx: anytype, tag: []const u8, settings: bool) View {
    var c = FrameStandInCtx{ .tag = tag, .settings = settings };
    return ctx.scopedAuto(FrameStandInCtx, FrameStandInCtx.build, &c);
}

fn selectedHeader(ctx: anytype, base: []const u8, tag: []const u8, settings: bool) View {
    const text = if (!settings and tag.len != 0)
        ctx.fmt("Sample Page {c}", .{tag[tag.len - 1]})
    else
        base;
    return ctx.text(text);
}

fn radioChanged(comptime mk_msg: *const fn (i32) Msg) *const fn (model.PayloadSink, ?*anyopaque) Msg {
    return struct {
        fn make(_: model.PayloadSink, sender: ?*anyopaque) Msg {
            return mk_msg(Read.radioButtonsSelectedIndexOf(sender) orelse 0);
        }
    }.make;
}

fn radioGroup(ctx: anytype, key: []const u8, label: ?[]const u8, items: []const []const u8, selected: i32, payload: anytype) View {
    return ctx.radioButtons(.{
        .items = items,
        .selected_index = selected,
        .max_columns = null,
        .header = label,
        .on_change = ctx.payload(key, payload),
    }).styled(.{ .h_align = .left });
}

fn check(ctx: anytype, key: []const u8, label: []const u8, on: bool, msg_on: Msg, msg_off: Msg) View {
    _ = key;
    return ctx.checkBox(
        label,
        msg_on,
        msg_off,
    ).styled(.{
        .is_checked = if (on) .checked else .unchecked,
    });
}

fn labelledText(ctx: anytype, text: []const u8) View {
    return ctx.text(text).styled(.{ .margin = .{ 0, 12, 0, 0 } });
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const s = p.g;

    const pane6: PaneMode = if (st.pane6 == 0) .left else .top;
    const pane7: PaneMode = switch (st.pane7) {
        1 => .top,
        2 => .left_compact,
        else => .left,
    };
    const pane8: PaneMode = if (st.pane8 == 0) .left else .top;

    const ex1 = ctx.navigationView("nv-sample5", .{
        .items = &items5,
        .selected = 0,
        .header = selectedHeader(ctx, "This is Header Text", st.tags[0].slice(), st.settings[0]),
        .is_tab_stop = false,
        .pane_display_mode = .auto,
        .content = frameStandIn(ctx, st.tags[0].slice(), st.settings[0]),
        .on_selection_changed = ctx.navSelectionChanged("nv5-sel", NvSelectionMaker(0).make),
    }).styled(.{ .height = 460 });

    const ex2 = ctx.navigationView("nv-sample6", .{
        .items = &items6,
        .selected = 0,
        .header = ctx.text("This is Header Text"),
        .is_tab_stop = false,
        .pane_display_mode = .top,
        .content = frameStandIn(ctx, st.tags[1].slice(), st.settings[1]),
        .on_selection_changed = ctx.navSelectionChanged("nv6-sel", NvSelectionMaker(1).make),
    }).styled(.{ .height = 460 });

    const ex3 = ctx.navigationView("nv-sample2", .{
        .items = &items2,
        .selected = 0,
        .is_tab_stop = false,
        .pane_display_mode = if (s.window_width >= 641) .top else .auto,
        .content = frameStandIn(ctx, st.tags[2].slice(), st.settings[2]),
        .on_selection_changed = ctx.navSelectionChanged("nv2-sel", NvSelectionMaker(2).make),
    }).styled(.{ .height = 460 });

    const ex4 = ctx.navigationView("nv-sample7", .{
        .items = &items7,
        .selected = 0,
        .is_back_button_visible = .collapsed,
        .is_tab_stop = false,
        .pane_display_mode = .top,
        .selection_follows_focus = .enabled,
        .content = frameStandIn(ctx, st.tags[3].slice(), st.settings[3]),
        .on_selection_changed = ctx.navSelectionChanged("nv7-sel", NvSelectionMaker(3).make),
    }).styled(.{ .height = 460 });

    const ex5 = ctx.navigationView("nv-sample4", .{
        .items = &items4,
        .selected = 0,

        .is_tab_stop = false,

        .content = frameStandIn(ctx, "SamplePage1", st.settings[4]),
        .on_selection_changed = ctx.navSelectionChanged("nv4-sel", NvSelectionMaker(4).make),
    }).styled(.{ .height = 460 });

    const ex6 = ctx.navigationView("nv-sample9", .{
        .items = &items9,
        .footer_items = &footer9,
        .selected = 0,
        .header = ctx.text("This is Header Text"),
        .is_settings_visible = false,
        .is_tab_stop = false,
        .pane_display_mode = pane6,
        .content = frameStandIn(ctx, st.tags[5].slice(), st.settings[5]),
        .on_selection_changed = ctx.navSelectionChanged("nv9-sel", NvSelectionMaker(5).make),
    }).styled(.{ .height = 460 });
    const ex6_options = radioGroup(
        ctx,
        "nv9-pane",
        "Pane position:",
        &.{ "Left mode", "Top mode" },
        st.pane6,
        radioChanged(nvPane6Msg),
    );

    const ex7_body = ctx.vstack(8, &.{
        ctx.text("NavigationView supports hierarchy in Left, LeftCompact, and Top display modes."),
        ctx.text("In the example below, the \"Account\" tab navigates to its own page while \"Document options\" only opens up its subtree of items. This is done by setting the SelectsOnInvoked property to false on the Document options NavigationView Item."),
        ctx.text("In both Top and Left modes, clicking the arrows on NavigationViewItems will expand or collapse the subtree. Clicking or tapping elsewhere on the NavigationViewItem will collapse or expand the subtree."),
        ctx.text("Switch between the three pane display modes on the right."),
        ctx.navigationView("nv-sample8", .{
            .items = &items8,
            .selected = 0,
            .header = if (st.tags[6].slice().len != 0 and !st.settings[6])
                selectedHeader(ctx, "", st.tags[6].slice(), false)
            else
                null,
            .is_tab_stop = false,
            .pane_display_mode = pane7,
            .content = frameStandIn(ctx, st.tags[6].slice(), st.settings[6]),
            .on_selection_changed = ctx.navSelectionChanged("nv8-sel", NvSelectionMaker(6).make),
        }).styled(.{ .height = 460 }),
    });
    const ex7_options = ctx.vstack(0, &.{
        ctx.text("PanePosition:"),
        radioGroup(
            ctx,
            "nv-sample8-pane",
            null,
            &.{ "Left mode", "Top mode", "LeftCompact mode" },
            st.pane7,
            radioChanged(nvPane7Msg),
        ),
    });

    const asb = ctx.autoSuggestBox(.{
        .text = "",
        .query_icon_glyph = "\u{E721}",
        .suggestions = &.{},
    }).styled(.{
        .automation_name = "Search",
        .visibility = if (st.asb) .visible else .collapsed,
    });

    const pane_link = ctx.hyperlinkButton(ctx.text("More info"), .{}).styled(.{
        .margin = .{ 12, 0, 12, 0 },
        .visibility = if (st.pane_custom) .visible else .collapsed,
    });

    const api_footer = [_]NavItemSpec{
        .{ .header = "", .key = "api-footer-download", .icon = symbolIcon("Download"), .automation_name = "download" },
        .{ .header = "", .key = "api-footer-favorite", .icon = symbolIcon("Favorite"), .automation_name = "favorite" },
    };
    const no_footer = [_]NavItemSpec{};
    const footer_specs: []const NavItemSpec = if (st.pane_footer) &api_footer else &no_footer;

    var api_menu: [4]NavItemSpec = api_specs;
    api_menu[2].selects_on_invoked = !st.suppress;

    const ex8 = ctx.navigationViewWithItems("nv-sample", .{
        .selected = -1,
        .expanded_mode_threshold = 500,
        .header = ctx.text(st.header.slice()),
        .pane_title = st.pane_title.slice(),
        .is_tab_stop = false,
        .pane_display_mode = pane8,
        .is_settings_visible = st.v8_settings,
        .is_back_button_visible = if (st.back_visible) .visible else .collapsed,
        .is_back_enabled = st.back_enabled,
        .always_show_header = st.always_header,
        .selection_follows_focus = if (st.sff) .enabled else .disabled,
        .auto_suggest_box = asb,
        .pane_custom_content = pane_link,
        .content = if (st.tags[7].slice().len == 0 and !st.settings[7])
            View{ .empty = {} }
        else
            frameStandIn(ctx, st.tags[7].slice(), st.settings[7]),
        .on_selection_changed = ctx.navSelectionChanged("nv1-sel", NvSelectionMaker(7).make),
    }, &api_menu, footer_specs).styled(.{ .height = 540, .margin = .{ 0, 12, 0, 0 } });

    const ex8_options = ctx.vstack(0, &.{
        check(ctx, "nv8-settings", "Settings item visible", st.v8_settings, nv8ToggleMsg(0, true), nv8ToggleMsg(0, false)),
        check(ctx, "nv8-backvis", "Back button visible", st.back_visible, nv8ToggleMsg(1, true), nv8ToggleMsg(1, false)),
        check(ctx, "nv8-backen", "Back button enabled", st.back_enabled, nv8ToggleMsg(2, true), nv8ToggleMsg(2, false)),
        check(ctx, "nv8-asb", "AutoSuggestBox visible", st.asb, nv8ToggleMsg(3, true), nv8ToggleMsg(3, false)),
        labelledText(ctx, "Header:"),
        ctx.textBoxPayload(st.header.slice(), ctx.textChanged("nv8-header", nv8HeaderText)).styled(.{
            .automation_name = "Header property",
        }),
        check(ctx, "nv8-always", "Always show header", st.always_header, nv8ToggleMsg(4, true), nv8ToggleMsg(4, false)),
        labelledText(ctx, "PaneTitle:"),
        ctx.textBoxPayload(st.pane_title.slice(), ctx.textChanged("nv8-panetitle", nv8PaneTitleText)).styled(.{
            .automation_name = "PaneTitle property",
        }),
        check(ctx, "nv8-custom", "PaneCustomContent visible", st.pane_custom, nv8ToggleMsg(5, true), nv8ToggleMsg(5, false)),
        check(ctx, "nv8-footer", "PaneFooter visible", st.pane_footer, nv8ToggleMsg(6, true), nv8ToggleMsg(6, false)),
        labelledText(ctx, "PanePosition:"),
        radioGroup(
            ctx,
            "nv-sample-pane",
            null,
            &.{ "Left", "Top" },
            st.pane8,
            radioChanged(nvPane8Msg),
        ),
        check(ctx, "nv8-sff", "Keyboard SelectionFollowsFocus", st.sff, nv8ToggleMsg(7, true), nv8ToggleMsg(7, false)),
        check(ctx, "nv8-suppress", "Selection of Menu Item2 suppressed", st.suppress, nv8ToggleMsg(8, true), nv8ToggleMsg(8, false)),
    }).styled(.{ .margin = .{ 0, 0, 0, 12 } });

    const cards = ctx.arena.allocator().alloc(View, 8) catch
        return model.pageAs(Msg, ctx, s, "NavigationView", "", &.{}, wrap);

    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src1, "header"),
        .description = "If you have five or more equally important navigation categories that should prominently appear on larger window widths, consider using a left navigation pane.",
        .example = ex1,
        .source = sample_def.section(src1, "xaml"),
        .source_open = s.source_open,
        .horizontal_content_alignment = .stretch,
    }, wrap);
    cards[1] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src2, "header"),
        .description = "If you have equally important navigation categories that should be de-emphasized relative to the content of your app, consider using a top navigation pane.",
        .example = ex2,
        .source = sample_def.section(src2, "xaml"),
        .source_open = s.source_open,
        .horizontal_content_alignment = .stretch,
    }, wrap);
    cards[2] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src3, "header"),
        .description = "If you have equally important navigation categories and limited app content space, consider using a top navigation pane on larger window widths and a minimal left navigation pane on smaller window widths.",
        .example = ex3,
        .source = sample_def.section(src3, "xaml"),
        .source_open = s.source_open,
        .horizontal_content_alignment = .stretch,
    }, wrap);
    cards[3] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src4, "header"),
        .description = "For the tabs pattern, ensure that you unify selection and focus by setting the SelectionFollowsFocus property to Enabled. If using a Frame to swap out content, then navigating between items shouldn't be recorded into the Frame's navigation stack. Please see the C# in the sample below to understand how to do this.",
        .example = ex4,
        .source = sample_def.section(src4, "xaml"),
        .source_open = s.source_open,
        .horizontal_content_alignment = .stretch,
    }, wrap);
    cards[4] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src5, "header"),
        .description = "When data binding, use the MenuItemsSource property to bind to an observable collection of items, and do not set the MenuItems property. In addition, set the MenuItemTemplate property and use a NavigationViewItem as the data template. If you wish to bind to the header content as well, use data template selectors via the MenuItemTemplateSelector property. ",
        .example = ex5,
        .source = sample_def.section(src5, "xaml"),
        .source_open = s.source_open,
        .horizontal_content_alignment = .stretch,
    }, wrap);
    cards[5] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src6, "header"),
        .description = "You can add clickable menu items to the footer of your NavigationView that participate in the same selection model as items in the main menu. In Top PaneDisplayMode, these items will appear aligned to the right of the NavigationView. In Left PaneDisplayMode, these items will appear aligned to the bottom of the NavigationView. ",
        .example = ex6,
        .options = ex6_options,
        .source = sample_def.section(src6, "xaml"),
        .source_open = s.source_open,
        .horizontal_content_alignment = .stretch,
    }, wrap);
    cards[6] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src7, "header"),
        .example = ex7_body,
        .options = ex7_options,
        .source = sample_def.section(src7, "xaml"),
        .source_open = s.source_open,
        .horizontal_content_alignment = .stretch,
    }, wrap);
    cards[7] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(src8, "header"),
        .example = ex8,
        .options = ex8_options,
        .source = sample_def.section(src8, "xaml"),
        .source_open = s.source_open,
        .horizontal_content_alignment = .stretch,
    }, wrap);

    return model.pageAs(Msg, ctx, s, "NavigationView", "", cards, wrap);
}
