const std = @import("std");

const Node = union(enum) {
    element: Element,
    text: []const u8,
};

const Element = struct {
    open: []const u8,
    name: []const u8,
    children: std.array_list.Managed(Node),
};

fn tagName(open: []const u8) []const u8 {
    var end: usize = 0;
    while (end < open.len and !std.ascii.isWhitespace(open[end])) : (end += 1) {}
    return open[0..end];
}

fn appendCodepoint(out: *std.array_list.Managed(u8), cp: u21) !void {
    var buf: [4]u8 = undefined;
    const n = std.unicode.utf8Encode(cp, &buf) catch return;
    try out.appendSlice(buf[0..n]);
}

fn decodeEntities(a: std.mem.Allocator, raw: []const u8) ![]const u8 {
    var out = std.array_list.Managed(u8).init(a);
    var i: usize = 0;
    while (i < raw.len) {
        if (raw[i] != '&') {
            try out.append(raw[i]);
            i += 1;
            continue;
        }
        const semi = std.mem.indexOfScalarPos(u8, raw, i + 1, ';') orelse {
            try out.append(raw[i]);
            i += 1;
            continue;
        };
        const ent = raw[i + 1 .. semi];
        if (std.mem.eql(u8, ent, "amp")) {
            try out.append('&');
        } else if (std.mem.eql(u8, ent, "lt")) {
            try out.append('<');
        } else if (std.mem.eql(u8, ent, "gt")) {
            try out.append('>');
        } else if (std.mem.eql(u8, ent, "quot")) {
            try out.append('"');
        } else if (std.mem.eql(u8, ent, "apos")) {
            try out.append('\'');
        } else if (ent.len > 1 and ent[0] == '#') {
            const hex = ent.len > 2 and (ent[1] == 'x' or ent[1] == 'X');
            const digits = if (hex) ent[2..] else ent[1..];
            const cp = std.fmt.parseInt(u21, digits, if (hex) 16 else 10) catch {
                try out.appendSlice(raw[i .. semi + 1]);
                i = semi + 1;
                continue;
            };
            try appendCodepoint(&out, cp);
        } else {
            try out.appendSlice(raw[i .. semi + 1]);
        }
        i = semi + 1;
    }
    return out.toOwnedSlice();
}

const Parser = struct {
    a: std.mem.Allocator,
    s: []const u8,
    i: usize = 0,

    fn skipWs(self: *Parser) void {
        while (self.i < self.s.len and std.ascii.isWhitespace(self.s[self.i])) self.i += 1;
    }

    fn parse(self: *Parser) !std.array_list.Managed(Node) {
        var nodes = std.array_list.Managed(Node).init(self.a);
        while (self.i < self.s.len) {
            self.skipWs();
            if (self.i >= self.s.len) break;
            if (self.s[self.i] != '<') {
                const lt = std.mem.indexOfScalarPos(u8, self.s, self.i, '<') orelse self.s.len;
                const decoded = try decodeEntities(self.a, self.s[self.i..lt]);
                self.i = lt;
                if (decoded.len != 0) try nodes.append(.{ .text = decoded });
                continue;
            }
            if (std.mem.startsWith(u8, self.s[self.i..], "<!--")) {
                const end = std.mem.indexOfPos(u8, self.s, self.i + 4, "-->") orelse break;
                self.i = end + 3;
                continue;
            }
            if (std.mem.startsWith(u8, self.s[self.i..], "<?")) {
                const end = std.mem.indexOfPos(u8, self.s, self.i + 2, "?>") orelse break;
                self.i = end + 2;
                continue;
            }
            const gt = std.mem.indexOfScalarPos(u8, self.s, self.i + 1, '>') orelse break;
            const inside = self.s[self.i + 1 .. gt];
            self.i = gt + 1;
            if (std.mem.startsWith(u8, inside, "/")) break;

            const self_closing = inside.len > 0 and inside[inside.len - 1] == '/';
            const open = try self.a.dupe(u8, std.mem.trimEnd(u8, if (self_closing) inside[0 .. inside.len - 1] else inside, " "));
            var children = std.array_list.Managed(Node).init(self.a);
            if (!self_closing) children = try self.parse();
            try nodes.append(.{ .element = .{
                .open = open,
                .name = tagName(open),
                .children = children,
            } });
        }
        return nodes;
    }
};

