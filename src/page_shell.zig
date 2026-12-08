const std = @import("std");

const model = @import("model.zig");
const View = model.View;
const nav_data = @import("nav_data.zig");

const github_icon_path = "M48.854 0C21.839 0 0 22 0 49.217c0 21.756 13.993 40.172 33.405 46.69 2.427.49 3.316-1.059 3.316-2.362 0-1.141-.08-5.052-.08-9.127-13.59 2.934-16.42-5.867-16.42-5.867-2.184-5.704-5.42-7.17-5.42-7.17-4.448-3.015.324-3.015.324-3.015 4.934.326 7.523 5.052 7.523 5.052 4.367 7.496 11.404 5.378 14.235 4.074.404-3.178 1.699-5.378 3.074-6.6-10.839-1.141-22.243-5.378-22.243-24.283 0-5.378 1.94-9.778 5.014-13.2-.485-1.222-2.184-6.275.486-13.038 0 0 4.125-1.304 13.426 5.052a46.97 46.97 0 0 1 12.214-1.63c4.125 0 8.33.571 12.213 1.63 9.302-6.356 13.427-5.052 13.427-5.052 2.67 6.763.97 11.816.485 13.038 3.155 3.422 5.015 7.822 5.015 13.2 0 18.905-11.404 23.06-22.324 24.283 1.78 1.548 3.316 4.481 3.316 9.126 0 6.6-.08 11.897-.08 13.526 0 1.304.89 2.853 3.316 2.364 19.412-6.52 33.405-24.935 33.405-46.691C97.707 22 75.788 0 48.854 0z";
const winui_control_src = "https://github.com/microsoft/microsoft-ui-xaml/tree/main/controls/dev";
const gallery_samples_src = "https://github.com/microsoft/WinUI-Gallery/tree/main/WinUIGallery/Samples/";

pub const inset_wide: f32 = 36;
pub const inset_narrow: f32 = 16;

fn pageTitle(ctx: anytype, title: []const u8, narrow: bool) View {
    _ = narrow;
    return ctx.text(title).styled(.{
        .apply_style = "TitleTextBlockStyle",
        .font_size = 28,
        .font_weight = 600,
        .heading_level = 1,
        .automation_id = "PageHeader",
        .foreground = .{ .theme = model.Theme.primary_text },
        .text_trimming = .character_ellipsis,
        .text_wrapping = .no_wrap,
        .h_align = .left,
    });
}

fn isAggregatePage(tag: []const u8) bool {
    return std.mem.eql(u8, tag, "home") or std.mem.eql(u8, tag, "all") or
        std.mem.startsWith(u8, tag, "grp-");
}

fn apiDetailsFlyout(ctx: anytype, it: nav_data.Item) View {
    const a = ctx.arena.allocator();
    var kids = std.array_list.Managed(View).init(a);
    if (it.api_namespace.len != 0) {
        kids.append(ctx.vstack(8, &.{
            ctx.text("Namespace").styled(.{
                .apply_style = "CaptionTextBlockStyle",
                .foreground = .{ .theme = model.Theme.secondary_text },
                .v_align = .center,
            }),
            ctx.text(it.api_namespace).styled(.{
                .apply_style = "CaptionTextBlockStyle",
                .font_family = "Consolas",
                .is_text_selection_enabled = true,
                .v_align = .center,
            }),
        })) catch {};
    }
    if (it.base_classes.len != 0) {
        if (it.api_namespace.len != 0) {
            kids.append(ctx.menuFlyoutSeparator(.{}).styled(.{ .margin = .{ -12, -12, -12, -12 } })) catch {};
        }
        kids.append(ctx.vstack(0, &.{
            ctx.text("Inheritance").styled(.{
                .apply_style = "CaptionTextBlockStyle",
                .foreground = .{ .theme = model.Theme.secondary_text },
                .v_align = .center,
            }),
            ctx.breadcrumbBar(.{ .items = it.base_classes }).styled(.{ .is_hit_test_visible = false }),
        })) catch {};
    }
    return ctx.flyout(ctx.vstack(16, kids.items).styled(.{
        .padding = .{ 12, 12, 12, 12 },
        .min_width = 420,
        .max_width = 800,
    }), .{ .placement = .bottom });
}

