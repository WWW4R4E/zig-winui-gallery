const zw = @import("zig_winui_reactor");
const Brush = zw.ui.view.Brush;

pub fn th(comptime key: []const u8) Brush {
    return .{ .theme = .{ .key = key } };
}
pub fn solid(comptime rgb: u32) Brush {
    return .{ .solid = 0xFF000000 | rgb };
}

pub const Backdrop = enum { none, acrylic, mica, mica_alt };

pub const Tile = struct {
    key: []const u8 = "",
    name: []const u8 = "",
    expl: []const u8 = "",
    bg: ?Brush = null,
    fg: Brush = th("TextFillColorPrimaryBrush"),
    sep: bool = true,
    col2: bool = false,
    backdrop: Backdrop = .none,
    comment: bool = false,
};

pub const TileGrid = struct {
    columns: u8,
    tiles: []const Tile,
};

pub const Demo = enum {
    aa,
    aa_accent,
    aa_on_accent,
    button_text,
    button_accent,
    toggle_switch,
    slider,
    scroll_bar,
    subtle_fill,
    on_image,
    card_default,
    card_smoke,
    layer,
    layer_acrylic,
    layer_mica_alt,
    solid_background,
    mica_background,
    acrylic_background,
    accent_acrylic_background,
    card_stroke,
    elevation_border,
    surface_stroke,
    divider_stroke,
    focus_stroke,
    info_bar_error,
    none,
};

pub const Example = struct {
    title: []const u8,
    description: []const u8,
    bg: Brush = th("SolidBackgroundFillColorQuarternaryBrush"),
    fg: Brush = th("TextFillColorPrimaryBrush"),
    demo: Demo = .none,
    grids: []const TileGrid,
};

pub const Section = struct {
    title: []const u8,
    examples: []const Example = &.{},
    high_contrast: bool = false,
};

const text_section = Section{
    .title = "Text",
    .examples = &.{
        .{
            .title = "Text",
            .description = "For UI labels and static text.",
            .demo = .aa,
            .grids = &.{.{
                .columns = 4,
                .tiles = &.{
                    .{ .bg = th("TextFillColorPrimaryBrush"), .fg = th("TextOnAccentFillColorPrimaryBrush"), .name = "Text / Primary", .key = "TextFillColorPrimaryBrush", .expl = "Rest or Hover", .sep = false },
                    .{ .bg = th("TextFillColorSecondaryBrush"), .fg = th("TextOnAccentFillColorPrimaryBrush"), .name = "Text / Secondary", .key = "TextFillColorSecondaryBrush", .expl = "Rest or Hover", .sep = false },
                    .{ .bg = th("TextFillColorTertiaryBrush"), .fg = th("TextOnAccentFillColorPrimaryBrush"), .name = "Text / Tertiary", .key = "TextFillColorTertiaryBrush", .expl = "Pressed only (not accessible)", .sep = false },
                    .{ .bg = th("TextFillColorDisabledBrush"), .fg = th("TextFillColorPrimaryBrush"), .name = "Text / Disabled", .key = "TextFillColorDisabledBrush", .expl = "Disabled only (not accessible)", .sep = false },
                },
            }},
        },
        .{
            .title = "Accent Text",
            .description = "Recommended for links.",
            .demo = .aa_accent,
            .grids = &.{.{
                .columns = 4,
                .tiles = &.{
                    .{ .bg = th("AccentTextFillColorPrimaryBrush"), .fg = th("TextOnAccentFillColorPrimaryBrush"), .name = "Accent Text / Primary", .key = "AccentTextFillColorPrimaryBrush", .expl = "Rest or Hover", .sep = false },
                    .{ .bg = th("AccentTextFillColorSecondaryBrush"), .fg = th("TextOnAccentFillColorPrimaryBrush"), .name = "Accent Text / Secondary", .key = "AccentTextFillColorSecondaryBrush", .expl = "Rest or Hover", .sep = false },
                    .{ .bg = th("AccentTextFillColorTertiaryBrush"), .fg = th("TextOnAccentFillColorPrimaryBrush"), .name = "Accent Text / Tertiary", .key = "AccentTextFillColorTertiaryBrush", .expl = "Pressed only (not accessible)", .sep = false },
                    .{ .bg = th("AccentTextFillColorDisabledBrush"), .fg = th("TextFillColorPrimaryBrush"), .name = "Accent Text / Disabled", .key = "AccentTextFillColorDisabledBrush", .expl = "Disabled only (not accessible)", .sep = false },
                },
            }},
        },
        .{
            .title = "Text On Accent",
            .description = "Used for text on accent colored controls or fills.",
            .bg = th("AccentFillColorDefaultBrush"),
            .fg = th("TextOnAccentFillColorPrimaryBrush"),
            .demo = .aa_on_accent,
            .grids = &.{
                .{ .columns = 2, .tiles = &.{
                    .{ .bg = th("TextOnAccentFillColorPrimaryBrush"), .fg = th("TextFillColorPrimaryBrush"), .name = "Text on Accent / Primary", .key = "TextOnAccentFillColorPrimaryBrush", .expl = "Rest or Hover", .sep = true },
                    .{ .bg = th("TextOnAccentFillColorSecondaryBrush"), .fg = th("TextFillColorPrimaryBrush"), .name = "Text on Accent / Secondary", .key = "TextOnAccentFillColorSecondaryBrush", .expl = "Pressed only (not accessible)", .sep = false, .col2 = true },
                } },
                .{ .columns = 2, .tiles = &.{
                    .{ .bg = th("TextOnAccentFillColorDisabledBrush"), .fg = .{ .solid = 0xFF000000 }, .name = "Text on Accent / Disabled", .key = "TextOnAccentFillColorDisabledBrush", .expl = "Disabled only (not accessible)", .sep = true },
                    .{ .bg = th("TextOnAccentFillColorSelectedTextBrush"), .fg = .{ .solid = 0xFF000000 }, .name = "Text on Accent / Selected Text", .key = "TextOnAccentFillColorSelectedTextBrush", .expl = "For highlighted text in text entry experiences", .sep = false, .col2 = true },
                } },
            },
        },
    },
};

