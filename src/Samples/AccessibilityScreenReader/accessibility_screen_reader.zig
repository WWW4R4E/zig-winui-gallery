const std = @import("std");

const zw = @import("zig_winui_reactor");
const RefSlot = zw.ui.ir.RefSlot;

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

fn run(text: []const u8) rich_inline.RunSpec {
    return .{ .text = text };
}
fn bold(text: []const u8) rich_inline.RunSpec {
    return .{ .text = text, .bold = true };
}
fn link(text: []const u8, uri: []const u8) rich_inline.RunSpec {
    return .{ .text = text, .link = .{ .uri = uri } };
}

const p_intro = [_]rich_inline.ParagraphSpec{
    .{ .runs = &.{
        run("Accessibility is about building experiences that make your Windows application usable by people of all abilities. For more information about designing accessible apps: "),
        link("Accessibility overview", "https://learn.microsoft.com/windows/apps/design/accessibility/accessibility-overview"),
        run(".\n"),
    } },
    .{ .runs = &.{
        run("Screen readers, such as "),
        link("Narrator", "https://support.microsoft.com/windows/complete-guide-to-narrator-e4397a0d-ef4f-b386-d8ae-c172f109bdb1"),
        run(",\nconvert text into spoken words to help blind or low vision users. Screen readers use the UI Automation (UIA) names of each control to report their name, role and content."),
    } },
};

const p_names = [_]rich_inline.ParagraphSpec{
    .{ .runs = &.{ run("An "), bold("accessible name"), run(" is a short, descriptive text string that a screen reader uses to describe a UI element.\n") } },
    .{ .runs = &.{run("Typically, the accessible name should be short and match the visual label of the control. Screen reader users will hear this name every time they navigate to that control.\n")} },
    .{ .runs = &.{run("If the control's content can be converted to a string, an accessible name is automatically determined from the visible text. However, elements such as images or input fields need to have a custom accessible name.\n")} },
    .{ .runs = &.{
        run("See "),
        link("Expose basic accessibility information#Accessible name", "https://learn.microsoft.com/windows/apps/design/accessibility/basic-accessibility-information#accessible-name"),
        run(" and "),
        link("Expose basic accessibility information#Name from inner text", "https://learn.microsoft.com/windows/apps/design/accessibility/basic-accessibility-information#name-from-inner-text"),
        run("."),
    } },
};

const p_name_auto = [_]rich_inline.ParagraphSpec{.{ .runs = &.{
    run("For most controls, XAML automatically sets an accessible name from the control's content (if the content is a string)."),
} }};

const p_manual = [_]rich_inline.ParagraphSpec{.{ .runs = &.{
    run("Controls without stringable content will not get an accessible name automatically."),
} }};

const p_labeled = [_]rich_inline.ParagraphSpec{.{ .runs = &.{
    run("Controls with accessible names can be used as labels for other controls. They should be removed from the UIA tree (see "),
    bold("Visual tree"),
    run(" below), to avoid being redundant."),
} }};

const p_common = [_]rich_inline.ParagraphSpec{
    .{ .runs = &.{
        run("Besides accessible name, common accessibility properties include:\n\n- Description and help text\n- Position in set\n- Headings and landmarks (see below)\n"),
    } },
    .{ .runs = &.{
        run("See "),
        link("Expose basic accessibility information", "https://learn.microsoft.com/windows/apps/design/accessibility/basic-accessibility-information"),
        run(" and "),
        link("UWP XAML: Setting supplemental information on a control", "https://learn.microsoft.com/accessibility-tools-docs/items/uwpxaml/control_fulldescription_describedby_helptext"),
        run("."),
    } },
};

