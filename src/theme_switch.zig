const std = @import("std");

const zw = @import("zig_winui_reactor");
const theme = zw.ui.theme;

var current_dark: bool = false;
var window_dark: bool = false;

pub fn setDark(dark: bool) void {
    current_dark = dark;
}
pub fn isDark() bool {
    return current_dark;
}
pub fn windowDark() bool {
    return window_dark;
}

fn applicationTheme(code: i32) theme.ApplicationTheme {
    return if (code == @backingInt(theme.ApplicationTheme.dark)) .dark else .light;
}

pub fn initFromApplication() void {
    const dark = (theme.colorScheme() catch return) == .dark;
    window_dark = dark;
    current_dark = dark;
}

pub fn setApplicationTheme(code: i32) void {
    const target = applicationTheme(code);
    if ((theme.isDarkTheme() catch return) == (target == .dark)) return;
    theme.setApplicationTheme(target) catch |e| {
        zw.log.err("theme_switch: setApplicationTheme failed: {s}\n", .{@errorName(e)});
    };
}