const fill_section = Section{
    .title = "Fill",
    .examples = &.{
        .{
            .title = "Control Fill",
            .description = "Fill used for standard controls.",
            .demo = .button_text,
            .grids = &.{
                .{ .columns = 4, .tiles = &.{
                    .{ .bg = th("ControlFillColorDefaultBrush"), .name = "Control / Default", .key = "ControlFillColorDefaultBrush", .expl = "Rest", .sep = false },
                    .{ .bg = th("ControlFillColorSecondaryBrush"), .name = "Control / Secondary", .key = "ControlFillColorSecondaryBrush", .expl = "Hover", .sep = false },
                    .{ .bg = th("ControlFillColorTertiaryBrush"), .name = "Control / Tertiary", .key = "ControlFillColorTertiaryBrush", .expl = "Pressed", .sep = false },
                    .{ .bg = th("ControlFillColorQuarternaryBrush"), .name = "Control / Quartenary", .key = "ControlFillColorQuarternaryBrush", .expl = "Rest (Pill Button control)", .sep = false },
                } },
                .{ .columns = 3, .tiles = &.{
                    .{ .bg = th("ControlFillColorDisabledBrush"), .name = "Control / Disabled", .key = "ControlFillColorDisabledBrush", .expl = "Disabled", .sep = true },
                    .{ .bg = th("ControlFillColorTransparentBrush"), .name = "Control / Transparent", .key = "ControlFillColorTransparentBrush", .expl = "Rest", .sep = true },
                    .{ .bg = th("ControlFillColorInputActiveBrush"), .name = "Control / Input Active", .key = "ControlFillColorInputActiveBrush", .expl = "Active/focused text input fields", .sep = false },
                } },
            },
        },
        .{
            .title = "Control Alt Fill",
            .description = "Fill used for the 'off' states of toggle controls.",
            .demo = .toggle_switch,
            .grids = &.{
                .{ .columns = 3, .tiles = &.{
                    .{ .bg = th("ControlAltFillColorTransparentBrush"), .name = "Control Alt / Transparent", .key = "ControlAltFillColorTransparentBrush", .sep = true },
                    .{ .bg = th("ControlAltFillColorSecondaryBrush"), .name = "Control Alt / Secondary", .key = "ControlAltFillColorSecondaryBrush", .expl = "Rest", .sep = true },
                    .{ .bg = th("ControlAltFillColorTertiaryBrush"), .name = "Control Alt / Tertiary", .key = "ControlAltFillColorTertiaryBrush", .expl = "Hover", .sep = false },
                } },
                .{ .columns = 2, .tiles = &.{
                    .{ .bg = th("ControlAltFillColorQuarternaryBrush"), .name = "Control Alt / Quarternary", .key = "ControlAltFillColorQuarternaryBrush", .expl = "Pressed", .sep = true },
                    .{ .bg = th("ControlAltFillColorDisabledBrush"), .name = "Control Alt / Disabled", .key = "ControlAltFillColorDisabledBrush", .expl = "Disabled", .sep = false },
                } },
            },
        },
        .{
            .title = "Neutral Solid",
            .description = "Fills used for Sliders thumb control to cover the track beneath it.",
            .demo = .slider,
            .grids = &.{.{ .columns = 1, .tiles = &.{
                .{ .bg = th("ControlSolidFillColorDefaultBrush"), .name = "Control Solid / Default", .key = "ControlSolidFillColorDefaultBrush", .expl = "Rest", .sep = false },
            } }},
        },
        .{
            .title = "Neutral Strong",
            .description = "Used for controls that must meet contrast ratio requirements of 3:1.",
            .demo = .scroll_bar,
            .grids = &.{.{ .columns = 2, .tiles = &.{
                .{ .bg = th("ControlStrongFillColorDefaultBrush"), .fg = th("TextFillColorInverseBrush"), .name = "Control Strong / Default", .key = "ControlStrongFillColorDefaultBrush", .expl = "Rest or hover", .sep = true },
                .{ .bg = th("ControlStrongFillColorDisabledBrush"), .fg = th("TextFillColorPrimary"), .name = "Control Strong / Disabled", .key = "ControlStrongFillColorDisabledBrush", .expl = "Disabled only (not accessible)", .sep = false, .col2 = true },
            } }},
        },
        .{
            .title = "Subtle Fill",
            .description = "Used for list items and fills that are transparent at rest and appear upon interaction.",
            .demo = .subtle_fill,
            .grids = &.{.{ .columns = 4, .tiles = &.{
                .{ .bg = th("SubtleFillColorTransparentBrush"), .fg = th("TextFillColorPrimary"), .name = "Subtle / Transparent ", .key = "SubtleFillColorTransparentBrush", .expl = "Rest", .sep = true },
                .{ .bg = th("SubtleFillColorSecondaryBrush"), .fg = th("TextFillColorPrimary"), .name = "Subtle / Secondary", .key = "SubtleFillColorSecondaryBrush", .expl = "Hover", .sep = true },
                .{ .bg = th("SubtleFillColorTertiaryBrush"), .fg = th("TextFillColorPrimary"), .name = "Subtle / Tertiary ", .key = "SubtleFillColorTertiaryBrush", .expl = "Pressed", .sep = true },
                .{ .bg = th("SubtleFillColorDisabledBrush"), .fg = th("TextFillColorPrimary"), .name = "Subtle / Disabled", .key = "SubtleFillColorDisabledBrush", .expl = "Disabled only (not accessible)", .sep = false },
            } }},
        },
        .{
            .title = "Control On Image Fill",
            .description = "Used for controls living on top of imagery.",
            .demo = .on_image,
            .grids = &.{.{ .columns = 4, .tiles = &.{
                .{ .bg = th("ControlOnImageFillColorDefaultBrush"), .fg = th("TextFillColorPrimary"), .name = "Control On Image Fill Default", .key = "ControlOnImageFillColorDefaultBrush", .expl = "Rest", .sep = true },
                .{ .bg = th("ControlOnImageFillColorSecondaryBrush"), .fg = th("TextFillColorPrimary"), .name = "Control On Image Fill Secondary", .key = "ControlOnImageFillColorSecondaryBrush", .expl = "Hover", .sep = true },
                .{ .bg = th("ControlOnImageFillColorTertiaryBrush"), .fg = th("TextFillColorPrimary"), .name = "Control On Image Fill Tertiary", .key = "ControlOnImageFillColorTertiaryBrush", .expl = "Pressed", .sep = true },
                .{ .bg = th("ControlOnImageFillColorDisabledBrush"), .fg = th("TextFillColorPrimary"), .name = "Control On Image Fill Disabled", .key = "ControlOnImageFillColorDisabledBrush", .expl = "Disabled only (not accessible)", .sep = false },
            } }},
        },
        .{
            .title = "Accent Fill",
            .description = "Used for accent fills on controls.",
            .demo = .button_accent,
            .grids = &.{
                .{ .columns = 3, .tiles = &.{
                    .{ .bg = th("AccentFillColorDefaultBrush"), .fg = th("TextOnAccentFillColorDefaultBrush"), .name = "Accent / Default", .key = "AccentFillColorDefaultBrush", .expl = "Rest", .sep = false },
                    .{ .bg = th("AccentFillColorSecondaryBrush"), .fg = th("TextOnAccentFillColorDefaultBrush"), .name = "Accent / Secondary", .key = "AccentFillColorSecondaryBrush", .expl = "Hover", .sep = false },
                    .{ .bg = th("AccentFillColorTertiaryBrush"), .fg = th("TextOnAccentFillColorDefaultBrush"), .name = "Accent / Tertiary", .key = "AccentFillColorTertiaryBrush", .expl = "Pressed", .sep = false },
                } },
                .{ .columns = 2, .tiles = &.{
                    .{ .bg = th("AccentFillColorDisabledBrush"), .name = "Accent / Disabled", .key = "AccentFillColorDisabledBrush", .expl = "Disabled", .sep = false },
                    .{ .bg = th("AccentFillColorSelectedTextBackgroundBrush"), .fg = th("TextOnAccentFillColorDefaultBrush"), .name = "Accent / Selected Text Background", .key = "AccentFillColorSelectedTextBackgroundBrush", .expl = "Highighted/selected text background", .sep = false },
                } },
            },
        },
    },
};

