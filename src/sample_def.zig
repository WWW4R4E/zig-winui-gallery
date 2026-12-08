const std = @import("std");

pub fn section(raw: []const u8, name: []const u8) []const u8 {
    var i: usize = 0;
    while (i < raw.len) {
        const end = std.mem.indexOfScalarPos(u8, raw, i, '\n') orelse raw.len;
        const line = std.mem.trim(u8, raw[i..end], "\r \t");
        const next = if (end < raw.len) end + 1 else end;
        if (std.mem.startsWith(u8, line, "---")) {
            const key = std.mem.trim(u8, line[3..], " \t");
            if (std.mem.eql(u8, key, name)) {
                const start = next;
                var p = start;
                while (p < raw.len) {
                    const e = std.mem.indexOfScalarPos(u8, raw, p, '\n') orelse raw.len;
                    const marker = std.mem.trim(u8, raw[p..e], "\r \t");
                    if (std.mem.startsWith(u8, marker, "---")) return std.mem.trim(u8, raw[start..p], "\r\n");
                    p = if (e < raw.len) e + 1 else e;
                }
                return std.mem.trim(u8, raw[start..], "\r\n");
            }
        }
        i = next;
    }
    return "";
}
