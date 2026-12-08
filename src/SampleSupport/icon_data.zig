const std = @import("std");

pub const json_text = @embedFile("IconsData.json");

pub const symbol_names = [_][]const u8{
    "Previous",
    "Next",
    "Play",
    "Pause",
    "Edit",
    "Save",
    "Clear",
    "Delete",
    "Remove",
    "Add",
    "Cancel",
    "Accept",
    "More",
    "Redo",
    "Undo",
    "Home",
    "Up",
    "Forward",
    "Back",
    "Favorite",
    "Camera",
    "Setting",
    "Video",
    "Sync",
    "Download",
    "Mail",
    "Find",
    "Help",
    "Upload",
    "Emoji",
    "TwoPage",
    "LeaveChat",
    "MailForward",
    "Clock",
    "Send",
    "Crop",
    "RotateCamera",
    "People",
    "OpenPane",
    "ClosePane",
    "World",
    "Flag",
    "PreviewLink",
    "Globe",
    "Trim",
    "AttachCamera",
    "ZoomIn",
    "Bookmarks",
    "Document",
    "ProtectedDocument",
    "Page",
    "Bullets",
    "Comment",
    "MailFilled",
    "ContactInfo",
    "HangUp",
    "ViewAll",
    "MapPin",
    "Phone",
    "VideoChat",
    "Switch",
    "Contact",
    "Rename",
    "Pin",
    "MusicInfo",
    "Go",
    "Keyboard",
    "DockLeft",
    "DockRight",
    "DockBottom",
    "Remote",
    "Refresh",
    "Rotate",
    "Shuffle",
    "List",
    "Shop",
    "SelectAll",
    "Orientation",
    "Import",
    "ImportAll",
    "BrowsePhotos",
    "WebCam",
    "Pictures",
    "SaveLocal",
    "Caption",
    "Stop",
    "ShowResults",
    "Volume",
    "Repair",
    "Message",
    "Page2",
    "CalendarDay",
    "CalendarWeek",
    "Calendar",
    "Character",
    "MailReplyAll",
    "Read",
    "Link",
    "Account",
    "ShowBcc",
    "HideBcc",
    "Cut",
    "Attach",
    "Paste",
    "Filter",
    "Copy",
    "Emoji2",
    "Important",
    "MailReply",
    "SlideShow",
    "Sort",
    "Manage",
    "AllApps",
    "DisconnectDrive",
    "MapDrive",
    "NewWindow",
    "OpenWith",
    "ContactPresence",
    "Priority",
    "GoToToday",
    "Font",
    "FontColor",
    "Contact2",
    "Folder",
    "Audio",
    "Placeholder",
    "View",
    "SetLockScreen",
    "SetTile",
    "ClosedCaption",
    "StopSlideShow",
    "Permissions",
    "Highlight",
    "DisableUpdates",
    "UnFavorite",
    "UnPin",
    "OpenLocal",
    "Mute",
    "Italic",
    "Underline",
    "Bold",
    "MoveToFolder",
    "LikeDislike",
    "Dislike",
    "Like",
    "AlignRight",
    "AlignCenter",
    "AlignLeft",
    "Zoom",
    "ZoomOut",
    "OpenFile",
    "OtherUser",
    "Admin",
    "Street",
    "Map",
    "ClearSelection",
    "FontDecrease",
    "FontIncrease",
    "FontSize",
    "CellPhone",
    "ReShare",
    "Tag",
    "RepeatOne",
    "RepeatAll",
    "OutlineStar",
    "SolidStar",
    "Calculator",
    "Directions",
    "Target",
    "Library",
    "PhoneBook",
    "Memo",
    "Microphone",
    "PostUpdate",
    "BackToWindow",
    "FullScreen",
    "NewFolder",
    "CalendarReply",
    "UnSyncFolder",
    "ReportHacked",
    "SyncFolder",
    "BlockContact",
    "SwitchApps",
    "AddFriend",
    "TouchPointer",
    "GoToStart",
    "ZeroBars",
    "OneBar",
    "TwoBars",
    "ThreeBars",
    "FourBars",
    "Scan",
    "Preview",
    "GlobalNavigationButton",
    "Share",
    "Print",
    "XboxOneConsole",
};

const JsonIcon = struct {
    Code: []const u8,
    Name: []const u8,
    Tags: []const []const u8,
    IsSegoeFluentOnly: bool = false,
};