const stroke_section = Section{
    .title = "Stroke",
    .examples = &.{
        .{
            .title = "Card Stroke",
            .description = "Used for card and layer colors.",
            .demo = .card_stroke,
            .grids = &.{.{ .columns = 2, .tiles = &.{
                .{ .bg = th("CardStrokeColorDefaultBrush"), .name = "Card Stroke / Default", .key = "CardStrokeColorDefaultBrush", .expl = "Card layer and strokes", .sep = true },
                .{ .bg = th("CardStrokeColorDefaultSolidBrush"), .name = "Card Stroke / Default Solid", .key = "CardStrokeColorDefaultSolidBrush", .expl = "Solid equivalent of Card Stroke / Default. Used in command bar for expanded states", .sep = false },
            } }},
        },
        .{
            .title = "Control Elevation (gradient strokes)",
            .description = "Used for standard control strokes and stroke states.",
            .demo = .elevation_border,
            .grids = &.{
                .{ .columns = 3, .tiles = &.{
                    .{ .bg = th("ControlElevationBorderBrush"), .name = "Control / Border", .key = "ControlElevationBorderBrush", .expl = "Rest", .sep = true },
                    .{ .bg = th("CircleElevationBorderBrush"), .name = "Circle / Border", .key = "CircleElevationBorderBrush", .expl = "Rest", .sep = true },
                    .{ .bg = th("TextControlElevationBorderBrush"), .name = "Text Control / Border", .key = "TextControlElevationBorderBrush", .expl = "Rest", .sep = false },
                } },
                .{ .columns = 2, .tiles = &.{
                    .{ .bg = th("TextControlElevationBorderFocusedBrush"), .name = "Text Control / Border Focused", .key = "TextControlElevationBorderFocusedBrush", .expl = "Active text fields", .sep = true },
                    .{ .bg = th("AccentControlElevationBorderBrush"), .name = "Accent Control / Border", .key = "AccentControlElevationBorderBrush", .expl = "Rest", .sep = false },
                } },
            },
        },
        .{
            .title = "Control Stroke",
            .description = "Used for gradient stops in elevation borders, and for control states.",
            .demo = .button_text,
            .grids = &.{
                .{ .columns = 4, .tiles = &.{
                    .{ .bg = th("ControlStrokeColorDefaultBrush"), .name = "Control Stroke / Default", .key = "ControlStrokeColorDefaultBrush", .expl = "Used in Control Elevation Brushes. Pressed or Disabled", .sep = true },
                    .{ .bg = th("ControlStrokeColorSecondaryBrush"), .name = "Control Stroke / Secondary", .key = "ControlStrokeColorSecondaryBrush", .expl = "Used in Control Elevation Brushes", .sep = true },
                    .{ .bg = th("ControlStrokeColorOnAccentDefaultBrush"), .name = "Control Stroke / On Accent Default", .key = "ControlStrokeColorOnAccentDefaultBrush", .expl = "Used in Control Elevation Brushes. Pressed or Disabled", .sep = true },
                    .{ .bg = th("ControlStrokeColorOnAccentSecondaryBrush"), .name = "Control Stroke / On Accent Secondary", .key = "ControlStrokeColorOnAccentSecondaryBrush", .expl = "Used in Control Elevation Brushes", .sep = false },
                } },
                .{ .columns = 3, .tiles = &.{
                    .{ .bg = th("ControlStrokeColorOnAccentTertiaryBrush"), .name = "Control Stroke / On Accent Tertiary", .key = "ControlStrokeColorOnAccentTertiaryBrush", .expl = "Linework on Accent controls, ie: dividers", .sep = true },
                    .{ .bg = th("ControlStrokeColorOnAccentDisabledBrush"), .name = "Control Stroke / On Accent Disabled", .key = "ControlStrokeColorOnAccentDisabledBrush", .expl = "Disabled", .sep = true },
                    .{ .bg = th("ControlStrokeColorForStrongFillWhenOnImageBrush"), .name = "Control Stroke / For Strong Fill When On Image", .key = "ControlStrokeColorForStrongFillWhenOnImageBrush", .expl = "When used with a 'strong' fill color, ensures a 3:1 contrast on any background", .sep = false },
                } },
            },
        },
        .{
            .title = "Control Strong Stroke",
            .description = "Used for control strokes that must meet contrast ratio requirements of 3:1.",
            .demo = .toggle_switch,
            .grids = &.{.{ .columns = 2, .tiles = &.{
                .{ .bg = th("ControlStrongStrokeColorDefaultBrush"), .fg = th("TextFillColorInverseBrush"), .name = "Control Strong Stroke / Default", .key = "ControlStrongStrokeColorDefaultBrush", .expl = "3:1 control border", .sep = true },
                .{ .bg = th("ControlStrongStrokeColorDisabledBrush"), .name = "Control Strong Stroke / Disabled", .key = "ControlStrongStrokeColorDisabledBrush", .expl = "Disabled", .sep = false, .col2 = true },
            } }},
        },
        .{
            .title = "Surface Stroke",
            .description = "Used for strokes on background surfaces, ie: flyouts, windows, dialogs.",
            .demo = .surface_stroke,
            .grids = &.{.{ .columns = 2, .tiles = &.{
                .{ .bg = th("SurfaceStrokeColorDefaultBrush"), .name = "Surface Stroke / Default", .key = "SurfaceStrokeColorDefaultBrush", .expl = "Window and dialog borders, theme inverse", .sep = true },
                .{ .bg = th("SurfaceStrokeColorFlyoutBrush"), .name = "Surface Stroke / Flyout", .key = "SurfaceStrokeColorFlyoutBrush", .expl = "Control flyouts, always dark", .sep = false, .col2 = true },
            } }},
        },
        .{
            .title = "Divider Stroke",
            .description = "Used for divider and graphic lines.",
            .demo = .divider_stroke,
            .grids = &.{.{ .columns = 1, .tiles = &.{
                .{ .bg = th("DividerStrokeColorDefaultBrush"), .fg = th("TextFillColorPrimary"), .name = "Divider Stroke / Default", .key = "DividerStrokeColorDefaultBrush", .expl = "Content dividers", .sep = false },
            } }},
        },
        .{
            .title = "Focus Stroke",
            .description = "Used for divider and graphic lines. Theme inverse; dark in light theme and light in dark theme.",
            .demo = .focus_stroke,
            .grids = &.{.{ .columns = 2, .tiles = &.{
                .{ .bg = th("FocusStrokeColorOuterBrush"), .fg = th("TextFillColorInverseBrush"), .name = "Focus / Outer", .key = "FocusStrokeColorOuterBrush", .expl = "Outer stroke color", .sep = true },
                .{ .bg = th("FocusStrokeColorInnerBrush"), .name = "Focus / Inner", .key = "FocusStrokeColorInnerBrush", .expl = "Inner stroke color", .sep = false },
            } }},
        },
    },
};