const p_visual = [_]rich_inline.ParagraphSpec{
    .{ .runs = &.{run("UIA exposes multiple views of the UI tree: Control, Content, and Raw.\n")} },
    .{ .runs = &.{run("Most accessibility tools use the \"Control\" or \"Content\" views, so you can effectively \"hide\" redundant or unhelpful controls from screen readers by putting them in the \"Raw\" view.\n")} },
    .{ .runs = &.{
        run("See "),
        link("Expose basic accessibility information#Influencing the UI Automation tree views", "https://learn.microsoft.com/windows/apps/design/accessibility/basic-accessibility-information#influencing-the-ui-automation-tree-views"),
        run("."),
    } },
};

const p_landmarks_intro = [_]rich_inline.ParagraphSpec{
    .{ .runs = &.{
        bold("Landmarks and headings"),
        run(" indicate, or label, different sections of a user interface for screen readers and other Assistive Technologies (ATs), just like visible headings do for visual users. Marking up your content with landmarks and headings lets screen reader users skim content similarly to sighted users.\n"),
    } },
    .{ .runs = &.{
        run("See "),
        link("Landmarks and headings", "https://learn.microsoft.com/windows/apps/design/accessibility/landmarks-and-headings"),
        run("."),
    } },
};
const p_landmarks = [_]rich_inline.ParagraphSpec{.{ .runs = &.{
    bold("Landmarks"),
    run(" typically identify big sections of your UI, like \"search\", \"main content\", or \"navigation.\" You can also add landmarks with custom names."),
} }};

const p_headings = [_]rich_inline.ParagraphSpec{
    .{ .runs = &.{
        bold("Headings"),
        run(" typically identify smaller groups of content. They usually correspond to the \"visual\" headings in your UI — the text that labels sections in your UI visually.\n"),
    } },
    .{ .runs = &.{run("For example, all of the section headings on this page are accessible headings.")} },
};

const p_groups = [_]rich_inline.ParagraphSpec{
    .{ .runs = &.{
        run("You can also group controls together manually, even if the controls don't have a visible heading or landmark, by adding an accessible name to the parent container. When entering a region with a name or a landmark, Narrator will read it out as "),
        bold("Context"),
        run(". Narrator users can control their "),
        bold("Context level"),
        run(" in Settings.\n"),
    } },
    .{ .runs = &.{run("This is helpful in complicated UI with many similar elements, where the grouping might be obvious to visual users, but not screen reader users.")} },
};

const subtitle: model.Style = .{
    .apply_style = "SubtitleTextBlockStyle",
    .foreground = .{ .theme = Theme.primary_text },
    .heading_level = 2,
    .h_align = .left,
};
const body_strong: model.Style = .{
    .apply_style = "BodyStrongTextBlockStyle",
    .foreground = .{ .theme = Theme.primary_text },
    .heading_level = 3,
    .h_align = .left,
};
const output: model.Style = .{
    .font_size = 12,
    .foreground = .{ .theme = Theme.secondary_text },
    .font_family = "Consolas",
    .text_wrapping = .wrap,
};

fn heading(ctx: anytype, text: []const u8, style: model.Style) View {
    return ctx.text(text).styled(style);
}
fn rich(ctx: anytype, key: []const u8, paragraphs: []const rich_inline.ParagraphSpec) View {
    return rtb.block(ctx, key, paragraphs, 14).styled(.{ .h_align = .left });
}
fn out(ctx: anytype, text: []const u8) View {
    return ctx.text(text).styled(output);
}

fn demo(s: *const model.State, ctx: anytype, header: []const u8, key: []const u8, children: []const View) View {
    return demoSource(s, ctx, header, key, children, "<ControlExample SampleDefinition=\"AccessibilityScreenReader\\...txt\" />");
}

fn demoSource(s: *const model.State, ctx: anytype, header: []const u8, key: []const u8, children: []const View, source: []const u8) View {
    return ce.renderAs(Msg, ctx, .{
        .header = header,
        .source_key = if (key.len != 0) key else header,
        .example = ctx.vstack(12, children).styled(.{ .h_align = .left, .padding = .{ 12, 12, 12, 12 } }),
        .source = source,
        .source_open = s.source_open,
    }, wrap);
}

