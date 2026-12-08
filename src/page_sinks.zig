const std = @import("std");

const model = @import("model.zig");

const Entry = struct {
    tag: []const u8 = "",
    ctx: ?*anyopaque = null,
    push: ?*const fn (*anyopaque, model.Msg) void = null,
};

var entries: [16]Entry = std.mem.zeroes([16]Entry);

pub fn register(tag: []const u8, ctx: *anyopaque, comptime push: fn (*anyopaque, model.Msg) void) void {
    for (&entries) |*e| {
        if (std.mem.eql(u8, e.tag, tag)) {
            e.ctx = ctx;
            e.push = push;
            return;
        }
        if (e.push == null) {
            e.* = .{ .tag = tag, .ctx = ctx, .push = push };
            return;
        }
    }
}

pub fn unregister(tag: []const u8, ctx: *anyopaque) void {
    for (&entries) |*e| {
        if (std.mem.eql(u8, e.tag, tag) and e.ctx != null and e.ctx.? == ctx) e.* = .{};
    }
}

pub fn deliver(tag: []const u8, msg: model.Msg) void {
    for (&entries) |e| {
        if (std.mem.eql(u8, e.tag, tag)) {
            if (e.push) |push| {
                if (e.ctx) |ctx| push(ctx, msg);
            }
            return;
        }
    }
}