const background_section = Section{
    .title = "Background",
    .examples = &.{
        .{
            .title = "Card Background",
            .description = "Used to create 'cards' - content blocks that live on page and layer backgrounds.",
            .demo = .card_default,
            .grids = &.{.{ .columns = 3, .tiles = &.{
                .{ .bg = th("CardBackgroundFillColorDefaultBrush"), .name = "Card Background / Default", .key = "CardBackgroundFillColorDefaultBrush", .expl = "Default card color", .sep = true },
                .{ .bg = th("CardBackgroundFillColorSecondaryBrush"), .name = "Card Background / Secondary", .key = "CardBackgroundFillColorSecondaryBrush", .expl = "Alternate card color: slightly darker", .sep = true },
                .{ .bg = th("CardBackgroundFillColorTertiaryBrush"), .name = "Card Background / Tertiary", .key = "CardBackgroundFillColorTertiaryBrush", .expl = "Default card hover and pressed color", .sep = false },
            } }},
        },
        .{
            .title = "Smoke Background",
            .description = "Used over windows and desktop to block them out as inaccessible.",
            .bg = th("SmokeFillColorDefaultBrush"),
            .demo = .card_smoke,
            .grids = &.{.{ .columns = 1, .tiles = &.{
                .{ .bg = th("SmokeFillColorDefaultBrush"), .name = "Smoke / Default", .key = "SmokeFillColorDefaultBrush", .expl = "Dims the background behind dialogs", .sep = false },
            } }},
        },
        .{
            .title = "Layer",
            .description = "Used on background colors of any material to create layering.",
            .demo = .layer,
            .grids = &.{.{ .columns = 2, .tiles = &.{
                .{ .bg = th("LayerFillColorDefaultBrush"), .name = "Layer / Default", .key = "LayerFillColorDefaultBrush", .expl = "Content layer color", .sep = true },
                .{ .bg = th("LayerFillColorAltBrush"), .name = "Layer / Alt", .key = "LayerFillColorAltBrush", .expl = "Alternate content layer color", .sep = false },
            } }},
        },
        .{
            .title = "Layer on Acrylic",
            .description = "Used on background colors of any material to create layering.",
            .demo = .layer_acrylic,
            .grids = &.{.{ .columns = 1, .tiles = &.{
                .{ .bg = th("LayerOnAcrylicFillColorDefaultBrush"), .name = "Layer On Acrylic / Default", .key = "LayerOnAcrylicFillColorDefaultBrush", .expl = "Content layer color on acrylic surfaces", .sep = false, .backdrop = .acrylic },
            } }},
        },
        .{
            .title = "Layer on Mica Base Alt",
            .description = "Used for fills on Tab control.",
            .demo = .layer_mica_alt,
            .grids = &.{
                .{ .columns = 2, .tiles = &.{
                    .{ .bg = th("LayerOnMicaBaseAltFillColorDefaultBrush"), .fg = th("TextFillColorPrimary"), .name = "Layer On Mica Base Alt / Default", .key = "LayerOnMicaBaseAltFillColorDefaultBrush", .expl = "Active Tab Rest, Content layer", .sep = true, .backdrop = .mica_alt },
                    .{ .bg = th("LayerOnMicaBaseAltFillColorTertiaryBrush"), .fg = th("TextFillColorPrimary"), .name = "Layer On Mica Base Alt / Tertiary", .key = "LayerOnMicaBaseAltFillColorTertiaryBrush", .expl = "Active Tab Drag", .sep = false, .backdrop = .mica_alt },
                } },
                .{ .columns = 2, .tiles = &.{
                    .{ .bg = th("LayerOnMicaBaseAltFillColorTransparentBrush"), .fg = th("TextFillColorPrimary"), .name = "Layer On Mica Base Alt / Transparent", .key = "LayerOnMicaBaseAltFillColorTransparentBrush", .expl = "Inactive Tab Rest", .sep = true, .backdrop = .mica_alt },
                    .{ .bg = th("LayerOnMicaBaseAltFillColorSecondaryBrush"), .fg = th("TextFillColorPrimary"), .name = "Layer On Mica Base Alt / Secondary", .key = "LayerOnMicaBaseAltFillColorSecondaryBrush", .expl = "Inactive Tab Hover", .sep = false, .backdrop = .mica_alt },
                } },
            },
        },
        .{
            .title = "Solid Background",
            .description = "Solid background colors to place layers, cards or controls on.",
            .demo = .solid_background,
            .grids = &.{
                .{ .columns = 4, .tiles = &.{
                    .{ .bg = th("SolidBackgroundFillColorBaseBrush"), .fg = th("TextFillColorPrimary"), .name = "Solid Background / Base", .key = "SolidBackgroundFillColorBaseBrush", .expl = "Used for the bottom most layer of an experience", .sep = true },
                    .{ .bg = th("SolidBackgroundFillColorBaseAltBrush"), .fg = th("TextFillColorPrimary"), .name = "Solid Background / Base Alt", .key = "SolidBackgroundFillColorBaseAltBrush", .expl = "Used for the bottom most layer of an experience", .sep = true },
                    .{ .bg = th("SolidBackgroundFillColorSecondaryBrush"), .fg = th("TextFillColorPrimary"), .name = "Solid Background / Secondary", .key = "SolidBackgroundFillColorSecondaryBrush", .expl = "Alternate base color for those who need a darker background color", .sep = true },
                    .{ .bg = th("SolidBackgroundFillColorTertiaryBrush"), .fg = th("TextFillColorPrimary"), .name = "Solid Background / Tertiary", .key = "SolidBackgroundFillColorTertiaryBrush", .expl = "Content layer color", .sep = false },
                } },
                .{ .columns = 3, .tiles = &.{
                    .{ .bg = th("SolidBackgroundFillColorQuarternaryBrush"), .fg = th("TextFillColorPrimary"), .name = "Solid Background / Quarternary", .key = "SolidBackgroundFillColorQuarternaryBrush", .expl = "Alt content layer color", .sep = true },
                    .{ .bg = th("SolidBackgroundFillColorQuinaryBrush"), .fg = th("TextFillColorPrimary"), .name = "Solid Background / Quinary", .key = "SolidBackgroundFillColorQuinaryBrush", .expl = "Used for solid default card colors", .sep = true },
                    .{ .bg = th("SolidBackgroundFillColorSenaryBrush"), .fg = th("TextFillColorPrimary"), .name = "Solid Background / Senary", .key = "SolidBackgroundFillColorSenaryBrush", .expl = "Used for solid default card colors", .sep = false },
                } },
            },
        },
        .{
            .title = "Mica Background",
            .description = "Mica background colors to place layers, cards, or controls on.",
            .demo = .mica_background,
            .grids = &.{.{ .columns = 2, .tiles = &.{
                .{ .name = "Mica Background / Base", .expl = "Used for the bottom most layer of an experience", .sep = true, .backdrop = .mica, .comment = true },
                .{ .name = "Mica Background / Base Alt", .expl = "Default tab band background color", .sep = false, .backdrop = .mica_alt, .comment = true },
            } }},
        },
        .{
            .title = "Acrylic Background",
            .description = "Acrylic background colors to place layers, cards, or controls on.",
            .demo = .acrylic_background,
            .grids = &.{.{ .columns = 2, .tiles = &.{
                .{ .bg = th("AcrylicBackgroundFillColorBaseBrush"), .name = "Acrylic Background / Base", .key = "AcrylicBackgroundFillColorBaseBrush", .expl = "Used for the bottom most layer of an acrylic surface only when the surface will use layers", .sep = true, .backdrop = .acrylic },
                .{ .bg = th("AcrylicBackgroundFillColorDefaultBrush"), .name = "Acrylic Background / Default", .key = "AcrylicBackgroundFillColorDefaultBrush", .expl = "Default acrylic recipe used for control flyouts and surfaces that live with in the context of an app", .sep = false, .backdrop = .acrylic },
            } }},
        },
        .{
            .title = "Accent Acrylic Background",
            .description = "Acrylic background colors to place layers, cards, or controls on.",
            .demo = .accent_acrylic_background,
            .grids = &.{.{
                .columns = 2,
                .tiles = &.{
                    .{ .bg = th("AccentAcrylicBackgroundFillColorBaseBrush"), .name = "Accent Acrylic Background / Base", .key = "AccentAcrylicBackgroundFillColorBaseBrush", .expl = "Used for the bottom most layer of an acrylic surface only when the surface will use layers", .sep = true },
                    .{ .bg = th("AccentAcrylicBackgroundFillColorDefaultBrush"), .name = "Accent Acrylic Background / Default", .key = "AccentAcrylicBackgroundFillColorDefaultBrush", .expl = "Default acrylic recipe used for control flyouts and surfaces that live with in the context of an app", .sep = false },
                },
            }},
        },
    },
};