fn documentationFlyout(ctx: anytype, it: nav_data.Item) View {
    var kids = std.array_list.Managed(View).init(ctx.arena.allocator());
    for (it.docs) |d| {
        kids.append(ctx.hyperlinkButton(ctx.text(d.title), .{ .uri = d.uri }).styled(.{
            .tool_tip = d.uri,
            .h_align = .stretch,
        })) catch {};
    }
    return ctx.flyout(ctx.vstack(0, kids.items).styled(.{ .margin = .{ -12, -12, -12, -12 } }), .{ .placement = .bottom });
}

fn infoGlyphButton(ctx: anytype, tip: []const u8) View {
    return ctx.buttonWith(
        ctx.fontIcon(.{ .glyph = "\u{E946}", .font_size = 14 }).styled(.{ .foreground = .{ .theme = model.Theme.accent_text } }),
        null,
    ).styled(.{
        .apply_style = "SubtleButtonStyle",
        .tool_tip = tip,
        .automation_name = "Info",
        .padding = .{ 6, 5, 6, 6 },
    });
}

fn sourceInfoRow(ctx: anytype, label: []const u8, tip: []const u8) View {
    return ctx.hstack(8, &.{
        ctx.text(label).styled(.{
            .apply_style = "CaptionTextBlockStyle",
            .foreground = .{ .theme = model.Theme.secondary_text },
            .v_align = .center,
        }),
        infoGlyphButton(ctx, tip),
    });
}

fn flyoutHyperlink(ctx: anytype, label: []const u8, uri: []const u8) View {
    return ctx.hyperlinkButton(ctx.text(label), .{ .uri = uri }).styled(.{
        .tool_tip = uri,
        .margin = .{ -12, 4, -12, 0 },
        .h_align = .stretch,
    });
}

fn sourceFlyout(ctx: anytype, it: nav_data.Item) View {
    const a = ctx.arena.allocator();
    var kids = std.array_list.Managed(View).init(a);

    const info_text = std.fmt.allocPrint(a, "Source code of {s} in the WinUI repository. For some controls only the XAML file is available", .{it.label}) catch "Source code in the WinUI repository";
    var control_panel = std.array_list.Managed(View).init(a);
    control_panel.append(sourceInfoRow(ctx, "Control source code", info_text)) catch {};
    if (it.source_path.len != 0) {
        const url = std.fmt.allocPrint(a, "{s}{s}", .{ winui_control_src, it.source_path }) catch winui_control_src;
        control_panel.append(flyoutHyperlink(ctx, it.label, url)) catch {};
    }
    kids.append(ctx.vstack(0, control_panel.items).styled(.{ .margin = .{ 0, 0, 0, 4 } })) catch {};

    kids.append(ctx.menuFlyoutSeparator(.{}).styled(.{ .margin = .{ -12, -12, -12, -12 } })) catch {};

    const sample_info = std.fmt.allocPrint(a, "Source code of {s} sample page in the WinUI Gallery repository", .{it.label}) catch "Source code of this sample page in the WinUI Gallery repository";
    kids.append(sourceInfoRow(ctx, "Sample page source code", sample_info).styled(.{ .margin = .{ 0, 8, 0, 0 } })) catch {};
    const base = std.fmt.allocPrint(a, "{s}{s}/{s}", .{ gallery_samples_src, it.unique_id, it.unique_id }) catch gallery_samples_src;
    const xaml_url = std.fmt.allocPrint(a, "{s}.xaml", .{base}) catch base;
    const cs_url = std.fmt.allocPrint(a, "{s}.xaml.cs", .{base}) catch base;
    kids.append(flyoutHyperlink(ctx, "XAML", xaml_url)) catch {};
    kids.append(flyoutHyperlink(ctx, "C#", cs_url)) catch {};

    return ctx.flyout(ctx.vstack(0, kids.items).styled(.{ .margin = .{ 0, -8, 0, -12 } }), .{ .placement = .bottom });
}

fn hasFavorite(s: *const model.State, uid: []const u8) bool {
    for (s.favorites.items) |f| if (std.mem.eql(u8, f, uid)) return true;
    return false;
}

fn identity(m: model.Msg) model.Msg {
    return m;
}

pub fn itemPage(ctx: *model.VCtx, s: *const model.State, title: []const u8, description: []const u8, content: View) View {
    return itemPageAs(model.Msg, ctx, s, title, description, content, identity);
}

pub fn itemPageAs(comptime Msg: type, ctx: anytype, s: *const model.State, title: []const u8, description: []const u8, content: View, comptime wrap: fn (model.Msg) Msg) View {
    return itemPageCore(Msg, ctx, s, title, description, content, wrap, false, true);
}

