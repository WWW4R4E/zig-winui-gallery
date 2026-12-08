const zw = @import("zig_winui_reactor");

const ce = @import("../control_example.zig");
const model = @import("../model.zig");
const View = model.View;
const Theme = model.Theme;
pub const Props = @import("../page_components.zig").Props;

pub const State = struct {
    send: *const fn (model.Msg) void,
};

pub const Msg = union(enum) {
    root: model.Msg,
};

fn wrap(m: model.Msg) Msg {
    return .{ .root = m };
}

fn appThemeChanged(i: i32) Msg {
    return wrap(model.appThemeMsg(i));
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

fn settingsCard(ctx: *zw.ui.component.ViewCtx(Msg), glyph: []const u8, header: []const u8, description: []const u8, control: View) View {
    return ctx.hstack(12, &.{
        ctx.fontIcon(.{ .glyph = glyph, .font_size = 20 }).styled(.{ .foreground = .{ .theme = Theme.accent }, .v_align = .center }),
        ctx.vstack(2, &.{
            ctx.text(header).styled(.{ .font_size = 14, .font_weight = 600, .foreground = .{ .theme = Theme.primary_text } }),
            if (description.len != 0)
                ctx.text(description).styled(.{ .font_size = 12, .foreground = .{ .theme = Theme.secondary_text }, .text_wrapping = .wrap })
            else
                ctx.vstack(0, &.{}),
        }).styled(.{ .h_align = .left }),
        control,
    }).styled(.{
        .background = .{ .theme = Theme.card_background },
        .border_thickness = .{ 1, 1, 1, 1 },
        .border_brush = .{ .theme = Theme.ref("CardStrokeColorDefaultBrush") },
        .corner_radius = .{ 4, 4, 4, 4 },
        .padding = .{ 16, 12, 16, 12 },
        .min_height = 60,
        .max_width = 1064,
        .h_align = .stretch,
    });
}

fn sectionHeader(ctx: *zw.ui.component.ViewCtx(Msg), title: []const u8) View {
    return ctx.text(title).styled(.{
        .font_size = 14,
        .font_weight = 600,
        .foreground = .{ .theme = Theme.primary_text },
        .heading_level = 2,
        .margin = .{ 1, 24, 0, 6 },
        .h_align = .left,
    });
}

fn expanderHeaderWith(ctx: *zw.ui.component.ViewCtx(Msg), icon: View, header: []const u8, description: []const u8) View {
    return ctx.hstack(12, &.{
        icon,
        ctx.vstack(2, &.{
            ctx.text(header).styled(.{ .font_size = 14, .font_weight = 600, .foreground = .{ .theme = Theme.primary_text } }),
            ctx.text(description).styled(.{ .font_size = 12, .foreground = .{ .theme = Theme.secondary_text }, .text_wrapping = .wrap }),
        }).styled(.{ .h_align = .left }),
    });
}

fn expanderHeader(ctx: *zw.ui.component.ViewCtx(Msg), glyph: []const u8, header: []const u8, description: []const u8) View {
    return expanderHeaderWith(ctx, ctx.fontIcon(.{ .glyph = glyph, .font_size = 20 }).styled(.{ .foreground = .{ .theme = Theme.accent }, .v_align = .center }), header, description);
}

pub fn view(_: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();

    const s = p.g;

    const about_icon: View = if (s.icon_uri.len != 0)
        ctx.bitmapIcon(.{ .uri_source = s.icon_uri, .show_as_monochrome = false }).styled(.{
            .width = 20,
            .height = 20,
            .v_align = .center,
        })
    else
        ctx.fontIcon(.{ .glyph = "\u{E943}", .font_size = 20 }).styled(.{ .foreground = .{ .theme = Theme.accent }, .v_align = .center });

    const appearance = ctx.vstack(4, &.{
        sectionHeader(ctx, "外观与行为"),
        settingsCard(ctx, "\u{E790}", "App theme", "选择应用显示主题（Light / Dark / 跟随系统设置）", ctx.comboBoxPayload(
            &.{ "Light", "Dark", "Use system setting" },
            ctx.selectionChanged("settings-app-theme", appThemeChanged),
        )),
        settingsCard(ctx, "\u{F594}", "Navigation style", "侧栏位置（左 / 顶）—— NavigationView 显示模式固定为左侧", ctx.comboBox(&.{ "Left", "Top" }, null)),
        ctx.expander(
            expanderHeader(ctx, "\u{EC4F}", "Sound", "控件提供可听反馈"),
            ctx.vstack(4, &.{
                ctx.toggleSwitch(null),
                settingsCard(ctx, "\u{E9D9}", "Enable Spatial Audio", "Learn more about enabling sounds in your app（官方 IsEnabled=False）", ctx.toggleSwitch(null)).styled(.{ .opacity = 0.5 }),
            }).styled(.{ .padding = .{ 16, 8, 16, 8 } }),
            .{ .is_expanded = false, .expand_direction = .down },
        ).styled(.{ .h_align = .left, .max_width = 1064 }),
        settingsCard(ctx, "\u{E8A9}", "Manage samples", "清除最近访问或收藏记录（官方按钮走本地存储通道，此处为演示）", ctx.hstack(8, &.{
            ctx.button("Clear recents", null),
            ctx.button("Remove favorites", null),
        })),
        sectionHeader(ctx, "关于"),
        ctx.expander(
            expanderHeaderWith(ctx, about_icon, "ZigWinRT Gallery", "© 2026 — 纯 Zig 声明式 WinUI 3 示例（WinAppSDK 钉在 2.6.5.0）"),
            ctx.vstack(4, &.{
                ctx.text(ctx.fmt("版本: {s}", .{branchAndShortVersion()})).styled(.{ .font_family = "Consolas", .font_size = 12, .foreground = .{ .theme = Theme.secondary_text }, .is_text_selection_enabled = true }),
                settingsCard(ctx, "\u{E8C8}", "To clone this repository", "", ctx.hyperlinkButton(
                    ctx.text("git clone https://github.com/microsoft/WinUI-Gallery").styled(.{ .font_family = "Consolas", .font_size = 12, .foreground = .{ .theme = Theme.secondary_text }, .is_text_selection_enabled = true, .v_align = .center }),
                    .{ .uri = "https://github.com/microsoft/WinUI-Gallery" },
                )),
                settingsCard(ctx, "\u{E8A7}", "File a bug or request new sample", "github.com/microsoft/WinUI-Gallery/issues", ctx.hyperlinkButton(
                    ctx.text("github.com/microsoft/WinUI-Gallery/issues").styled(.{ .font_family = "Consolas", .font_size = 12, .foreground = .{ .theme = Theme.secondary_text }, .v_align = .center }),
                    .{ .uri = "https://github.com/microsoft/WinUI-Gallery/issues" },
                )),
            }).styled(.{ .padding = .{ 16, 8, 16, 8 } }),
            .{ .is_expanded = false, .expand_direction = .down },
        ).styled(.{ .h_align = .left, .max_width = 1064 }),
    }).styled(.{ .max_width = 1064, .h_align = .left });

    const cards = a.alloc(View, 1) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = "SettingsCard 布局（toolkit 复刻）",
        .description = "SettingsCard = 图标 + header/description + 尾部控件；Sound/About 用真实 Expander 对齐官方 SettingsExpander。App theme 真实写入 Application.RequestedTheme；clone/bug 用 HyperlinkButton 打开浏览器。",
        .example = appearance,
        .source = @embedFile("SettingsSettingsCardToolkit.txt"),
        .source_open = s.source_open,
    }, wrap);
    return model.pageAs(Msg, ctx, s, "Settings", "应用设置页 — 外观与行为 / 关于。", cards, wrap);
}

fn branchAndShortVersion() []const u8 {
    return "2.6.5.0-winappsdk";
}