const signal_section = Section{
    .title = "Signal",
    .examples = &.{.{
        .title = "System",
        .description = "Used for accent fills on controls.",
        .demo = .info_bar_error,
        .grids = &.{
            .{ .columns = 3, .tiles = &.{
                .{ .bg = th("SystemFillColorSuccessBrush"), .fg = th("TextFillColorInverseBrush"), .name = "System / Success", .key = "SystemFillColorSuccessBrush", .expl = "Badge", .sep = false },
                .{ .bg = th("SystemFillColorCautionBrush"), .fg = th("TextFillColorInverseBrush"), .name = "System / Caution", .key = "SystemFillColorCautionBrush", .expl = "Badge", .sep = false },
                .{ .bg = th("SystemFillColorCriticalBrush"), .fg = th("TextFillColorInverseBrush"), .name = "System / Critical", .key = "SystemFillColorCriticalBrush", .expl = "Badge", .sep = false },
            } },
            .{ .columns = 3, .tiles = &.{
                .{ .bg = th("SystemFillColorSuccessBackgroundBrush"), .name = "System / Success Background", .key = "SystemFillColorSuccessBackgroundBrush", .expl = "Infobar Background", .sep = false },
                .{ .bg = th("SystemFillColorCautionBackgroundBrush"), .name = "System / Caution Background", .key = "SystemFillColorCautionBackgroundBrush", .expl = "Infobar Background", .sep = false },
                .{ .bg = th("SystemFillColorCriticalBackgroundBrush"), .name = "System / Critical Background", .key = "SystemFillColorCriticalBackgroundBrush", .expl = "Infobar Background", .sep = false },
            } },
            .{ .columns = 3, .tiles = &.{
                .{ .bg = th("SystemFillColorAttentionBrush"), .fg = th("TextFillColorInverseBrush"), .name = "System / Attention", .key = "SystemFillColorAttentionBrush", .expl = "Badge", .sep = false },
                .{ .bg = th("SystemFillColorNeutralBrush"), .fg = th("TextFillColorInverseBrush"), .name = "System / Neutral", .key = "SystemFillColorNeutralBrush", .expl = "Badge", .sep = true },
                .{ .bg = th("SystemFillColorSolidNeutralBrush"), .fg = th("TextFillColorInverseBrush"), .name = "System / Solid Neutral", .key = "SystemFillColorSolidNeutralBrush", .expl = "Neutral badges over content", .sep = false },
            } },
            .{ .columns = 3, .tiles = &.{
                .{ .bg = th("SystemFillColorAttentionBackgroundBrush"), .name = "System / Attention Background", .key = "SystemFillColorAttentionBackgroundBrush", .expl = "Infobar Background", .sep = true },
                .{ .bg = th("SystemFillColorNeutralBackgroundBrush"), .name = "System / Neutral Background", .key = "SystemFillColorNeutralBackgroundBrush", .expl = "Infobar Background", .sep = true },
                .{ .bg = th("SystemFillColorSolidNeutralBackgroundBrush"), .name = "System / Solid Neutral Background", .key = "SystemFillColorSolidNeutralBackgroundBrush", .expl = "Neutral badges over content", .sep = false },
            } },
            .{ .columns = 1, .tiles = &.{
                .{ .bg = th("SystemFillColorSolidAttentionBackgroundBrush"), .name = "System / Solid Attention Background", .key = "SystemFillColorSolidAttentionBackgroundBrush", .sep = false, .col2 = true },
            } },
        },
    }},
};