pub fn itemPageFillAs(comptime Msg: type, ctx: anytype, s: *const model.State, title: []const u8, description: []const u8, content: View, comptime wrap: fn (model.Msg) Msg) View {
    return itemPageCore(Msg, ctx, s, title, description, content, wrap, true, true);
}

pub fn itemPageFillNoScrollAs(comptime Msg: type, ctx: anytype, s: *const model.State, title: []const u8, description: []const u8, content: View, comptime wrap: fn (model.Msg) Msg) View {
    return itemPageCore(Msg, ctx, s, title, description, content, wrap, true, false);
}

fn itemPageCore(comptime Msg: type, ctx: anytype, s: *const model.State, title: []const u8, _: []const u8, content: View, comptime wrap: fn (model.Msg) Msg, comptime fill: bool, comptime host_scroll: bool) View {
    const narrow = model.isNarrow(s);
    const h: f32 = if (narrow) inset_narrow else inset_wide;
    const bottom: f32 = if (narrow) 16 else 36;
    const tag = s.nav.key();
    const aggregate_gap: f32 = if (std.mem.eql(u8, tag, "all"))
        16
    else if (std.mem.startsWith(u8, tag, "grp-"))
        24
    else
        0;

    var root = std.ArrayListUnmanaged(View).empty;
    const a = ctx.arena.allocator();
    const it = nav_data.itemByTag(tag);
    const desc: []const u8 = if (it) |item| item.description else "";
    if (desc.len != 0) {
        var ds = model.desc_style;
        ds.margin = .{ 0, 4, 24, 0 };
        root.append(a, ctx.text(desc).styled(ds)) catch {};
    }
    root.append(a, content) catch {};

    const content_root: View = if (fill) blk: {
        if (desc.len != 0) {
            break :blk ctx.gridTemplate("auto *", "*", &.{
                root.items[0].at(0, 0),
                content.at(1, 0),
            }).styled(.{ .padding = .{ h, 0, h, bottom } });
        }
        break :blk ctx.gridTemplate("*", "*", &.{content.at(0, 0)}).styled(.{
            .padding = .{ h, 0, h, bottom },
        });
    } else ctx.vstack(0, root.items).styled(.{
        .padding = .{ h, aggregate_gap, h, bottom },
    });
    const body: View = if (host_scroll) ctx.scrollViewer(content_root) else content_root;

    var header_children = std.array_list.Managed(View).init(a);
    if (std.mem.startsWith(u8, tag, "grp-") or std.mem.eql(u8, tag, "all")) {
        header_children.append(pageTitle(ctx, title, narrow)) catch {};
    } else if (!isAggregatePage(tag)) {
        var title_row = std.array_list.Managed(View).init(a);
        title_row.append(pageTitle(ctx, title, narrow)) catch {};
        if (it) |item| {
            if (item.api_namespace.len != 0 or item.base_classes.len != 0) {
                title_row.append(ctx.buttonWithFlyout(
                    ctx.fontIcon(.{ .glyph = "\u{E946}", .font_size = 14 }).styled(.{ .foreground = .{ .theme = model.Theme.accent_text } }),
                    apiDetailsFlyout(ctx, item),
                    null,
                ).styled(.{
                    .apply_style = "SubtleButtonStyle",
                    .tool_tip = "API namespace and inheritance",
                    .automation_name = "API details",
                    .margin = .{ 0, 0, 0, 3 },
                    .padding = .{ 4, 4, 4, 4 },
                    .v_align = .bottom,
                })) catch {};
            }
        }
        header_children.append(ctx.hstack(4, title_row.items).styled(.{ .h_align = .left })) catch {};

        var left = std.array_list.Managed(View).init(a);
        var right = std.array_list.Managed(View).init(a);
        if (it) |item| {
            if (item.docs.len != 0) {
                left.append(ctx.dropDownButton(
                    ctx.hstack(8, &.{
                        ctx.fontIcon(.{ .glyph = "\u{E8A5}", .font_size = 16 }),
                        ctx.text("Documentation").styled(.{ .font_size = 14 }),
                    }),
                    documentationFlyout(ctx, item),
                    .{},
                ).styled(.{ .tool_tip = "Documentation", .automation_name = "Documentation" })) catch {};
            }
            left.append(ctx.dropDownButton(
                ctx.hstack(8, &.{
                    ctx.viewbox(ctx.pathIcon(.{ .data = github_icon_path }), .{}).styled(.{
                        .height = 18,
                        .width = 18,
                        .h_align = .left,
                        .v_align = .top,
                    }),
                    ctx.text("Source").styled(.{ .font_size = 14 }),
                }),
                sourceFlyout(ctx, item),
                .{},
            ).styled(.{ .tool_tip = "Source code of this sample page", .automation_name = "Source code" })) catch {};
        }

        const theme_button = ctx.buttonWith(
            ctx.fontIcon(.{ .glyph = "\u{E793}", .font_size = 16 }).styled(.{ .font_family = "Segoe Fluent Icons" }),
            wrap(.toggle_theme),
        ).styled(.{
            .tool_tip = "Toggle theme",
            .automation_name = "Toggle theme",
            .height = 32,
            .margin = .{ 0, 0, 4, 0 },
        });
        right.append(theme_button) catch {};
        right.append(ctx.appBarSeparator(.{})) catch {};
        if (it) |item| {
            const uri = std.fmt.allocPrint(a, "winui3gallery://item/{s}", .{item.unique_id}) catch "winui3gallery://item/";
            const success_glyph = ctx.contentPresenter(
                ctx.fontIcon(.{ .glyph = "\u{E73E}", .font_size = 16 }).styled(.{
                    .font_family = "Segoe Fluent Icons",
                    .automation_name = "CopySuccessGlyphIcon",
                }),
                .{},
            ).styled(.{
                .automation_name = "CopySuccessGlyph",
                .automation_id = "CopySuccessGlyph",
                .opacity = if (s.copy_link_success) 1 else 0,
                .h_align = .center,
                .v_align = .center,
            });
            const root_grid = ctx.gridTemplate("*", "*", &.{
                ctx.contentPresenter(
                    ctx.fontIcon(.{ .glyph = "\u{E71B}", .font_size = 16 }).styled(.{
                        .font_family = "Segoe Fluent Icons",
                        .automation_name = "ContentPresenterGlyph",
                    }),
                    .{},
                ).styled(.{
                    .automation_name = "ContentPresenter",
                    .automation_id = "ContentPresenter",
                    .h_align = .center,
                    .v_align = .center,
                }).at(0, 0),
                success_glyph.at(0, 0),
            }).styled(.{
                .automation_name = "RootGrid",
                .automation_id = "RootGrid",
            });
            right.append(ctx.buttonWith(
                root_grid,
                wrap(.{ .copy_link = uri }),
            ).styled(.{
                .tool_tip = "Copy link",
                .automation_name = "Copy link",
                .height = 32,
                .margin = .{ 4, 0, 4, 0 },
                .padding = .{ 11, 2, 11, 0 },
            })) catch {};
            const faved = hasFavorite(s, item.unique_id);
            const fav_glyph: []const u8 = if (faved) "\u{E735}" else "\u{E734}";
            const fav_tip: []const u8 = if (faved) "Remove from favorites" else "Add to favorites";
            var favorite = ctx.toggleButton(
                ctx.fontIcon(.{ .glyph = fav_glyph, .font_size = 16 }).styled(.{ .font_family = "Segoe Fluent Icons" }),
                .{ .is_checked = faved },
            );
            favorite = ctx.withEvents(favorite, &.{
                .{ .event = .click, .action = ctx.bindAuto(wrap(.{ .toggle_favorite = item.unique_id })) },
            });
            right.append(favorite.styled(.{
                .tool_tip = fav_tip,
                .automation_name = "Favorite sample",
                .height = 32,
                .margin = .{ 4, 0, 0, 0 },
            })) catch {};
        }
        const button_row = ctx.gridTemplate("*", "* auto", &.{
            ctx.hstack(4, left.items).styled(.{ .h_align = .left }).at(0, 0),
            ctx.hstack(0, right.items).styled(.{ .h_align = .right }).at(0, 1),
        }).styled(.{
            .margin = .{ 0, @as(f32, if (narrow) 8 else 12), 0, @as(f32, if (narrow) 8 else 12) },
        });
        header_children.append(button_row) catch {};
    }
    const header = ctx.vstack(0, header_children.items).styled(.{
        .margin = .{ h, @as(f32, if (narrow) 12 else 24), h, 0 },
    });

    return ctx.gridTemplate("auto *", "*", &.{
        header.at(0, null),
        body.at(1, null),
    });
}