pub const Icon = struct {
    code: []const u8,
    name: []const u8,
    tags: []const []const u8,
    is_segoe_fluent_only: bool,

    pub fn characterInto(self: Icon, buf: []u8) []const u8 {
        if (self.code.len == 0) return "";
        const cp = std.fmt.parseInt(u21, self.code, 16) catch return "";
        const n = std.unicode.utf8Encode(cp, buf) catch return "";
        return buf[0..n];
    }

    pub fn textGlyph(self: Icon, a: std.mem.Allocator) ![]const u8 {
        return std.fmt.allocPrint(a, "&#x{s};", .{self.code});
    }

    pub fn codeGlyph(self: Icon, a: std.mem.Allocator) ![]const u8 {
        return std.fmt.allocPrint(a, "\\u{s}", .{self.code});
    }

    pub fn symbolName(self: Icon) ?[]const u8 {
        for (symbol_names) |n| {
            if (std.mem.eql(u8, n, self.name)) return n;
        }
        return null;
    }
};

var parsed_cache: ?[]const JsonIcon = null;

pub fn icons(a: std.mem.Allocator) ![]const Icon {
    _ = a;
    if (parsed_cache) |p| return @ptrCast(p);
    const p = try std.json.parseFromSliceLeaky([]const JsonIcon, cache_allocator(), json_text, .{
        .ignore_unknown_fields = true,
    });
    parsed_cache = p;
    return @ptrCast(p);
}

var cache_arena: std.heap.ArenaAllocator = undefined;
var cache_arena_ready: bool = false;
fn cache_allocator() std.mem.Allocator {
    if (!cache_arena_ready) {
        cache_arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
        cache_arena_ready = true;
    }
    return cache_arena.allocator();
}

fn containsIgnoreCase(haystack: []const u8, needle: []const u8) bool {
    if (needle.len == 0) return true;
    if (needle.len > haystack.len) return false;
    var i: usize = 0;
    while (i + needle.len <= haystack.len) : (i += 1) {
        var j: usize = 0;
        while (j < needle.len and std.ascii.toLower(haystack[i + j]) == std.ascii.toLower(needle[j])) : (j += 1) {}
        if (j == needle.len) return true;
    }
    return false;
}

pub fn filter(a: std.mem.Allocator, all: []const Icon, query: []const u8) ![]const Icon {
    if (query.len == 0) return all;
    var out = std.ArrayListUnmanaged(Icon).empty;
    var tokens = std.mem.tokenizeScalar(u8, query, ' ');
    var token_buf = std.ArrayListUnmanaged([]const u8).empty;
    while (tokens.next()) |t| try token_buf.append(a, t);
    for (all) |ic| {
        var fits = true;
        for (token_buf.items) |tok| {
            var hit = containsIgnoreCase(ic.code, tok) or containsIgnoreCase(ic.name, tok);
            if (!hit) {
                for (ic.tags) |tag| {
                    if (containsIgnoreCase(tag, tok)) {
                        hit = true;
                        break;
                    }
                }
            }
            if (!hit) {
                fits = false;
                break;
            }
        }
        if (fits) try out.append(a, ic);
    }
    return out.items;
}

test "official manifest parses to 1574 icons with derived fields" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const a = arena.allocator();
    const all = try icons(a);
    try std.testing.expectEqual(@as(usize, 1574), all.len);
    try std.testing.expectEqualStrings("GlobalNavButton", all[0].name);
    try std.testing.expectEqualStrings("E700", all[0].code);
    var buf: [4]u8 = undefined;
    const ch = all[0].characterInto(&buf);
    try std.testing.expectEqual(@as(u21, 0xE700), try std.unicode.utf8Decode(ch));
    try std.testing.expect(all[0].symbolName() == null);
    try std.testing.expectEqualStrings("MapPin", all[7].name);
    try std.testing.expect(all[7].symbolName() != null);
    try std.testing.expectEqualStrings("\\uE700", try all[0].codeGlyph(a));
    try std.testing.expectEqualStrings("&#xE700;", try all[0].textGlyph(a));
    const empty = try filter(a, all, "");
    try std.testing.expectEqual(all.len, empty.len);
    const found = try filter(a, all, "hamburger");
    try std.testing.expect(found.len > 0);
    try std.testing.expectEqualStrings("GlobalNavButton", found[0].name);
}

test "icon cache survives the render arena being reset" {
    {
        var first = std.heap.ArenaAllocator.init(std.testing.allocator);
        defer first.deinit();
        const all = try icons(first.allocator());
        try std.testing.expectEqual(@as(usize, 1574), all.len);
    }
    var second = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer second.deinit();
    const all = try icons(second.allocator());
    var buf: [4]u8 = undefined;
    for (all) |ic| {
        try std.testing.expect(ic.code.len > 0);
        const ch = ic.characterInto(&buf);
        try std.testing.expect(ch.len > 0);
        _ = try std.unicode.utf8Decode(ch);
    }
    try std.testing.expectEqualStrings("E700", all[0].code);
    try std.testing.expectEqual(@as(u21, 0xE700), try std.unicode.utf8Decode(all[0].characterInto(&buf)));
}