const hc_names = [_][]const u8{
    "Window Text Color",
    "Window Color",
    "Highlight Text Color",
    "Highlight Color",
    "Button Text Color",
    "Button Face Color",
    "Hotlight Color",
    "Gray Text Color / Disabled",
};
const hc_keys = [_][]const u8{
    "SystemColorWindowTextColor",
    "SystemColorWindowColor",
    "SystemColorHighlightTextColor",
    "SystemColorHighlightColor",
    "SystemColorButtonTextColor",
    "SystemColorButtonFaceColor",
    "SystemColorHotlightColor",
    "SystemColorGrayTextColor",
};
const hc_expls = [_][]const u8{
    "Foreground / Text color for Headings, body copy, lists, placeholder text, app and window borders, any UI that can't be interacted with",
    "Background of pages, panes, popups, and windows",
    "Foreground color for text or UI that is selected, interacted with (hover, pressed), or in progress",
    "Background or accent color for UI that is selected, interacted with (hover, pressed), or in progress",
    "Foreground color for buttons and any UI that can be interacted with",
    "Background color for buttons and any UI that can be interacted with",
    "Foreground / Text color for hyperlink text",
    "Foreground / Text color for Inactive (disabled) UI",
};

pub const HcTheme = struct {
    name: []const u8,
    top_margin: f32,
    grid: TileGrid,
};

