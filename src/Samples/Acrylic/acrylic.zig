const std = @import("std");

const zw = @import("zig_winui_reactor");
const acrylic = zw.ui.brush_bridge;
const RefSlot = zw.ui.ir.RefSlot;
const HandlerRef = zw.ui.ir.HandlerRef;
const hooks = zw.ui.hooks;
const CellBuilder = zw.ui.view.CellBuilder;

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
const Theme = model.Theme;
const nav_data = @import("../../nav_data.zig");
pub const Props = @import("../../page_components.zig").Props;
const rich_inline = @import("../../rich_inline.zig");
const sample_def = @import("../../sample_def.zig");

pub const State = struct {
    send: *const fn (model.Msg) void,
    opacity: f64 = 0.8,
    tint: i32 = 0,
    fallback: i32 = 0,
    luminosity: f64 = 0.8,
    lumin_tint_opacity: f64 = 0.8,
};

pub const Msg = union(enum) {
    opacity_changed: f64,
    tint_changed: i32,
    fallback_changed: i32,
    luminosity_changed: f64,
    lumin_tint_opacity_changed: f64,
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
        .opacity_changed => |v| st.opacity = v,
        .tint_changed => |i| st.tint = i,
        .fallback_changed => |i| st.fallback = i,
        .luminosity_changed => |v| st.luminosity = v,
        .lumin_tint_opacity_changed => |v| st.lumin_tint_opacity = v,
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

fn opacityChanged(v: f64) Msg {
    return .{ .opacity_changed = v };
}
fn tintChanged(i: i32) Msg {
    return .{ .tint_changed = i };
}
fn fallbackChanged(i: i32) Msg {
    return .{ .fallback_changed = i };
}
fn luminosityChanged(v: f64) Msg {
    return .{ .luminosity_changed = v };
}
fn luminTintOpacityChanged(v: f64) Msg {
    return .{ .lumin_tint_opacity_changed = v };
}

var color_cell_ctx: u8 = 0;

fn parseArgb(hex: []const u8) u32 {
    if (hex.len != 9 or hex[0] != '#') return 0;
    var v: u32 = 0;
    for (hex[1..]) |c| {
        const d: u32 = switch (c) {
            '0'...'9' => c - '0',
            'a'...'f' => c - 'a' + 10,
            'A'...'F' => c - 'A' + 10,
            else => return 0,
        };
        v = v * 16 + d;
    }
    return v;
}

fn colorCell(_: *anyopaque, _: i32, text: []const u8, arena: std.mem.Allocator) anyerror!View {
    const argb = parseArgb(text);
    const label = try arena.dupe(u8, text);

    const rect_props = try arena.alloc(zw.ui.view.GeneratedProp, 3);
    rect_props[0] = .{ .slot = 0, .value = .{ .number = 0 } };
    rect_props[1] = .{ .slot = 1, .value = .{ .number = 0 } };
    rect_props[2] = .{ .slot = 2, .value = .{ .number = 0 } };
    const swatch: View = (View{ .generated = .{
        .descriptor = zw.ui.generated_controls.Desc.rectangle,
        .props = rect_props,
    } }).styled(.{ .fill = .{ .solid = argb }, .width = 20, .height = 20 });

    const label_view: View = (View{ .text = .{ .value = label } }).styled(.{
        .margin = .{ 4, 0, 0, 0 },
        .font_size = 14,
        .foreground = .{ .theme = Theme.primary_text },
    });

    const panel_props = try arena.alloc(zw.ui.view.GeneratedProp, 2);
    panel_props[0] = .{ .slot = 0, .value = .{ .number = 0 } };
    panel_props[1] = .{ .slot = 1, .value = .{ .flag = 1 } };
    const kids = try arena.alloc(View, 2);
    kids[0] = swatch;
    kids[1] = label_view;
    const child = try arena.alloc(zw.ui.view.GeneratedChild, 1);
    child[0] = .{ .slot = 0, .views = kids };
    return (View{ .generated = .{
        .descriptor = zw.ui.generated_controls.Desc.stack_panel,
        .props = panel_props,
        .children = child,
    } }).styled(.{ .h_align = .left, .v_align = .center });
}

const color_cell = CellBuilder{ .ctx = &color_cell_ctx, .build = colorCell };

const IntroCtx = struct {
    slot: *RefSlot,
    click: HandlerRef,
};

fn runIntro(raw: ?*anyopaque) ?*anyopaque {
    const ic: *IntroCtx = @ptrCast(@alignCast(raw.?));
    const obj = ic.slot.obj orelse return null;
    const runs = [_]rich_inline.RunSpec{
        .{ .text = "Acrylic Brush might fall back to SolidColorbrush in certain scenarios. If you can't see the Acrylic effect, please refer to " },
        .{ .text = "Acrylic brush adaptability documentation", .link = .{ .uri = "https://learn.microsoft.com/windows/apps/design/style/acrylic#usability-and-adaptability" } },
        .{ .text = ". Acrylic Brush uses in-app acrylic. See " },
        .{ .text = "SystemBackdrops (Mica/Acrylic)", .link = .{ .uri = "https://learn.microsoft.com/windows/apps/design/style/acrylic", .click = ic.click } },
        .{ .text = " for background acrylic." },
    };
    rich_inline.fill(obj, &runs);
    return null;
}

fn introBlock(ctx: anytype) View {
    const slot = ctx.useRef(?*RefSlot, "acrylic-intro-slot", null);
    if (slot.value == null) slot.value = ctx.elementRef();
    const nav_index: u8 = nav_data.indexOfTag("system_backdrops") orelse 0;
    const action = ctx.bindAuto(wrap(.{ .navigate = nav_index }));
    const click: HandlerRef = .{ .ctx = action.ctx, .invoke = action.invoke };
    const ic = ctx.useRef(IntroCtx, "acrylic-intro-ctx", .{ .slot = slot.value.?, .click = click });
    ic.value.slot = slot.value.?;
    ic.value.click = click;
    ctx.useEffect("acrylic-intro-fx", 0, @ptrCast(&ic.value), runIntro, null);
    return ctx.ref(ctx.richTextBlock(.{ .font_size = 14, .text_wrapping = .wrap }), slot.value.?);
}

fn colorBoard(ctx: anytype) View {
    const aqua = ctx.rectangle(.{ .radius_x = null, .radius_y = null, .stroke_thickness = null }).styled(.{
        .fill = .{ .solid = 0xFF00FFFF },
        .width = 100,
        .height = 200,
        .h_align = .left,
        .v_align = .top,
    });
    const magenta = ctx.ellipse(.{ .stroke_thickness = null }).styled(.{
        .fill = .{ .solid = 0xFFFF00FF },
        .width = 152,
        .height = 152,
        .h_align = .center,
        .v_align = .center,
    });
    const yellow = ctx.rectangle(.{ .radius_x = null, .radius_y = null, .stroke_thickness = null }).styled(.{
        .fill = .{ .solid = 0xFFFFFF00 },
        .width = 80,
        .height = 100,
        .h_align = .right,
        .v_align = .bottom,
    });
    return ctx.gridTemplate("*", "*", &.{
        aqua.at(0, 0), magenta.at(0, 0), yellow.at(0, 0),
    });
}

const BrushBind = struct {
    slot: RefSlot = .{},
    brush: acrylic.AcrylicBrushSlot = .{},
    recipe: acrylic.AcrylicRecipe = undefined,
    gen: u64 = 0,
};

fn runBrush(raw: ?*anyopaque) ?*anyopaque {
    const b: *BrushBind = @ptrCast(@alignCast(raw.?));
    if (b.brush.needsAttach(&b.slot))
        b.brush.attach(&b.slot, b.recipe)
    else
        b.brush.sync(b.recipe);
    return null;
}

fn imperativeOverlay(ctx: anytype, key: []const u8, recipe: acrylic.AcrylicRecipe) View {
    const fx_key = ctx.fmt("{s}-fx", .{key});
    const b = ctx.useRef(BrushBind, key, .{ .recipe = recipe });
    b.value.recipe = recipe;
    b.value.gen +%= 1;
    ctx.useEffect(fx_key, b.value.gen, @ptrCast(&b.value), runBrush, null);
    const rect = ctx.rectangle(.{ .radius_x = null, .radius_y = null, .stroke_thickness = null }).styled(.{
        .margin = .{ 12, 12, 12, 12 },
        .min_height = 40,
    });
    return ctx.ref(rect, &b.value.slot);
}

fn tintColor(i: i32) u32 {
    return switch (i) {
        0 => 0xFF000000,
        1 => 0xFFFF0000,
        2 => 0xFF0000FF,
        else => 0xFF000000,
    };
}
fn fallbackColor(i: i32) u32 {
    return switch (i) {
        0 => 0xFF008000,
        1 => 0xFFFFFF00,
        else => 0xFF008000,
    };
}

const option_label: model.Style = .{
    .font_size = 14,
    .foreground = .{ .theme = Theme.primary_text },
};

const src_default = @embedFile("AcrylicDefault.txt");
const src_custom = @embedFile("AcrylicCustom.txt");
const src_luminosity = @embedFile("AcrylicLuminosity.txt");

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const s = p.g;

    const overlay1 = ctx.rectangle(.{ .radius_x = null, .radius_y = null, .stroke_thickness = null }).styled(.{
        .margin = .{ 12, 12, 12, 12 },
        .fill = .{ .theme = Theme.ref("AcrylicInAppFillColorDefaultBrush") },
    });
    const example1_grid = ctx.gridTemplate("*", "*", &.{
        colorBoard(ctx).at(0, 0),
        overlay1.at(0, 0),
    }).styled(.{ .width = 400, .height = 252, .min_width = 320 });

    const custom_recipe: acrylic.AcrylicRecipe = .{
        .tint_argb = tintColor(st.tint),
        .fallback_argb = fallbackColor(st.fallback),
        .tint_opacity = st.opacity,
    };
    const overlay3 = imperativeOverlay(ctx, "acrylic-custom", custom_recipe);
    const example3_grid = ctx.gridTemplate("*", "* 252", &.{
        colorBoard(ctx).at(0, 0),
        overlay3.at(0, 0),
    }).styled(.{ .width = 652, .min_width = 320, .min_height = 252 });

    const opacity3 = ctx.sliderPayload(ctx.valueChanged("acrylic-opacity", opacityChanged)).styled(.{
        .minimum = 0,
        .maximum = 1,
        .value = st.opacity,
        .step_frequency = 0.001,
        .width = 200,
        .h_align = .left,
        .automation_name = "tint opacity",
    });
    const tint_combo = ctx.comboBoxWithCellsPayload(
        &.{ "#FF000000", "#FFFF0000", "#FF0000FF" },
        color_cell,
        ctx.selectionChanged("acrylic-tint", tintChanged),
        .{},
    ).styled(.{ .selected_index = st.tint, .automation_name = "tint color" });
    const fallback_combo = ctx.comboBoxWithCellsPayload(
        &.{ "#FF008000", "#FFFFFF00" },
        color_cell,
        ctx.selectionChanged("acrylic-fb", fallbackChanged),
        .{},
    ).styled(.{ .selected_index = st.fallback, .automation_name = "fallback color" });
    const options3 = ctx.vstack(0, &.{
        ctx.text("Tint Opacity :").styled(.{ .margin = .{ 0, 0, 0, 12 }, .foreground = .{ .theme = Theme.primary_text }, .font_size = 14 }),
        opacity3,
        ctx.text("Tint Color :").styled(.{ .margin = .{ 0, 12, 0, 12 }, .foreground = .{ .theme = Theme.primary_text }, .font_size = 14 }),
        tint_combo,
        ctx.text("Fallback Color :").styled(.{ .margin = .{ 0, 12, 0, 12 }, .foreground = .{ .theme = Theme.primary_text }, .font_size = 14 }),
        fallback_combo,
    });

    const sky_blue: u32 = 0xFF87CEEB;
    const lumin_recipe: acrylic.AcrylicRecipe = .{
        .tint_argb = sky_blue,
        .fallback_argb = sky_blue,
        .tint_opacity = st.lumin_tint_opacity,
        .luminosity_opacity = st.luminosity,
    };
    const overlay4 = imperativeOverlay(ctx, "acrylic-luminosity", lumin_recipe);
    const example4_grid = ctx.gridTemplate("*", "* 252", &.{
        colorBoard(ctx).at(0, 0),
        overlay4.at(0, 0),
    }).styled(.{ .width = 652, .min_width = 652, .min_height = 252 });

    const opacity4 = ctx.sliderPayload(ctx.valueChanged("acrylic-lumin-opacity", luminTintOpacityChanged)).styled(.{
        .minimum = 0,
        .maximum = 1,
        .value = st.lumin_tint_opacity,
        .step_frequency = 0.001,
        .width = 200,
        .h_align = .left,
        .automation_name = "tint opacity",
    });
    const luminosity = ctx.sliderPayload(ctx.valueChanged("acrylic-luminosity", luminosityChanged)).styled(.{
        .minimum = 0,
        .maximum = 1,
        .value = st.luminosity,
        .step_frequency = 0.001,
        .width = 200,
        .h_align = .left,
        .automation_name = "tint luminosity",
    });
    const options4 = ctx.vstack(0, &.{
        ctx.text("Tint Opacity :").styled(.{ .margin = .{ 0, 0, 0, 12 }, .foreground = .{ .theme = Theme.primary_text }, .font_size = 14 }),
        opacity4,
        ctx.text("Tint Luminosity Opacity :").styled(.{ .margin = .{ 0, 12, 0, 12 }, .foreground = .{ .theme = Theme.primary_text }, .font_size = 14 }),
        luminosity,
    });

    return model.pageAs(Msg, ctx, s, "AcrylicBrush", "A translucent material recommended for panel backgrounds.", &.{
        introBlock(ctx),
        ce.renderAs(Msg, ctx, .{
            .header = "Default in-app acrylic brush.",
            .example = example1_grid,
            .source = src_default,
            .source_open = s.source_open,
        }, wrap),
        ce.renderAs(Msg, ctx, .{
            .header = "Custom acrylic in-app brush.",
            .example = example3_grid,
            .options = options3,
            .source = src_custom,
            .source_open = s.source_open,
        }, wrap),
        ce.renderAs(Msg, ctx, .{
            .header = "Luminosity with in-app Acrylic.",
            .example = example4_grid,
            .options = options4,
            .source = src_luminosity,
            .source_open = s.source_open,
        }, wrap),
    }, wrap);
}