const src_desc_help = @embedFile("AccessibilityScreenReaderDescriptionHelpTextAdd.txt");
const src_position = @embedFile("AccessibilityScreenReaderPositionIndicatePositionElement.txt");
const src_visual_tree = @embedFile("AccessibilityScreenReaderRemoveControlContentVisual.txt");

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    _ = st;
    const s = p.g;
    const name_from_content = demo(s, ctx, "", "name-from-content", &.{
        ctx.button("Download survey", null),
        out(ctx, "Screen readers will read this button as Download survey. The name is automatically derived from the Button's Content."),
    });
    const name_from_header = demo(s, ctx, "", "name-from-header", &.{
        ctx.textBoxConfig(.{ .header = "Name" }).styled(.{ .width = 200, .placeholder_text = "", .h_align = .left }),
        ctx.textBoxConfig(.{}).styled(.{ .width = 200, .placeholder_text = "Nickname", .h_align = .left }),
        ctx.textBoxConfig(.{ .header = "Email" }).styled(.{ .min_width = 200, .placeholder_text = "test@example.com", .h_align = .left }),
        out(ctx, "Screen readers will read these TextBoxes as Name, Nickname and Email. The names are automatically derived from their headers or placeholders.\nWhen both Header and PlaceholderText are present, Header is used as name and PlaceholderText is used as description."),
    });
    const name_list = demo(s, ctx, "", "name-list", &.{
        ctx.listView(&.{ "Nathan Quinn", "Jessica Lamber", "Carl Bond", "Jessica Russel" }).styled(.{ .width = 300, .automation_name = "Contacts", .h_align = .left }),
        out(ctx, "Screen readers will read this ListView as Contacts, while each item will be read using its respective text content."),
    });
    const name_image = demo(s, ctx, "", "name-image", &.{
        ctx.border(ctx.image(ctx.fmt("{s}SampleMedia/grapes.jpg", .{s.assets_base})).styled(.{
            .height = 150,
            .h_align = .left,
            .automation_name = "Grapes",
        }), .{}).styled(.{ .corner_radius_ref = Theme.ref("ControlCornerRadius") }),
        out(ctx, "The image above will be read out as Grapes. To navigate in Narrator through elements that aren't focusable, use Caps + Left/Right arrow."),
    });
    const label_slot = ctx.useRef(?*RefSlot, "sr-labeledby-slot", null);
    if (label_slot.value == null) label_slot.value = ctx.elementRef();
    const labeled_by = demo(s, ctx, "", "labeled-by", &.{
        ctx.ref(ctx.text("Searching Photos:").styled(.{ .apply_style = "BodyTextBlockStyle" }), label_slot.value.?),
        ctx.textBox("", null).styled(.{ .width = 200, .h_align = .left, .labeled_by_ref = label_slot.value.? }),
        out(ctx, "The TextBox above is labeled by the TextBlock through AutomationProperties.LabeledBy; Narrator reads it as Searching Photos."),
    });
    const desc_help = demoSource(s, ctx, sample_def.section(src_desc_help, "header"), "", &.{
        ctx.vstack(8, &.{
            ctx.checkBox("Clear cache on exit", null, null),
            ctx.text("Deletes all cached items when closing the browser. This includes cookies, images, and browsing history.").styled(.{ .foreground = .{ .theme = Theme.secondary_text } }),
        }),
        ctx.button("Cancel RSS subscriptions", null).styled(.{ .tool_tip = "Launch the cancellation wizard" }),
    }, sample_def.section(src_desc_help, "xaml"));
    const position = demoSource(s, ctx, sample_def.section(src_position, "header"), "", &.{
        ctx.text("Students").styled(body_strong),
        ctx.listView(&.{ "Nathan Quinn", "Jessica Lamber", "Carl Bond", "Jessica Russel" }),
        ctx.hstack(8, &.{ ctx.button("View", null), ctx.button("Rename", null), ctx.button("Delete", null) }),
    }, sample_def.section(src_position, "xaml"));
    const visual_tree = demoSource(s, ctx, sample_def.section(src_visual_tree, "header"), "", &.{
        ctx.hstack(0, &.{
            ctx.border(ctx.image(ctx.fmt("{s}SampleMedia/treetops.jpg", .{s.assets_base})).styled(.{ .height = 40, .v_align = .top }), .{}).styled(.{ .corner_radius_ref = Theme.ref("ControlCornerRadius") }),
            ctx.text("This is some demo text. The image on the right is just for decoration and serves no informational purpose. To prevent Narrator or other screen readers from reading out the image, we set the accessibility view to \"Raw\" which removes it from the content visual tree.").styled(.{
                .max_width = 400,
                .margin = .{ 8, -4, 0, 0 },
                .text_wrapping = .wrap_whole_words,
            }),
        }),
    }, sample_def.section(src_visual_tree, "xaml"));
    const landmarks = demo(s, ctx, "", "landmarks", &.{
        ctx.text("The sample below showcases landmarks. To navigate landmarks in Narrator, press D or Shift+D while in Scan mode.").styled(.{
            .apply_style = "CaptionTextBlockStyle",
            .h_align = .left,
            .text_wrapping = .wrap,
        }),
        ctx.gridTemplate("*", "200px * 200px", &.{
            ctx.vstack(8, &.{
                ctx.autoSuggestBox(.{ .placeholder_text = "Search" }),
                ctx.button("Open settings", null),
            }).styled(.{
                .padding = .{ 6, 6, 6, 6 },
                .background = .{ .theme = Theme.card_stroke },
                .corner_radius_ref = Theme.ref("ControlCornerRadius"),
                .landmark_type = .navigation,
                .automation_name = "Navigation",
            }).at(0, 0),
            ctx.text("Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris nisi ut aliquip ex ea commodo consequat. Duis aute irure dolor in reprehenderit in voluptate velit esse cillum dolore eu fugiat nulla pariatur. Excepteur sint occaecat cupidatat non proident, sunt in culpa qui officia deserunt mollit anim id est laborum").styled(.{
                .text_wrapping = .wrap_whole_words,
                .padding = .{ 6, 6, 6, 6 },
                .landmark_type = .main,
                .automation_name = "Main",
            }).at(0, 1),
            ctx.vstack(8, &.{
                ctx.text("Current viewers").styled(.{ .apply_style = "BodyStrongTextBlockStyle", .heading_level = 1 }),
                ctx.text("(No other users viewing)").styled(.{ .apply_style = "BodyTextBlockStyle", .font_style = .italic }),
            }).styled(.{
                .padding = .{ 6, 6, 6, 6 },
                .background = .{ .theme = Theme.card_stroke },
                .corner_radius_ref = Theme.ref("ControlCornerRadius"),
                .landmark_type = .search,
                .automation_name = "Current viewers",
            }).at(0, 2),
        }),
    });
    const h1: model.Style = .{ .font_size = 26, .heading_level = 1, .foreground = .{ .theme = Theme.primary_text } };
    const h2: model.Style = .{ .font_size = 22, .heading_level = 2, .foreground = .{ .theme = Theme.primary_text } };
    const h3: model.Style = .{ .font_size = 18, .heading_level = 3, .foreground = .{ .theme = Theme.primary_text } };
    const wrap_style: model.Style = .{ .text_wrapping = .wrap_whole_words, .foreground = .{ .theme = Theme.primary_text } };
    const headings = demo(s, ctx, "", "headings", &.{
        ctx.text("The sample below showcases headings. To navigate headings in Narrator, press H or Shift+H while in Scan mode.").styled(.{
            .apply_style = "CaptionTextBlockStyle",
            .h_align = .left,
            .text_wrapping = .wrap,
        }),
        ctx.vstack(0, &.{
            ctx.text("Lorem ipsums").styled(h1),
            ctx.text("Lorem ipsum").styled(h2),
            ctx.text("Lorem ipsum dolor sit amet, consectetur adipiscing elit. Pellentesque feugiat velit pulvinar, vehicula nisi at, molestie risus. Duis consequat auctor libero vitae consectetur. Nullam efficitur euismod lacinia.").styled(wrap_style),
            ctx.text("Cat ipsum").styled(h2),
            ctx.text("Standard").styled(h3),
            ctx.text("Mice litter kitter kitty litty little kitten big roar roar feed me but i will ruin the couch with my claws and hunt by meowing loudly at 5am next to human.").styled(wrap_style),
            ctx.text("Cat breeds").styled(h3),
            ctx.text("Tabby abyssinian for jaguar. Thai russian blue and ragdoll, ocicat. Mouser puma so american bobtail for donskoy balinese . Scottish fold manx so siamese.").styled(wrap_style),
            ctx.text("Bacon ipsum").styled(h2),
            ctx.text("Bacon ipsum dolor amet meatball nulla labore, tempor sirloin chicken frankfurter tail drumstick ex cupim ground round.").styled(wrap_style),
        }).styled(.{ .max_width = 500, .h_align = .left }),
    }).styled(.{ .h_align = .left });
    const groups = demo(s, ctx, "", "groups", &.{
        ctx.text("The sample below groups items using accessible names. Screen readers will read this as users navigate between different groups. To force read the current context in Narrator, press Caps+/.").styled(.{ .apply_style = "CaptionTextBlockStyle" }),
        ctx.text("Note how Narrator reads 'My albums' or 'Shared with me' if you tab between the ListViews, and reads the additional context 'Album browser' when Caps+/ is pressed.").styled(.{ .apply_style = "CaptionTextBlockStyle" }),
        ctx.vstack(0, &.{
            ctx.vstack(0, &.{ ctx.text("My albums").styled(body_strong), ctx.listView(&.{ "Trip to Redmond", "Visiting Ben" }).styled(.{ .automation_name = "My albums" }) }),
            ctx.vstack(0, &.{ ctx.text("Shared with me").styled(body_strong), ctx.listView(&.{ "Valeria's cat", "Paul's winter vacation", "Cool street photography" }).styled(.{ .automation_name = "Shared with me" }) }),
        }).styled(.{ .automation_name = "Album browser" }),
    });
    return model.pageAs(Msg, ctx, s, "Screen Reader", "", &.{
        rich(ctx, "sr-intro", &p_intro),
        heading(ctx, "Accessible names", subtitle),
        rich(ctx, "sr-names", &p_names),
        heading(ctx, "Getting an accessible name automatically", body_strong),
        rich(ctx, "sr-name-auto", &p_name_auto),
        name_from_content,
        name_from_header,
        heading(ctx, "Setting an accessible name manually", body_strong),
        rich(ctx, "sr-manual", &p_manual),
        name_list,
        name_image,
        heading(ctx, "Using another control to provide an accessible name", body_strong),
        rich(ctx, "sr-labeled", &p_labeled),
        labeled_by,
        heading(ctx, "Common accessibility properties", subtitle),
        rich(ctx, "sr-common", &p_common),
        desc_help,
        position,
        heading(ctx, "Visual tree", subtitle),
        rich(ctx, "sr-visual", &p_visual),
        visual_tree,
        heading(ctx, "Landmarks and headings", subtitle),
        rich(ctx, "sr-landmarks-intro", &p_landmarks_intro),
        heading(ctx, "Landmarks", body_strong),
        rich(ctx, "sr-landmarks", &p_landmarks),
        landmarks,
        heading(ctx, "Headings", body_strong),
        rich(ctx, "sr-headings", &p_headings),
        headings,
        heading(ctx, "Associating smaller groups of controls", body_strong),
        rich(ctx, "sr-groups", &p_groups),
        groups,
    }, wrap);
}