fn hcTiles(bgs: [8]u32, fgs: [8]u32) [8]Tile {
    var out: [8]Tile = undefined;
    for (0..8) |i| {
        out[i] = .{
            .bg = .{ .solid = 0xFF000000 | bgs[i] },
            .fg = .{ .solid = 0xFF000000 | fgs[i] },
            .key = hc_keys[i],
            .name = hc_names[i],
            .expl = hc_expls[i],
            .sep = false,
        };
    }
    return out;
}

const hc_aquatic = hcTiles(.{ 0xFFFFFF, 0x202020, 0x263B50, 0x8EE3F0, 0xFFFFFF, 0x202020, 0x75E9FC, 0xA6A6A6 }, .{ 0x202020, 0xFFFFFF, 0x8EE3F0, 0x263B50, 0x202020, 0xFFFFFF, 0x202020, 0xFFFFFF });
const hc_desert = hcTiles(.{ 0x3D3D3D, 0xFFFAEF, 0xFFF5E3, 0x903909, 0x202020, 0xFFFAEF, 0x1C5E75, 0x676767 }, .{ 0xFFFAEF, 0x3D3D3D, 0x903909, 0xFFF5E3, 0xFFFAEF, 0x202020, 0xFFFAEF, 0xFFFAEF });
const hc_dusk = hcTiles(.{ 0xFFFFFF, 0x2D3236, 0x212D3B, 0xABCFF2, 0xB6F6F0, 0x2D3236, 0x70EBDE, 0xA6A6A6 }, .{ 0x2D3236, 0xFFFFFF, 0xABCFF2, 0x212D3B, 0x2D3236, 0xB6F6F0, 0x202020, 0xFFFFFF });
const hc_night = hcTiles(.{ 0xFFFFFF, 0x000000, 0x2B2B2B, 0xD6B4FD, 0xFFEE32, 0x000000, 0x8080FF, 0xA6A6A6 }, .{ 0x000000, 0xFFFFFF, 0xD6B4FD, 0x2B2B2B, 0x000000, 0xFFEE32, 0xFFFFFF, 0x000000 });

pub const hc_themes = [_]HcTheme{
    .{ .name = "Aquatic", .top_margin = 12, .grid = .{ .columns = 4, .tiles = &hc_aquatic } },
    .{ .name = "Desert", .top_margin = 24, .grid = .{ .columns = 4, .tiles = &hc_desert } },
    .{ .name = "Dusk", .top_margin = 24, .grid = .{ .columns = 4, .tiles = &hc_dusk } },
    .{ .name = "Night Sky", .top_margin = 24, .grid = .{ .columns = 4, .tiles = &hc_night } },
};

pub const section_labels = [_][]const u8{ "Text", "Fill", "Stroke", "Background", "Signal", "High Contrast" };

const high_contrast_section = Section{ .title = "High Contrast", .high_contrast = true };

pub const sections = [_]Section{
    text_section,
    fill_section,
    stroke_section,
    background_section,
    signal_section,
    high_contrast_section,
};