fn hasElementChild(children: []const Node) bool {
    for (children) |c| if (c == .element) return true;
    return false;
}

const Sink = struct {
    a: std.mem.Allocator,
    list: *std.array_list.Managed(u8),

    fn writeAll(self: Sink, s: []const u8) !void {
        try self.list.appendSlice(s);
    }

    fn print(self: Sink, comptime fmt: []const u8, args: anytype) !void {
        const s = try std.fmt.allocPrint(self.a, fmt, args);
        defer self.a.free(s);
        try self.list.appendSlice(s);
    }
};

fn writeIndent(w: Sink, depth: usize) !void {
    var i: usize = 0;
    while (i < depth) : (i += 1) try w.writeAll("  ");
}

fn writeNode(w: Sink, node: Node, depth: usize) !void {
    switch (node) {
        .text => |t| try w.writeAll(t),
        .element => |e| {
            if (!hasElementChild(e.children.items)) {
                try w.print("<{s}>", .{e.open});
                for (e.children.items) |c| switch (c) {
                    .text => |t| try w.writeAll(t),
                    else => {},
                };
                try w.print("</{s}>", .{e.name});
                return;
            }
            try w.print("<{s}>\n", .{e.open});
            for (e.children.items) |c| {
                try writeIndent(w, depth + 1);
                try writeNode(w, c, depth + 1);
                try w.writeAll("\n");
            }
            try writeIndent(w, depth);
            try w.print("</{s}>", .{e.name});
        },
    }
}

/// Pretty-prints MathML the way WinUI Gallery's MathModeHelper.FormatMathML does:
/// XDocument.Parse(...).ToString() — 2-space indent, one element per line,
/// numeric entities decoded to their Unicode characters.
pub fn format(a: std.mem.Allocator, mathml: []const u8) ![]const u8 {
    var arena = std.heap.ArenaAllocator.init(a);
    defer arena.deinit();
    const aa = arena.allocator();
    var p = Parser{ .a = aa, .s = mathml };
    const nodes = try p.parse();
    var out = std.array_list.Managed(u8).init(aa);
    const sink = Sink{ .a = aa, .list = &out };
    for (nodes.items, 0..) |n, idx| {
        if (idx != 0) try out.append('\n');
        try writeNode(sink, n, 0);
    }
    return a.dupe(u8, out.items);
}

test "format pretty-prints MathML and decodes numeric entities" {
    const raw =
        "<mml:math xmlns:mml=\"http://www.w3.org/1998/Math/MathML\" display=\"block\">\r\n" ++
        "  <mml:mi mathcolor=\"#000000\">x</mml:mi>\r\n" ++
        "  <mml:mo mathcolor=\"#000000\">&#x2208;</mml:mo>\r\n" ++
        "  <mml:mfenced>\r\n" ++
        "    <mml:mrow>\r\n" ++
        "      <mml:mi mathcolor=\"#000000\">A</mml:mi>\r\n" ++
        "    </mml:mrow>\r\n" ++
        "  </mml:mfenced>\r\n" ++
        "  <mml:mo mathcolor=\"#000000\">&#x2194;</mml:mo>\r\n" ++
        "</mml:math>";
    const want =
        "<mml:math xmlns:mml=\"http://www.w3.org/1998/Math/MathML\" display=\"block\">\n" ++
        "  <mml:mi mathcolor=\"#000000\">x</mml:mi>\n" ++
        "  <mml:mo mathcolor=\"#000000\">\u{2208}</mml:mo>\n" ++
        "  <mml:mfenced>\n" ++
        "    <mml:mrow>\n" ++
        "      <mml:mi mathcolor=\"#000000\">A</mml:mi>\n" ++
        "    </mml:mrow>\n" ++
        "  </mml:mfenced>\n" ++
        "  <mml:mo mathcolor=\"#000000\">\u{2194}</mml:mo>\n" ++
        "</mml:math>";
    const got = try format(std.testing.allocator, raw);
    defer std.testing.allocator.free(got);
    try std.testing.expectEqualStrings(want, got);
}
