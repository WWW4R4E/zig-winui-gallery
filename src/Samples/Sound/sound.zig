const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");
const gen = zw.generated;

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
pub const Props = @import("../../page_components.zig").Props;

const sound_names = [_][]const u8{
    "Focus", "Invoke", "Show", "Hide", "MovePrevious", "MoveNext", "GoBack",
};

pub const State = struct {
    send: *const fn (model.Msg) void,
    sound_on: bool = false,
    spatial_on: bool = false,
    spatial_enabled: bool = false,
    play_kind: i32 = -1,
    play_gen: u64 = 0,
};

pub const Msg = union(enum) {
    sound_toggled: bool,
    spatial_changed: bool,
    play_sound: i32,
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
        .sound_toggled => |on| {
            st.sound_on = on;
            if (on) {
                st.spatial_enabled = true;
            } else {
                st.spatial_enabled = false;
                st.spatial_on = false;
            }
        },
        .spatial_changed => |on| st.spatial_on = on,
        .play_sound => |kind| {
            st.play_kind = kind;
            st.play_gen +%= 1;
        },
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

fn soundToggled(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .sound_toggled = model.read.isOnOf(sender) orelse false };
}
fn spatialChanged(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .spatial_changed = model.read.isCheckedOf(sender) orelse false };
}

const PlayRef = struct { gen: u64 = 0 };

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();
    const s = p.g;

    ctx.setElementSoundState(if (st.sound_on) gen.ElementSoundPlayerState.On else gen.ElementSoundPlayerState.Off);
    ctx.setElementSoundSpatialAudioMode(if (st.spatial_on) gen.ElementSpatialAudioMode.On else gen.ElementSpatialAudioMode.Off);
    const played = ctx.useRef(PlayRef, "sound-play-ref", .{});
    if (st.play_kind >= 0 and st.play_gen != played.value.gen) {
        played.value.gen = st.play_gen;
        ctx.playElementSound(st.play_kind);
    }

    const cards = a.alloc(View, 3) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);

    const toggle = ctx.toggleSwitchWithPayload(ctx.payloadClick("sound-toggle", soundToggled), .{
        .off_content = "Sound Off",
        .on_content = "Sound On",
    }).styled(.{ .is_on = st.sound_on });
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(@embedFile("SoundTogglingSound.txt"), "header"),
        .example = toggle,
        .source = sample_def.section(@embedFile("SoundTogglingSound.txt"), "xaml"),
        .source_open = s.source_open,
    }, wrap);

    const spatial_box = ctx.checkBoxPayload(
        "Enable Spatial Audio",
        ctx.payloadClick("spatial", spatialChanged),
        ctx.payloadClick("spatial", spatialChanged),
    ).styled(.{ .is_checked = if (st.spatial_on) .checked else .unchecked, .is_enabled = st.spatial_enabled });
    const spatial_note = ctx.text("Can only enable spatial audio when sound is on!").styled(.{
        .apply_style = "CaptionTextBlockStyle",
        .font_style = .italic,
        .foreground = .{ .theme = model.Theme.secondary_text },
        .margin = .{ 0, 5, 0, 0 },
    });
    cards[1] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(@embedFile("SoundTogglingSpatialAudio.txt"), "header"),
        .example = ctx.vstack(0, &.{ spatial_box, spatial_note }),
        .source = sample_def.section(@embedFile("SoundTogglingSpatialAudio.txt"), "xaml"),
        .source_open = s.source_open,
    }, wrap);

    const buttons = a.alloc(View, sound_names.len) catch
        return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    for (sound_names, 0..) |name, i| {
        buttons[i] = ctx.button(
            ctx.fmt("\u{25B6} {s}", .{name}),
            .{ .play_sound = @intCast(i) },
        ).styled(.{ .element_sound_mode = .off });
    }
    cards[2] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(@embedFile("SoundPlaySpecificSystemSound.txt"), "header"),
        .example = ctx.vstack(5, buttons),
        .source = sample_def.section(@embedFile("SoundPlaySpecificSystemSound.txt"), "xaml"),
        .source_open = s.source_open,
    }, wrap);

    return model.pageAs(Msg, ctx, s, "Sound", "A code-behind only API that enables 2D and 3D UI sounds on all XAML controls.", cards, wrap);
}
