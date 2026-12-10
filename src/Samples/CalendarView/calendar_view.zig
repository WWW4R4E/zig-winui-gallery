const zw = @import("zig_winui_reactor");
const sample_def = @import("../../sample_def.zig");

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
const Gen = model.gen_enums;
pub const Props = @import("../../page_components.zig").Props;

pub const State = struct {
    send: *const fn (model.Msg) void,
    selection_mode: i32 = 1,
    language_index: i32 = 0,
    calendar_index: i32 = 0,
    group_labels: bool = true,
    out_of_scope: bool = true,
};

pub const Msg = union(enum) {
    selection_mode: i32,
    language_changed: i32,
    calendar_changed: i32,
    group_toggle,
    scope_toggle,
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
        .selection_mode => |v| st.selection_mode = v,
        .language_changed => |v| st.language_index = v,
        .calendar_changed => |v| st.calendar_index = v,
        .group_toggle => st.group_labels = !st.group_labels,
        .scope_toggle => st.out_of_scope = !st.out_of_scope,
        .root => |rm| st.send(rm),
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

const selection_modes = [_][]const u8{ "None", "Single", "Multiple" };

const calendar_identifiers = [_][]const u8{
    "GregorianCalendar", "HebrewCalendar", "HijriCalendar",
    "JapaneseCalendar",  "JulianCalendar", "KoreanCalendar",
    "PersianCalendar",   "TaiwanCalendar", "ThaiCalendar",
    "UmAlQuraCalendar",
};

const languages = [_]struct { name: []const u8, code: []const u8 }{
    .{ .name = "English", .code = "en" },
    .{ .name = "Arabic", .code = "ar" },
    .{ .name = "Afrikaans", .code = "af" },
    .{ .name = "Albanian", .code = "sq" },
    .{ .name = "Amharic", .code = "am" },
    .{ .name = "Armenian", .code = "hy" },
    .{ .name = "Assamese", .code = "as" },
    .{ .name = "Azerbaijani", .code = "az" },
    .{ .name = "Basque ", .code = "eu" },
    .{ .name = "Belarusian", .code = "be" },
    .{ .name = "Bangla", .code = "bn" },
    .{ .name = "Bosnian", .code = "bs" },
    .{ .name = "Bulgarian", .code = "bg" },
    .{ .name = "Catalan", .code = "ca" },
    .{ .name = "Chinese (Simplified)", .code = "zh" },
    .{ .name = "Croatian", .code = "hr" },
    .{ .name = "Czech", .code = "cs" },
    .{ .name = "Danish", .code = "da" },
    .{ .name = "Dari", .code = "prs" },
    .{ .name = "Dutch", .code = "nl" },
    .{ .name = "Estonian", .code = "et" },
    .{ .name = "Filipino", .code = "fil" },
    .{ .name = "Finnish", .code = "fi" },
    .{ .name = "French ", .code = "fr" },
    .{ .name = "Galician", .code = "gl" },
    .{ .name = "Georgian", .code = "ka" },
    .{ .name = "German", .code = "de" },
    .{ .name = "Greek", .code = "el" },
    .{ .name = "Gujarati", .code = "gu" },
    .{ .name = "Hausa", .code = "ha" },
    .{ .name = "Hebrew", .code = "he" },
    .{ .name = "Hindi", .code = "hi" },
    .{ .name = "Hungarian", .code = "hu" },
    .{ .name = "Icelandic", .code = "is" },
    .{ .name = "Indonesian", .code = "id" },
    .{ .name = "Irish", .code = "ga" },
    .{ .name = "isiXhosa", .code = "xh" },
    .{ .name = "isiZulu", .code = "zu" },
    .{ .name = "Italian", .code = "it" },
    .{ .name = "Japanese ", .code = "ja" },
    .{ .name = "Kannada", .code = "kn" },
    .{ .name = "Kazakh", .code = "kk" },
    .{ .name = "Khmer", .code = "km" },
    .{ .name = "Kinyarwanda", .code = "rw" },
    .{ .name = "KiSwahili", .code = "sw" },
    .{ .name = "Konkani", .code = "kok" },
    .{ .name = "Korean", .code = "ko" },
    .{ .name = "Lao", .code = "lo" },
    .{ .name = "Latvian", .code = "lv" },
    .{ .name = "Lithuanian", .code = "lt" },
    .{ .name = "Luxembourgish", .code = "lb" },
    .{ .name = "Macedonian", .code = "mk" },
    .{ .name = "Malay", .code = "ms" },
    .{ .name = "Malayalam", .code = "ml" },
    .{ .name = "Maltese", .code = "mt" },
    .{ .name = "Maori ", .code = "mi" },
    .{ .name = "Marathi", .code = "mr" },
    .{ .name = "Nepali", .code = "ne" },
    .{ .name = "Norwegian", .code = "nb" },
    .{ .name = "Odia", .code = "or" },
    .{ .name = "Persian", .code = "fa" },
    .{ .name = "Polish", .code = "pl" },
    .{ .name = "Portuguese", .code = "pt" },
    .{ .name = "Punjabi", .code = "pa" },
    .{ .name = "Quechua", .code = "quz" },
    .{ .name = "Romanian", .code = "ro" },
    .{ .name = "Russian", .code = "ru" },
    .{ .name = "Serbian (Latin)", .code = "sr" },
    .{ .name = "Sesotho sa Leboa", .code = "nso" },
    .{ .name = "Setswana", .code = "tn" },
    .{ .name = "Sinhala", .code = "si" },
    .{ .name = "Slovak ", .code = "sk" },
    .{ .name = "Slovenian", .code = "sl" },
    .{ .name = "Spanish", .code = "es" },
    .{ .name = "Swedish", .code = "sv" },
    .{ .name = "Tamil", .code = "ta" },
    .{ .name = "Telugu", .code = "te" },
    .{ .name = "Thai", .code = "th" },
    .{ .name = "Tigrinya", .code = "ti" },
    .{ .name = "Turkish", .code = "tr" },
    .{ .name = "Ukrainian", .code = "uk" },
    .{ .name = "Urdu", .code = "ur" },
    .{ .name = "Uzbek (Latin)", .code = "uz" },
    .{ .name = "Vietnamese", .code = "vi" },
    .{ .name = "Welsh", .code = "cy" },
    .{ .name = "Wolof", .code = "wo" },
};

const language_names = blk: {
    var names: [languages.len][]const u8 = undefined;
    for (languages, 0..) |l, i| names[i] = l.name;
    break :blk names;
};

const source = @embedFile("CalendarViewSource.txt");

fn selectionMsg(index: i32) Msg {
    return .{ .selection_mode = index };
}

fn languageMsg(index: i32) Msg {
    return .{ .language_changed = index };
}

fn calendarMsg(index: i32) Msg {
    return .{ .calendar_changed = index };
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const s = p.g;

    const selection_mode: Gen.CalendarViewSelectionMode = switch (st.selection_mode) {
        0 => .none,
        1 => .single,
        else => .multiple,
    };
    const lang_index: usize = @intCast(@max(0, @min(st.language_index, @as(i32, @intCast(languages.len)) - 1)));
    const selected_language = languages[lang_index];
    const cal_index: usize = @intCast(@max(0, @min(st.calendar_index, @as(i32, @intCast(calendar_identifiers.len)) - 1)));

    const cal = ctx.calendarView(.{
        .selection_mode = selection_mode,
        .is_group_label_visible = st.group_labels,
        .is_out_of_scope_enabled = st.out_of_scope,
        .language = selected_language.code,
        .calendar_identifier = calendar_identifiers[cal_index],
    }).styled(.{ .width = 360, .h_align = .left });

    const group_check = ctx.checkBox(
        "IsGroupLabelVisible",
        .group_toggle,
        .group_toggle,
    ).styled(.{ .is_checked = if (st.group_labels) .checked else .unchecked });
    const scope_check = ctx.checkBox(
        "IsOutOfScopeEnabled",
        .scope_toggle,
        .scope_toggle,
    ).styled(.{ .is_checked = if (st.out_of_scope) .checked else .unchecked });
    const selection_combo = ctx.comboBoxWithPayload(&selection_modes, ctx.selectionChanged("cal-selection", selectionMsg), .{
        .header = "SelectionMode",
    }).styled(.{ .selected_index = st.selection_mode, .width = 220 });
    const calendar_combo = ctx.comboBoxWithPayload(&calendar_identifiers, ctx.selectionChanged("cal-calendar", calendarMsg), .{
        .header = "CalendarIdentifier",
    }).styled(.{ .selected_index = st.calendar_index, .width = 220 });
    const language_combo = ctx.comboBoxWithPayload(&language_names, ctx.selectionChanged("cal-language", languageMsg), .{
        .header = "Language",
    }).styled(.{ .selected_index = st.language_index, .width = 220 });

    const options = ctx.vstack(0, &.{
        group_check,
        scope_check,
        selection_combo.styled(.{ .margin = .{ 0, 10, 0, 0 } }),
        calendar_combo.styled(.{ .margin = .{ 0, 10, 0, 0 } }),
        language_combo.styled(.{ .margin = .{ 0, 10, 0, 0 } }),
    }).styled(.{ .margin = .{ 0, -5, 0, 0 } });

    const cards = ctx.arena.allocator().alloc(View, 1) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source, "header"),
        .example = cal,
        .options = options,
        .source = sample_def.section(source, "xaml"),
        .source_open = s.source_open,
    }, wrap);
    return model.pageAs(Msg, ctx, s, "CalendarView", "A control that presents a calendar for a user to choose a date from.", cards, wrap);
}
