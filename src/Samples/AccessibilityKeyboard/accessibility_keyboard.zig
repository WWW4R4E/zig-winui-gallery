const std = @import("std");

const zw = @import("zig_winui_reactor");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
const Theme = model.Theme;
pub const Props = @import("../../page_components.zig").Props;
const rich_inline = @import("../../rich_inline.zig");
const sample_def = @import("../../sample_def.zig");
const rtb = @import("../../SampleSupport/gallery_1to1_rich.zig");

pub const State = struct {
    send: *const fn (model.Msg) void,
    rect_color: u32 = 0xFFFF0000,
    ctrl_down: bool = false,
};

pub const Msg = union(enum) {
    color_red,
    color_blue,
    color_chartreuse,
    key_down: i32,
    key_up: i32,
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
        .color_red => st.rect_color = 0xFFFF0000,
        .color_blue => st.rect_color = 0xFF0000FF,
        .color_chartreuse => st.rect_color = 0xFF7FFF00,
        .key_down => |key| {
            const V = zw.generated.VirtualKey;
            if (key == V.Control) {
                st.ctrl_down = true;
            } else if (st.ctrl_down) {
                switch (key) {
                    'R' => st.rect_color = 0xFFFF0000,
                    'B' => st.rect_color = 0xFF0000FF,
                    'G' => st.rect_color = 0xFF7FFF00,
                    else => {},
                }
            }
        },
        .key_up => |key| {
            if (key == zw.generated.VirtualKey.Control) st.ctrl_down = false;
        },
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

fn P(comptime text: []const u8) rich_inline.ParagraphSpec {
    return .{ .runs = &.{.{ .text = text }} };
}

const p_intro = [_]rich_inline.ParagraphSpec{.{ .runs = &.{
    .{ .text = "Accessibility is about building experiences that make your Windows application usable by people of all abilities. For more information about designing accessible apps: " },
    .{ .text = "Accessibility overview", .link = .{ .uri = "https://learn.microsoft.com/windows/apps/design/accessibility/accessibility-overview" } },
    .{ .text = ".\n\nIf your app does not provide good keyboard access, users who are blind or have mobility issues can have difficulty using your app or may not be able to use it at all.\n" },
} }};

const p_tab = [_]rich_inline.ParagraphSpec{
    .{ .runs = &.{
        .{ .text = "To use the keyboard with a control, the control must have focus. The most common way to receive focus is via " },
        .{ .text = "Tab navigation", .bold = true },
        .{ .text = ", which cycles through controls that are " },
        .{ .text = "tab stops", .bold = true },
        .{ .text = ". The order of these tab stops is called the " },
        .{ .text = "tab order", .bold = true },
        .{ .text = ".\n" },
    } },
    .{ .runs = &.{
        .{ .text = "All interactive controls, like buttons, should be tab stops (unless they are in a group that's accessible in some other way), but non-interactive controls, like labels, should not. Try to put initial focus on the most useful or logical element.\n" },
    } },
    .{ .runs = &.{
        .{ .text = "See " },
        .{ .text = "Keyboard interactions", .link = .{ .uri = "https://learn.microsoft.com/windows/apps/design/input/keyboard-interactions" } },
        .{ .text = " and " },
        .{ .text = "Keyboard accessibility", .link = .{ .uri = "https://learn.microsoft.com/windows/apps/design/accessibility/keyboard-accessibility" } },
        .{ .text = "." },
    } },
};

const p_auto_tab = [_]rich_inline.ParagraphSpec{.{ .runs = &.{
    .{ .text = "By default, tab order matches the order elements are defined in XAML. This is usually the best order:" },
} }};

const p_manual_tab = [_]rich_inline.ParagraphSpec{.{ .runs = &.{
    .{ .text = "When the XAML order doesn't match the \"logical\" tab order, though, you can specify tab order manually:" },
} }};

const p_arrows = [_]rich_inline.ParagraphSpec{
    .{ .runs = &.{
        .{ .text = "Users expect groups of similar, related controls to be navigable via " },
        .{ .text = "Arrow keys", .bold = true },
        .{ .text = ", too. This can be instead of " },
        .{ .text = "or", .italic = true },
        .{ .text = " in addition to tab navigation, depending on the situation.\n" },
    } },
    .{ .runs = &.{
        .{ .text = "Groups of controls that support arrow key navigation typically support Home/End and PgUp/PgDn, too." },
    } },
};

const p_auto_arrows = [_]rich_inline.ParagraphSpec{.{ .runs = &.{
    .{ .text = "Most controls that group elements support arrow keys (and Home/End and PgUp/PgDn) by default:" },
} }};

const p_manual_arrows = [_]rich_inline.ParagraphSpec{
    .{ .runs = &.{
        .{ .text = "You can enable arrow key navigation between items manually, too.\n" },
    } },
    .{ .runs = &.{
        .{ .text = "Note that if you're implementing a list of items, users may expect additional affordances like support for Home/End, PgUp/PgDn, and additional accessibility properties like PositionInSet and SizeOfSet. Keyboard navigation can get complicated, but getting it right can make your app a lot easier to use — for everyone.\n" },
    } },
    .{ .runs = &.{
        .{ .text = "See " },
        .{ .text = "Focus navigation for keyboard, gamepad, remote control, and accessibility tools", .link = .{ .uri = "https://learn.microsoft.com/windows/apps/design/input/focus-navigation" } },
        .{ .text = " and " },
        .{ .text = "Keyboard accessibility", .link = .{ .uri = "https://learn.microsoft.com/windows/apps/design/accessibility/keyboard-accessibility" } },
        .{ .text = "." },
    } },
};

const p_shortcuts = [_]rich_inline.ParagraphSpec{
    .{ .runs = &.{
        .{ .text = "Keyboard shortcuts are extremely helpful for Narrator users, keyboard users, and power users. Since keyboard shortcuts generally lack the ability to quickly switch between sections of UI like a mouse can, adding a few keyboard shortcuts for common actions can make your app much easier to use.\n" },
    } },
    .{ .runs = &.{
        .{ .text = "WinUI 3 offers 2 types of keyboard shortcuts: " },
        .{ .text = "Accelerators", .bold = true },
        .{ .text = " and " },
        .{ .text = "Access keys", .bold = true },
        .{ .text = ". Accelerators invoke specific app commands, while access keys set focus to specific parts of your UI." },
    } },
};

const p_accelerators = [_]rich_inline.ParagraphSpec{
    .{ .runs = &.{
        .{ .text = "Accelerators are hotkeys (typically starting with the Ctrl key) that invoke specific app commands.\n" },
    } },
    .{ .runs = &.{
        .{ .text = "It's important to provide an easy way of discovering keyboard accelerators. For example, with tooltips, visible labels, AutomationProperties.AcceleratorKey, accessible descriptions, etc. By default, WinUI adds a tooltip with the hotkey, but consider including the accelerator manually if you use a custom tooltip.\n" },
    } },
    .{ .runs = &.{
        .{ .text = "See " },
        .{ .text = "Keyboard accelerators", .link = .{ .uri = "https://learn.microsoft.com/windows/apps/design/input/keyboard-accelerators" } },
        .{ .text = "." },
    } },
};

const p_access_keys = [_]rich_inline.ParagraphSpec{
    .{ .runs = &.{
        .{ .text = "Access keys are keyboard shortcuts, starting with Alt, that move system focus around your UI.\n" },
    } },
    .{ .runs = &.{
        .{ .text = "When users press the Alt key, WinUI shows " },
        .{ .text = "Key Tips", .bold = true },
        .{ .text = " next to each control with an access key, so users can discover them. WinUI also populates AccessKey UIA property, so screen reader users can learn access keys, too.\n" },
    } },
    .{ .runs = &.{
        .{ .text = "See " },
        .{ .text = "Access keys", .link = .{ .uri = "https://learn.microsoft.com/windows/apps/design/input/access-keys" } },
        .{ .text = "." },
    } },
};

const section_heading: model.Style = .{
    .apply_style = "SubtitleTextBlockStyle",
    .foreground = .{ .theme = Theme.primary_text },
    .heading_level = 2,
    .h_align = .left,
};
const sub_heading: model.Style = .{
    .apply_style = "BodyStrongTextBlockStyle",
    .foreground = .{ .theme = Theme.primary_text },
    .heading_level = 3,
    .h_align = .left,
};
const caption: model.Style = .{ .apply_style = "CaptionTextBlockStyle", .foreground = .{ .theme = Theme.secondary_text } };

fn heading(ctx: anytype, text: []const u8, style: model.Style) View {
    return ctx.text(text).styled(style);
}

fn rich(ctx: anytype, key: []const u8, paragraphs: []const rich_inline.ParagraphSpec) View {
    return rtb.block(ctx, key, paragraphs, 14).styled(.{ .h_align = .left });
}

fn kbKeyDown(_: model.PayloadSink, args: ?*anyopaque) Msg {
    return .{ .key_down = zw.ui.read.keyOf(args) };
}
fn kbKeyUp(_: model.PayloadSink, args: ?*anyopaque) Msg {
    return .{ .key_up = zw.ui.read.keyOf(args) };
}

fn accelColor(s: model.read.AcceleratorSnapshot) Msg {
    return switch (s.key) {
        82 => .color_red,
        66 => .color_blue,
        71 => .color_chartreuse,
        else => .{ .root = .nav_noop },
    };
}

fn autoTabDemo(ctx: anytype) View {
    return ctx.vstack(4, &.{
        ctx.button("First", null),
        ctx.text("(not present)").styled(.{ .apply_style = "BodyTextBlockStyle" }),
        ctx.button("Second", null),
        ctx.button("(not present)", null).styled(.{ .is_enabled = false }),
        ctx.button("Third", null),
    }).styled(.{ .h_align = .left, .padding = .{ 12, 12, 12, 12 } });
}

fn manualTabDemo(ctx: anytype) View {
    const cell = struct {
        fn txt(v: View, row: ?i32, col: ?i32) View {
            return v.styled(.{ .h_align = .center }).cell(.{ .row = row, .column = col });
        }
    };
    var g = ctx.gridTemplate("auto auto auto", "auto auto auto", &.{
        cell.txt(ctx.text("Column 1"), 0, 1),
        cell.txt(ctx.text("Column 2"), 0, 2),
        cell.txt(ctx.text("Row 1").styled(.{ .v_align = .center }), 1, 0),
        ctx.button("First stop", null).styled(.{ .h_align = .stretch, .tab_index = 1 }).cell(.{ .row = 1, .column = 1 }),
        ctx.button("Third stop", null).styled(.{ .tab_index = 3 }).cell(.{ .row = 1, .column = 2 }),
        cell.txt(ctx.text("Row 2").styled(.{ .v_align = .center }), 2, 0),
        ctx.button("Second stop", null).styled(.{ .h_align = .stretch, .tab_index = 2 }).cell(.{ .row = 2, .column = 1 }),
        ctx.button("Not a stop", null).styled(.{ .h_align = .stretch, .is_tab_stop = false }).cell(.{ .row = 2, .column = 2 }),
    });
    g.grid.column_spacing = 8;
    g.grid.row_spacing = 8;
    return g.styled(.{ .padding = .{ 12, 12, 12, 12 } });
}

fn autoArrowDemo(ctx: anytype) View {
    return ctx.vstack(0, &.{
        ctx.listView(&.{ "Red", "Blue", "Green", "Yellow" }).styled(.{
            .width = 300,
            .automation_name = "Colors",
        }),
        ctx.text("Tab navigates to the control, arrow keys navigate within the control").styled(caption),
    }).styled(.{ .padding = .{ 12, 12, 12, 12 } });
}

fn manualArrowDemo(ctx: anytype) View {
    const group = ctx.hstack(4, &.{
        ctx.button("Boil 'em", null),
        ctx.button("Mash 'em", null),
        ctx.button("Stick 'em in a stew", null),
    });
    const card = ctx.vstack(8, &.{
        ctx.text("Potatoes?").styled(sub_heading),
        group,
    }).styled(.{
        .padding = .{ 8, 8, 8, 8 },
        .automation_name = "Potatoes?",
        .background = .{ .theme = Theme.ref("CardBackgroundFillColorSecondaryBrush") },
        .border_brush = .{ .theme = Theme.surface_stroke },
        .border_thickness = .{ 1, 1, 1, 1 },
        .corner_radius = .{ 4, 4, 4, 4 },
    });
    return ctx.vstack(4, &.{
        card,
        ctx.text("Arrow keys navigate between each button, but tab still navigates between each button, and other buttons like Home/End do not work").styled(caption),
    }).styled(.{ .padding = .{ 12, 12, 12, 12 } });
}

fn acceleratorsDemo(ctx: anytype, st: *const State) View {
    var g = ctx.gridTemplate("auto auto auto", "* * * *", &.{
        ctx.rectangle(.{ .radius_x = 4, .radius_y = 4, .stroke_thickness = null }).styled(.{
            .fill = .{ .solid = st.rect_color },
            .height = 30,
            .h_align = .stretch,
        }).cell(.{ .row = 0, .column = 0, .column_span = 3 }),
        ctx.button("Red", .color_red).styled(.{
            .tool_tip = "Ctrl+R",
        }).at(1, 0),
        ctx.button("Blue", .color_blue).styled(.{
            .tool_tip = "Ctrl+B",
        }).at(1, 1),
        ctx.button("Chartreuse", .color_chartreuse).styled(.{
            .tool_tip = "A greenish-yellow (Ctrl+G)",
        }).at(1, 2),
        ctx.text("Ctrl+R, Ctrl+B, and Ctrl+G trigger Red, Blue, and Chartreuse respectively").styled(caption).cell(.{ .row = 2, .column = 0, .column_span = 4 }),
    });
    g.grid.column_spacing = 8;
    g.grid.row_spacing = 8;
    var accel_view = g.styled(.{ .padding = .{ 12, 12, 12, 12 } });
    accel_view = ctx.withKeyboardAccelerators(accel_view, &.{
        zw.ui.ir.accelerator(82, 1),
        zw.ui.ir.accelerator(66, 1),
        zw.ui.ir.accelerator(71, 1),
    });
    return ctx.withEvents(accel_view, &ctx.keyboardAcceleratorInvokedPayload("kb-accelerators", accelColor));
}

fn accessKeysDemo(ctx: anytype) View {
    const file_items = [_]model.MenuItemSpec{
        .{ .text = "New", .access_key = "N" },
        .{ .text = "Open...", .access_key = "O" },
        .{ .text = "Save", .access_key = "S" },
        .{ .text = "Exit", .access_key = "E" },
    };
    const edit_items = [_]model.MenuItemSpec{
        .{ .text = "Undo", .access_key = "U" },
        .{ .text = "Cut", .access_key = "X" },
        .{ .text = "Copy", .access_key = "C" },
        .{ .text = "Paste", .access_key = "V" },
    };
    const help_items = [_]model.MenuItemSpec{
        .{ .text = "About", .access_key = "A" },
    };
    const menus = [_]model.MenuItemSpec{
        .{ .text = "File", .access_key = "F", .children = &file_items },
        .{ .text = "Edit", .access_key = "E", .children = &edit_items },
        .{ .text = "Help", .access_key = "H", .children = &help_items },
    };
    return ctx.vstack(0, &.{
        ctx.menuBarWith(.{ .items = &menus }),
        ctx.text("Press and release Alt to display Key Tips; use Alt+letter to move focus to items").styled(caption),
    }).styled(.{ .padding = .{ 12, 12, 12, 12 } });
}

fn demoCard(ctx: anytype, body: View, source: []const u8, s: *const model.State, key: []const u8) View {
    return ce.renderAs(Msg, ctx, .{
        .header = "",
        .source_key = key,
        .example = body,
        .source = sample_def.section(source, "xaml"),
        .source_open = s.source_open,
    }, wrap);
}

const source_auto_tab = @embedFile("AccessibilityKeyboardAutoTab.txt");
const source_manual_tab = @embedFile("AccessibilityKeyboardManualTabOrder.txt");
const source_auto_arrows = @embedFile("AccessibilityKeyboardAutomaticArrowKeys.txt");
const source_manual_arrows = @embedFile("AccessibilityKeyboardManualArrowKeys.txt");
const source_accelerators = @embedFile("AccessibilityKeyboardAccelerators.txt");
const source_access_keys = @embedFile("AccessibilityKeyboardAccessKeys.txt");

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const s = p.g;
    const see_also = ctx.vstack(4, &.{
        ctx.text("See also:").styled(.{ .h_align = .left, .margin = .{ 0, 8, 0, 0 } }),
        ctx.vstack(4, &.{
            ctx.hyperlinkButton(ctx.text("Keyboard interactions: Navigation"), .{ .uri = "https://learn.microsoft.com/windows/apps/design/input/keyboard-interactions#navigation" }),
            ctx.hyperlinkButton(ctx.text("Keyboard interactions: Home and End keys"), .{ .uri = "https://learn.microsoft.com/windows/apps/design/input/keyboard-interactions#home-and-end-keys" }),
            ctx.hyperlinkButton(ctx.text("Keyboard interactions: Page up and Page down keys"), .{ .uri = "https://learn.microsoft.com/windows/apps/design/input/keyboard-interactions#page-up-and-page-down-keys" }),
            ctx.hyperlinkButton(ctx.text("Keyboard interactions: Control group"), .{ .uri = "https://learn.microsoft.com/windows/apps/design/input/keyboard-interactions#control-group" }),
        }).styled(.{ .automation_name = "Arrow keys references", .h_align = .left }),
    }).styled(.{ .h_align = .left });

    return model.pageAs(Msg, ctx, s, "Keyboard Navigation", "", &.{
        rich(ctx, "kb-intro", &p_intro),
        heading(ctx, "Tab order", section_heading),
        rich(ctx, "kb-tab", &p_tab),
        heading(ctx, "Automatic tab order", sub_heading),
        rich(ctx, "kb-auto-tab", &p_auto_tab),
        demoCard(ctx, autoTabDemo(ctx), source_auto_tab, s, "auto-tab"),
        heading(ctx, "Manual tab order", sub_heading),
        rich(ctx, "kb-manual-tab", &p_manual_tab),
        demoCard(ctx, manualTabDemo(ctx), source_manual_tab, s, "manual-tab"),
        heading(ctx, "Arrow keys", section_heading),
        rich(ctx, "kb-arrows", &p_arrows),
        see_also,
        heading(ctx, "Automatically supporting arrow keys", sub_heading),
        rich(ctx, "kb-auto-arrows", &p_auto_arrows),
        demoCard(ctx, autoArrowDemo(ctx), source_auto_arrows, s, "auto-arrows"),
        heading(ctx, "Manually supporting arrow keys with XYFocusKeyboardNavigation", sub_heading),
        rich(ctx, "kb-manual-arrows", &p_manual_arrows),
        demoCard(ctx, manualArrowDemo(ctx), source_manual_arrows, s, "manual-arrows"),
        heading(ctx, "Keyboard shortcuts", section_heading),
        rich(ctx, "kb-shortcuts", &p_shortcuts),
        heading(ctx, "Accelerators", sub_heading),
        rich(ctx, "kb-accelerators", &p_accelerators),
        demoCard(ctx, acceleratorsDemo(ctx, st), source_accelerators, s, "accelerators"),
        heading(ctx, "Access keys", sub_heading),
        rich(ctx, "kb-access-keys", &p_access_keys),
        demoCard(ctx, accessKeysDemo(ctx), source_access_keys, s, "access-keys"),
    }, wrap);
}
