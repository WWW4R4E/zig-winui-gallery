const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");
const RefSlot = zw.ui.ir.RefSlot;

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;

const stretch_labels = [_][]const u8{ "None", "Fill", "Uniform", "UniformToFill" };

pub const State = struct {
    send: *const fn (model.Msg) void,
    stretch: i32 = 0,
    gif_command: u8 = 0,
    gif_gen: u64 = 0,
};

pub const Msg = union(enum) {
    stretch_changed: i32,
    gif_play,
    gif_stop,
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
        .stretch_changed => |v| st.stretch = v,
        .gif_play => {
            st.gif_command = 1;
            st.gif_gen +%= 1;
        },
        .gif_stop => {
            st.gif_command = 2;
            st.gif_gen +%= 1;
        },
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

fn stretchChanged(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .stretch_changed = model.read.radioButtonsSelectedIndexOf(sender) orelse 0 };
}

fn stretchOf(i: i32) zw.ui.view.ImageStretch {
    return switch (i) {
        0 => .none,
        1 => .fill,
        2 => .uniform,
        else => .uniform_to_fill,
    };
}

const GifRef = struct { gen: u64 = 0 };

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();
    const s = p.g;
    const cards = a.alloc(View, 6) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);

    const treetops = ctx.fmt("{s}SampleMedia/treetops.jpg", .{s.assets_base});
    const valley = ctx.fmt("{s}SampleMedia/valley.jpg", .{s.assets_base});
    const ninegrid = ctx.fmt("{s}SampleMedia/ninegrid.gif", .{s.assets_base});
    const svg = ctx.fmt("{s}SampleMedia/MirrorPCConsent.svg", .{s.assets_base});
    const animated = ctx.fmt("{s}SampleMedia/animated.gif", .{s.assets_base});

    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(@embedFile("ImageABasicImageFromALocalFile.txt"), "header"),
        .example = ctx.image(treetops).styled(.{ .height = 100 }),
        .source = sample_def.section(@embedFile("ImageABasicImageFromALocalFile.txt"), "xaml"),
        .source_open = s.source_open,
    }, wrap);

    cards[1] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(@embedFile("ImageAnImageDecodedToTheRenderingSize.txt"), "header"),
        .example = ctx.imageFull(.{
            .source = treetops,
            .height = 100,
            .decode_pixel_height = 100,
        }),
        .source = sample_def.section(@embedFile("ImageAnImageDecodedToTheRenderingSize.txt"), "xaml"),
        .source_open = s.source_open,
    }, wrap);

    const stretch_image = ctx.imageFull(.{
        .source = valley,
        .width = 100,
        .height = 100,
        .image_stretch = stretchOf(st.stretch),
    });
    const stretch_options = ctx.radioButtons(.{
        .items = &stretch_labels,
        .selected_index = st.stretch,
        .max_columns = 1,
        .header = "Image stretch mode",
        .on_change = ctx.payload("image-stretch", stretchChanged),
    });
    cards[2] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(@embedFile("ImageImageStretching.txt"), "header"),
        .example = stretch_image,
        .options = stretch_options,
        .source = sample_def.section(@embedFile("ImageImageStretching.txt"), "xaml"),
        .source_open = s.source_open,
    }, wrap);

    cards[3] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(@embedFile("ImageNineGridImages.txt"), "header"),
        .example = ctx.vstack(0, &.{
            ctx.text("The normal image"),
            ctx.image(ninegrid).styled(.{ .height = 82 }),
            ctx.text("Image stretched evenly"),
            ctx.imageFull(.{ .source = ninegrid, .height = 164, .nine_grid = .{ 3, 3, 3, 3 } }),
            ctx.text("Image stretched using nine grid"),
            ctx.imageFull(.{ .source = ninegrid, .height = 164, .nine_grid = .{ 30, 20, 30, 20 } }),
        }),
        .source = sample_def.section(@embedFile("ImageNineGridImages.txt"), "xaml"),
        .source_open = s.source_open,
    }, wrap);

    cards[4] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(@embedFile("ImageAnSVGImage.txt"), "header"),
        .example = ctx.image(svg).styled(.{ .height = 100 }),
        .source = sample_def.section(@embedFile("ImageAnSVGImage.txt"), "xaml"),
        .source_open = s.source_open,
    }, wrap);

    const gif_slot = ctx.useRef(?*RefSlot, "image-third-gif-slot", null);
    if (gif_slot.value == null) gif_slot.value = ctx.elementRef();
    const played = ctx.useRef(GifRef, "image-gif-cmd", .{});
    if (st.gif_command != 0 and st.gif_gen != played.value.gen) {
        played.value.gen = st.gif_gen;
        if (st.gif_command == 1) ctx.imagePlay(gif_slot.value.?) else ctx.imageStop(gif_slot.value.?);
    }
    const third_gif = ctx.ref(ctx.imageFull(.{
        .source = animated,
        .height = 40,
        .auto_play = false,
    }).styled(.{ .h_align = .left }), gif_slot.value.?);

    const playback_buttons = ctx.vstack(8, &.{
        ctx.button("Play", .gif_play),
        ctx.button("Stop", .gif_stop),
    }).styled(.{ .visibility = .collapsed });

    cards[5] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(@embedFile("ImageAnimatedGIFPlayback.txt"), "header"),
        .example = ctx.vstack(12, &.{
            ctx.text("An Image element automatically plays an animated GIF source.").styled(.{ .text_wrapping = .wrap }),
            ctx.image(animated).styled(.{ .height = 40, .h_align = .left }),
            ctx.text("Set AutoPlay to False to prevent the GIF from playing automatically.").styled(.{ .text_wrapping = .wrap }),
            ctx.imageFull(.{ .source = animated, .height = 40, .auto_play = false }).styled(.{ .h_align = .left }),
            ctx.text("Control playback manually using BitmapImage.Play() and Stop().").styled(.{ .text_wrapping = .wrap }),
            third_gif,
        }),
        .options = playback_buttons,
        .source = sample_def.section(@embedFile("ImageAnimatedGIFPlayback.txt"), "xaml"),
        .source_open = s.source_open,
    }, wrap);

    return model.pageAs(Msg, ctx, s, "Image", "A control to display image content.", cards, wrap);
}
