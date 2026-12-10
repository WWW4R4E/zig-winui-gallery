const std = @import("std");

const zw = @import("zig_winui_reactor");
const list_view_scroll = zw.ui.adapter.list_view_scroll;

const ce = @import("../../control_example.zig");
const model = @import("../../model.zig");
const View = model.View;
const read = model.read;
pub const Props = @import("../../page_components.zig").Props;
const rich_inline = @import("../../rich_inline.zig");
const sample_def = @import("../../sample_def.zig");
const rich = @import("../../SampleSupport/gallery_1to1_rich.zig");

pub const State = struct {
    send: *const fn (model.Msg) void,
    selection_mode: i32 = 1,
    filter_first: read.Text = .{},
    filter_last: read.Text = .{},
    filter_company: read.Text = .{},
    grouped_sticky: bool = false,
    messages: []const []const u8 = &.{"Message 1"},
    message_align: []const bool = &.{true},
    message_count: u32 = 1,
    deleted_names: []const []const u8 = &.{},
    restore_enabled: bool = false,
    save_tick: u64 = 0,
    saved_position: ?[]u8 = null,
    scroll_index: i32 = 10,
    scroll_alignment: i32 = 0,

    drag_list_a: []const []const u8 = &.{},
    drag_list_b: []const []const u8 = &.{},
    drag_item: ?read.Text = null,
    drag_from: u8 = 0,

    restore_tick: u64 = 0,
    scroll_tick: u64 = 0,

    cells: *LvCellsCtx,
};

pub const Msg = union(enum) {
    sticky_changed: bool,
    text_trimmed: bool,
    scroll_index_changed: i32,
    scroll_alignment_changed: i32,
    scroll_into_view,
    selection_mode_changed: i32,
    filter_first_changed: read.Text,
    filter_last_changed: read.Text,
    filter_company_changed: read.Text,
    send_message,
    receive_message,
    delete_contact: []const u8,
    save_position,
    restore_position,
    position_saved: []u8,
    drag_start: struct { from: u8, text: read.Text },
    drag_over,
    drag_drop: u8,
    root: model.Msg,
};

fn wrap(m: model.Msg) Msg {
    return .{ .root = m };
}

pub fn create(p: Props, _: *anyopaque) !State {
    const cells = try std.heap.page_allocator.create(LvCellsCtx);
    cells.* = .{ .state = p.g };
    const a = std.heap.page_allocator;
    const list_a = try a.dupe([]const u8, &names);
    const list_b = try a.dupe([]const u8, &drag_right_names);
    return .{ .send = p.send, .cells = cells, .drag_list_a = list_a, .drag_list_b = list_b };
}

pub fn update(st: *State, m: Msg, _: *anyopaque) void {
    switch (m) {
        .sticky_changed => |v| st.grouped_sticky = v,
        .text_trimmed => {},
        .scroll_index_changed => |v| st.scroll_index = v,
        .scroll_alignment_changed => |v| st.scroll_alignment = v,
        .scroll_into_view => st.scroll_tick += 1,
        .selection_mode_changed => |v| st.selection_mode = v,
        .filter_first_changed => |t| st.filter_first = t,
        .filter_last_changed => |t| st.filter_last = t,
        .filter_company_changed => |t| st.filter_company = t,
        .send_message => appendMessage(st, true),
        .receive_message => appendMessage(st, false),
        .delete_contact => |name| {
            var list = std.ArrayListUnmanaged([]const u8).empty;
            list.appendSlice(std.heap.page_allocator, st.deleted_names) catch {};
            list.append(std.heap.page_allocator, name) catch {};
            st.deleted_names = list.items;
        },
        .save_position => {
            st.restore_enabled = true;
            st.save_tick += 1;
        },
        .restore_position => {
            if (st.restore_enabled) st.restore_tick += 1;
        },
        .position_saved => |pos| {
            if (st.saved_position) |old| std.heap.page_allocator.free(old);
            st.saved_position = pos;
        },
        .drag_start => |d| {
            st.drag_item = d.text;
            st.drag_from = d.from;
        },
        .drag_over => {},
        .drag_drop => |to| {
            if (st.drag_item) |item| {
                const text = std.heap.page_allocator.dupe(u8, item.slice()) catch "";
                moveDragItem(st, st.drag_from, to, text);
                st.drag_item = null;
            }
        },
        .root => |rm| st.send(rm),
    }
}

fn moveDragItem(st: *State, from: u8, to: u8, text: []const u8) void {
    if (from == to or text.len == 0) return;
    const a = std.heap.page_allocator;
    const src = if (from == 0) st.drag_list_a else st.drag_list_b;
    var src_new = std.ArrayListUnmanaged([]const u8).empty;
    for (src) |s| {
        if (!std.mem.eql(u8, s, text)) src_new.append(a, s) catch {};
    }
    const dst = if (to == 0) st.drag_list_a else st.drag_list_b;
    var dst_new = std.ArrayListUnmanaged([]const u8).empty;
    dst_new.appendSlice(a, dst) catch {};
    dst_new.append(a, text) catch {};
    if (to == 0) {
        st.drag_list_a = dst_new.items;
        st.drag_list_b = src_new.items;
    } else {
        st.drag_list_b = dst_new.items;
        st.drag_list_a = src_new.items;
    }
}

pub fn should_update(a: Props, b: Props) bool {
    return a.tick != b.tick;
}

fn appendMessage(st: *State, outgoing: bool) void {
    st.message_count += 1;
    const text = std.fmt.allocPrint(std.heap.page_allocator, "Message {d}", .{st.message_count}) catch "Message";
    var list = std.ArrayListUnmanaged([]const u8).empty;
    list.appendSlice(std.heap.page_allocator, st.messages) catch {};
    list.append(std.heap.page_allocator, text) catch {};
    st.messages = list.items;
    var aligns = std.ArrayListUnmanaged(bool).empty;
    aligns.appendSlice(std.heap.page_allocator, st.message_align) catch {};
    aligns.append(std.heap.page_allocator, outgoing) catch {};
    st.message_align = aligns.items;
}

fn panel(arena: std.mem.Allocator, kids: []const View, horizontal: bool, spacing: f64) !View {
    const props = try arena.create([2]zw.ui.view.GeneratedProp);
    props.* = .{
        .{ .slot = 0, .value = .{ .number = spacing } },
        .{ .slot = 1, .value = .{ .flag = if (horizontal) 1 else 0 } },
    };
    const child = try arena.create([1]zw.ui.view.GeneratedChild);
    child.* = .{.{ .slot = 0, .views = kids }};
    return zw.ui.factories.generatedWithChildren(2, 1, zw.ui.generated_controls.Desc.stack_panel, props, child);
}

fn basicNameCell(_: *anyopaque, _: i32, row: []const u8, arena: std.mem.Allocator) anyerror!View {
    return zw.ui.factories.text(try arena.dupe(u8, row)).styled(.{
        .margin = .{ 0, 5, 0, 5 },
        .h_align = .left,
    });
}

fn messageCell(_: *anyopaque, index: i32, row: []const u8, arena: std.mem.Allocator) anyerror!View {
    return messageCellView(false, index, row, arena);
}

fn messageCellEx(_: *anyopaque, index: i32, row: []const u8, arena: std.mem.Allocator, _: *anyopaque, payload: zw.ui.view.CellPayload) anyerror!View {
    var right = false;
    if (payload.fields.len > 0) switch (payload.fields[0].value) {
        .flag => |v| right = v,
        else => {},
    };
    return messageCellView(right, index, row, arena);
}

fn messageCellView(right: bool, index: i32, text: []const u8, arena: std.mem.Allocator) anyerror!View {
    const gp = zw.ui.factories;

    const sec: u64 = 15 * 3600 + 32 * 60 + 18 + @as(u64, @intCast(@max(index, 0)));
    const stamp = try std.fmt.allocPrint(arena, "2026/11/29 {d:0>2}:{d:0>2}:{d:0>2}", .{ sec / 3600, (sec / 60) % 60, sec % 60 });
    const fg: zw.ui.view.Brush = .{ .theme = model.Theme.ref("SystemColorHighlightTextColor") };
    const msg_text = gp.text(try arena.dupe(u8, text)).styled(.{
        .padding = .{ 0, 10, 0, 0 },
        .font_size = 20,
        .foreground = fg,
    });
    const dt = gp.text(stamp).styled(.{
        .padding = .{ 0, 0, 0, 10 },
        .font_size = 15,
        .foreground = fg,
    });
    const msg_kids = try arena.alloc(View, 2);
    msg_kids[0] = msg_text;
    msg_kids[1] = dt;
    const stack = try panel(arena, msg_kids, false, 0);
    const bubble = stack.styled(.{
        .min_height = 75,
        .width = 350,
        .padding = .{ 10, 0, 0, 10 },
        .background = .{ .theme = model.Theme.ref("SystemColorHighlightColor") },
        .corner_radius = .{ 4, 4, 4, 4 },
    });
    const kids = try arena.alloc(View, 1);
    kids[0] = bubble;
    return gp.gridTemplate("*", "*", kids).styled(.{
        .margin = .{ 4, 4, 4, 4 },
        .h_align = if (right) .right else .left,
    });
}

const LvCellsCtx = struct {
    state: *const model.State,
    trim_action: ?zw.ui.view.Action = null,
    delete_actions: []const zw.ui.view.Action = &.{},
    delete_buf: [names.len]zw.ui.view.Action = undefined,
};

fn lvRowIndex(title: []const u8) u32 {
    return std.fmt.parseUnsigned(u32, if (std.mem.startsWith(u8, title, "Item ")) title[5..] else "1", 10) catch 1;
}

fn onTextTrimmed(_: model.PayloadSink, sender: ?*anyopaque) Msg {
    return .{ .text_trimmed = read.isTextTrimmedOf(sender) };
}

fn imageRowCell(app: *anyopaque, _: i32, row: []const u8, arena: std.mem.Allocator) anyerror!View {
    const c: *const LvCellsCtx = @ptrCast(@alignCast(app));
    const gp = zw.ui.factories;
    const n = lvRowIndex(row);
    const uri = try std.fmt.allocPrint(arena, "{s}SampleMedia/LandscapeImage{d}.jpg", .{ c.state.assets_base, n });
    const full = lv_dummy_texts[(n - 1) % lv_dummy_texts.len];
    const img = gp.image(uri).styled(.{ .max_height = 100, .image_stretch = .fill, .automation_name = try arena.dupe(u8, row) });
    const title = gp.text(try arena.dupe(u8, row)).styled(.{
        .apply_style = "BaseTextBlockStyle",
        .font_size = 14,
        .font_weight = 600,
        .line_height = 20,
        .h_align = .left,
        .margin = .{ 0, 0, 0, 6 },
    });

    var desc_node = gp.text(full);
    desc_node.text.on_is_text_trimmed_changed = c.trim_action;
    const desc = desc_node.styled(.{
        .apply_style = "BodyTextBlockStyle",
        .text_trimming = .character_ellipsis,
        .text_wrapping = .wrap,
        .font_weight = 400,
        .max_lines = 1,
        .max_height = 60,
        .width = 350,
        .margin = .{ 0, 0, 0, 10 },
    }).withToolTip(.{ .content = full });

    const views = 100 + (n * 37) % 899;
    const likes = 10 + (n * 7) % 89;
    const meta_kids = try arena.alloc(View, 5);
    meta_kids[0] = gp.text(try std.fmt.allocPrint(arena, "{d}", .{views})).styled(.{ .apply_style = "CaptionTextBlockStyle", .margin = .{ 0, 0, 0, 0 } });
    meta_kids[1] = gp.text(" Views ").styled(.{ .apply_style = "CaptionTextBlockStyle" });
    meta_kids[2] = gp.text(" \u{22c5} ").styled(.{ .apply_style = "CaptionTextBlockStyle" });
    meta_kids[3] = gp.text(try std.fmt.allocPrint(arena, "{d}", .{likes})).styled(.{ .apply_style = "CaptionTextBlockStyle", .margin = .{ 5, 0, 0, 0 } });
    meta_kids[4] = gp.text(" Likes").styled(.{ .apply_style = "CaptionTextBlockStyle" });
    const meta = try panel(arena, meta_kids, true, 0);

    const stack_kids = try arena.alloc(View, 3);
    stack_kids[0] = title;
    stack_kids[1] = desc;
    stack_kids[2] = meta;
    const text_stack = (try panel(arena, stack_kids, false, 0)).styled(.{ .grid_column = 1, .margin = .{ 12, 0, 0, 0 } });

    const rows = try arena.alloc(model.GridLength, 1);
    rows[0] = .{ .auto = {} };
    const cols = try arena.alloc(model.GridLength, 2);
    cols[0] = .{ .auto = {} };
    cols[1] = .{ .star = 1 };
    const kids = try arena.alloc(View, 2);
    kids[0] = img.styled(.{ .grid_column = 0, .min_width = 150 });
    kids[1] = text_stack;
    return gp.grid(rows, cols, kids).styled(.{ .margin = .{ 0, 12, 0, 12 }, .automation_name = try arena.dupe(u8, row) });
}

fn companyOf(row: []const u8) []const u8 {
    inline for (.{ &lv_contacts, &drag_right_contacts }) |table| {
        for (table) |c| {
            var buf: [128]u8 = undefined;
            const full = std.fmt.bufPrint(&buf, "{s} {s}", .{ c.first, c.last }) catch continue;
            if (std.mem.eql(u8, row, full)) return c.company;
        }
    }
    return "";
}

fn contactCellView(app: *anyopaque, index: i32, row: []const u8, arena: std.mem.Allocator, with_flyout: bool) anyerror!View {
    const c: *const LvCellsCtx = @ptrCast(@alignCast(app));
    const gp = zw.ui.factories;

    const flyout_items = try arena.alloc(zw.ui.ir.MenuItemSpec, 1);
    if (with_flyout) {
        const act: ?zw.ui.view.Action = if (index >= 0 and index < @as(i32, @intCast(c.delete_actions.len)))
            c.delete_actions[@intCast(index)]
        else
            null;
        flyout_items[0] = .{
            .text = "Delete",
            .click = if (act) |a| zw.ui.view.toHandlerRef(a) else null,
        };
    }

    const no_props = try arena.create([0]zw.ui.view.GeneratedProp);
    const no_kids = try arena.create([0]zw.ui.view.GeneratedChild);
    const ellipse = zw.ui.factories.generatedWithChildren(0, 0, zw.ui.generated_controls.Desc.ellipse, no_props, no_kids).styled(.{
        .grid_row_span = 2,
        .width = 32,
        .height = 32,
        .margin = .{ 6, 6, 6, 6 },
        .h_align = .center,
        .v_align = .center,
        .fill = .{ .theme = model.Theme.ref("ControlStrongFillColorDefaultBrush") },
    });
    const name = gp.text(try arena.dupe(u8, row)).styled(.{
        .apply_style = "BaseTextBlockStyle",
        .grid_column = 1,
        .margin = .{ 12, 6, 0, 0 },
    });
    const company = gp.text(companyOf(row)).styled(.{
        .apply_style = "BodyTextBlockStyle",
        .grid_column = 1,
        .grid_row = 1,
        .margin = .{ 12, 0, 0, 6 },
    });
    const rows = [_]model.GridLength{ .{ .star = 1 }, .{ .star = 1 } };
    const cols = [_]model.GridLength{ .{ .auto = {} }, .{ .star = 1 } };
    const kids = try arena.alloc(View, 3);
    kids[0] = ellipse;
    kids[1] = name;
    kids[2] = company;
    const grid = gp.grid(&rows, &cols, kids);
    if (with_flyout) return grid.withContextFlyout(flyout_items);
    return grid;
}

fn contactRowCell(app: *anyopaque, index: i32, row: []const u8, arena: std.mem.Allocator) anyerror!View {
    return contactCellView(app, index, row, arena, true);
}
fn contactPlainCell(app: *anyopaque, index: i32, row: []const u8, arena: std.mem.Allocator) anyerror!View {
    return contactCellView(app, index, row, arena, false);
}
fn plainRowCell(_: *anyopaque, _: i32, row: []const u8, arena: std.mem.Allocator) anyerror!View {
    return zw.ui.factories.text(try arena.dupe(u8, row)).styled(.{ .margin = .{ 0, 8, 0, 8 } });
}

fn groupHeaderCell(_: *anyopaque, _: i32, key: []const u8, arena: std.mem.Allocator) anyerror!View {
    const label = zw.ui.factories.text(try arena.dupe(u8, key)).styled(.{
        .apply_style = "TitleTextBlockStyle",
        .accessibility_view = .raw,
    });
    const label_view = try arena.create(View);
    label_view.* = label;
    const no_props = try arena.create([0]zw.ui.view.GeneratedProp);
    const kids = try arena.create([1]zw.ui.view.GeneratedChild);
    kids[0] = .{ .slot = 0, .view = label_view };
    return zw.ui.factories.generatedWithChildren(0, 1, zw.ui.generated_controls.Desc.border, no_props, kids).styled(.{
        .accessibility_view = .raw,
    });
}

const ScrollEffectCtx = struct {
    slot: ?*zw.ui.ir.RefSlot,
    target: []const u8,
    alignment: zw.ui.ir.ScrollIntoViewAlignment,
};

fn scrollIntoViewEffect(raw: ?*anyopaque) ?*anyopaque {
    const c: *const ScrollEffectCtx = @ptrCast(@alignCast(raw.?));
    if (c.slot) |slot| list_view_scroll.scrollIntoView(slot, c.target, c.alignment) catch {};
    return null;
}

const PersistEffectCtx = struct {
    slot: ?*zw.ui.ir.RefSlot,
    position: []const u8 = "",
    send: ?zw.ui.view.Action = null,
};
fn identityKey(s: []const u8) []const u8 {
    return s;
}
fn savePositionEffect(raw: ?*anyopaque) ?*anyopaque {
    const c: *const PersistEffectCtx = @ptrCast(@alignCast(raw.?));
    const slot = c.slot orelse return null;
    var pos = list_view_scroll.getRelativeScrollPosition(slot, identityKey) catch return null;
    if (c.send) |send| {
        _ = send.invoke(send.ctx, null, @ptrCast(&pos));
    } else {
        std.heap.page_allocator.free(pos);
    }
    return null;
}
fn restorePositionEffect(raw: ?*anyopaque) ?*anyopaque {
    const c: *const PersistEffectCtx = @ptrCast(@alignCast(raw.?));
    const slot = c.slot orelse return null;
    if (c.position.len == 0) return null;
    list_view_scroll.setRelativeScrollPosition(slot, c.position, identityKey) catch {};
    return null;
}
fn positionSavedMsg(_: model.PayloadSink, _: ?*anyopaque, args: ?*anyopaque) Msg {
    const p: *const []u8 = @ptrCast(@alignCast(args.?));
    return .{ .position_saved = p.* };
}

fn lvIndexChanged(value: f64) Msg {
    return .{ .scroll_index_changed = @intFromFloat(value) };
}
fn lvAlignmentChanged(index: i32) Msg {
    return .{ .scroll_alignment_changed = index };
}

fn dragStartFill(comptime from: u8) type {
    return struct {
        fn fill(_: model.PayloadSink, _: ?*anyopaque, args: ?*anyopaque) Msg {
            const t = read.dragItemsStartingTextOf(args);
            const raw = t.slice();

            const text = if (std.mem.indexOfScalar(u8, raw, '|')) |bar| raw[bar + 1 ..] else raw;
            _ = read.dragSetData(args, "Text", text);
            return .{ .drag_start = .{ .from = from, .text = read.Text.fromSlice(text) } };
        }
    };
}
fn dragOverFill(_: model.PayloadSink, _: ?*anyopaque, args: ?*anyopaque) Msg {
    _ = read.dragAcceptOperation(args, zw.generated.DataPackageOperation.Move);
    return .drag_over;
}
fn dragDropFill(comptime to: u8) type {
    return struct {
        fn fill(_: model.PayloadSink, _: ?*anyopaque, args: ?*anyopaque) Msg {
            _ = read.dragAcceptOperation(args, zw.generated.DataPackageOperation.Move);
            return .{ .drag_drop = to };
        }
    };
}

const contacts_txt = @embedFile("../../SampleSupport/Contacts.txt");
const LvContact = struct { first: []const u8, last: []const u8, company: []const u8 };

fn contactLineCount(comptime txt: []const u8) usize {
    @setEvalBranchQuota(20000);
    var n: usize = 0;
    var it = std.mem.splitScalar(u8, txt, '\n');
    while (it.next()) |line| {
        if (std.mem.trimEnd(u8, line, "\r").len != 0) n += 1;
    }
    return n;
}

fn parseContacts(comptime txt: []const u8) [contactLineCount(txt) / 3]LvContact {
    @setEvalBranchQuota(20000);
    var out: [contactLineCount(txt) / 3]LvContact = undefined;
    var fields: [3][]const u8 = undefined;
    var fi: usize = 0;
    var ci: usize = 0;
    var it = std.mem.splitScalar(u8, txt, '\n');
    while (it.next()) |line| {
        const value = std.mem.trimEnd(u8, line, "\r");
        if (value.len == 0) continue;
        fields[fi] = value;
        fi += 1;
        if (fi == 3) {
            out[ci] = .{ .first = fields[0], .last = fields[1], .company = fields[2] };
            ci += 1;
            fi = 0;
        }
    }
    return out;
}

const lv_contacts = parseContacts(contacts_txt);

const names = blk: {
    var out: [lv_contacts.len][]const u8 = undefined;
    for (lv_contacts, 0..) |c, i| {
        out[i] = std.fmt.comptimePrint("{s} {s}", .{ c.first, c.last });
    }
    break :blk out;
};

fn buildGroups(a: std.mem.Allocator) []const zw.ui.view.GroupSpec {
    var keys = std.ArrayListUnmanaged(u8).empty;
    var buckets = std.ArrayListUnmanaged(std.ArrayListUnmanaged([]const u8)).empty;
    for (lv_contacts) |c| {
        if (c.last.len == 0) continue;
        const key = std.ascii.toUpper(c.last[0]);
        var gi: usize = 0;
        while (gi < keys.items.len and keys.items[gi] != key) : (gi += 1) {}
        if (gi == keys.items.len) {
            keys.append(a, key) catch return &.{};
            buckets.append(a, .empty) catch return &.{};
        }
        const full = std.fmt.allocPrint(a, "{s} {s}", .{ c.first, c.last }) catch return &.{};
        buckets.items[gi].append(a, full) catch return &.{};
    }
    var i: usize = 1;
    while (i < keys.items.len) : (i += 1) {
        const key = keys.items[i];
        const bucket = buckets.items[i];
        var j: usize = i;
        while (j > 0 and keys.items[j - 1] > key) : (j -= 1) {
            keys.items[j] = keys.items[j - 1];
            buckets.items[j] = buckets.items[j - 1];
        }
        keys.items[j] = key;
        buckets.items[j] = bucket;
    }
    const out = a.alloc(zw.ui.view.GroupSpec, keys.items.len) catch return &.{};
    for (out, 0..) |*g, idx| {
        const key_buf = a.alloc(u8, 1) catch return &.{};
        key_buf[0] = keys.items[idx];
        g.* = .{ .key = key_buf, .items = buckets.items[idx].items };
    }
    return out;
}

const drag_right_contacts = [_]LvContact{
    .{ .first = "John", .last = "Doe", .company = "ABC Printers" },
    .{ .first = "Jane", .last = "Doe", .company = "XYZ Refrigerators" },
    .{ .first = "Santa", .last = "Claus", .company = "North Pole Toy Factory Inc." },
};
const drag_right_names = blk: {
    var out: [drag_right_contacts.len][]const u8 = undefined;
    for (drag_right_contacts, 0..) |c, i| {
        out[i] = std.fmt.comptimePrint("{s} {s}", .{ c.first, c.last });
    }
    break :blk out;
};

const image_items = [_][]const u8{
    "Item 1", "Item 2", "Item 3", "Item 4",
    "Item 5", "Item 6", "Item 7", "Item 8",
};

const prose_style: model.Style = .{
    .foreground = .{ .theme = model.Theme.primary_text },
    .font_size = 14,
    .text_wrapping = .wrap,
    .margin = .{ 0, 0, 0, 16 },
};

const lv_border: model.Style = .{
    .border_thickness = .{ 1, 1, 1, 1 },
    .border_brush = .{ .theme = model.Theme.ref("ControlStrongStrokeColorDefaultBrush") },
};

fn para(ctx: anytype, text: []const u8) View {
    return ctx.text(text).styled(prose_style);
}

const source_basic = @embedFile("ListViewBasic.txt");

const source_selection = @embedFile("ListViewSelection.txt");

const source_dragdrop = @embedFile("ListViewDragdrop.txt");

const source_grouped = @embedFile("ListViewGrouped.txt");

const source_filtering =
    "--- header\n" ++
    "ListView with filtering\n" ++
    "--- xaml\n" ++
    \\<!-- XAML Code -->
    \\
    \\<!-- The ListView's ItemsSource is an ObservableCollection<Contact> that is defined and bound
    \\in the code-behind, called contactsFiltered. This ListView uses the same DataTemplate as the
    \\samples above it, called ContactListViewTemplate - you can see its definition above. -->
    \\
    \\<ListView
    \\    x:Name="FilteredListView"
    \\    ItemTemplate="{StaticResource ContactListViewTemplate}"
    \\    SelectionMode="Single"
    \\    ShowsScrollingPlaceholders="True"
    \\    Height="400"
    \\    Width="400"
    \\    BorderThickness="1"
    \\    BorderBrush="{ThemeResource SystemControlForegroundBaseMediumLowBrush}"/>
    \\
    \\<!-- The textboxes used for filtering are shown below: -->
    \\<StackPanel Width="200">
    \\    <TextBlock Margin="8,8,8,4" Style="{ThemeResource BaseTextBlockStyle}">Filter by...</TextBlock>
    \\    <TextBox x:Name="FilterByFirstName" Width="150" Header="First name" Margin="8"
    ++ "\n\t     HorizontalAlignment=\"Left\" TextChanged=\"OnFilterChanged\"/>\n    <TextBox x:Name=\"FilterByLastName\" Width=\"150\" Header=\"Last name\" Margin=\"8\"" ++ "\n\t     HorizontalAlignment=\"Left\" TextChanged=\"OnFilterChanged\"/>\n    <TextBox x:Name=\"FilterByCompany\" Width=\"150\" Header=\"Company\" Margin=\"8\" " ++ "\n\t     HorizontalAlignment=\"Left\" TextChanged=\"OnFilterChanged\"/>\n" ++
    \\</StackPanel>
    ;

const source_messaging = @embedFile("ListViewMessaging.txt");

const source_images = @embedFile("ListViewImages.txt");

const source_context = @embedFile("ListViewContext.txt");

const source_restore = @embedFile("ListViewRestore.txt");

const source_scroll = @embedFile("ListViewScroll.txt");

fn lv2ContainsIgnoreCase(haystack: []const u8, needle: []const u8) bool {
    if (needle.len == 0) return true;
    if (needle.len > haystack.len or needle.len > 256 or haystack.len > 256) return false;
    var hbuf: [256]u8 = undefined;
    var nbuf: [256]u8 = undefined;
    const hl = std.ascii.lowerString(&hbuf, haystack);
    const nl = std.ascii.lowerString(&nbuf, needle);
    return std.mem.indexOf(u8, hl, nl) != null;
}

const selection_paras = [_]rich_inline.ParagraphSpec{
    .{ .runs = &.{.{ .text = "You can enable four different selection modes on the right." }} },
    .{ .runs = &.{
        .{ .text = "None", .bold = true },
        .{ .text = " disables selection all together." },
    } },
    .{ .runs = &.{
        .{ .text = "Single", .bold = true },
        .{ .text = " allows for only one item to be selected in the list." },
    } },
    .{ .runs = &.{
        .{ .text = "Multiple", .bold = true },
        .{ .text = " causes checkboxes to appear next to items, so that multiple items can be chosen from the list." },
    } },
    .{ .runs = &.{
        .{ .text = "Extended", .bold = true },
        .{ .text = " allows the user to select multiple items by using Ctrl+Click to select the individual items they want, or Shift+Click to select a range of contiguous items." },
    } },
};

const lv_dummy_texts = [_][]const u8{
    "Lorem ipsum dolor sit amet, consectetur adipiscing elit. Integer id facilisis lectus. Cras nec convallis ante, quis pulvinar tellus. Integer dictum accumsan pulvinar. Pellentesque eget enim sodales sapien vestibulum consequat.",
    "Nullam eget mattis metus. Donec pharetra, tellus in mattis tincidunt, magna ipsum gravida nibh, vitae lobortis ante odio vel quam.",
    "Quisque accumsan pretium ligula in faucibus. Mauris sollicitudin augue vitae lorem cursus condimentum quis ac mauris. Pellentesque quis turpis non nunc pretium sagittis. Nulla facilisi. Maecenas eu lectus ante. Proin eleifend vel lectus non tincidunt. Fusce condimentum luctus nisi, in elementum ante tincidunt nec.",
    "Aenean in nisl at elit venenatis blandit ut vitae lectus. Praesent in sollicitudin nunc. Pellentesque justo augue, pretium at sem lacinia, scelerisque semper erat. Ut cursus tortor at metus lacinia dapibus.",
    "Ut consequat magna luctus justo egestas vehicula. Integer pharetra risus libero, et posuere justo mattis et.",
    "Proin malesuada, libero vitae aliquam venenatis, diam est faucibus felis, vitae efficitur erat nunc non mauris. Suspendisse at sodales erat.",
    "Aenean vulputate, turpis non tincidunt ornare, metus est sagittis erat, id lobortis orci odio eget quam. Suspendisse ex purus, lobortis quis suscipit a, volutpat vitae turpis.",
    "Duis facilisis, quam ut laoreet commodo, elit ex aliquet massa, non varius tellus lectus et nunc. Donec vitae risus ut ante pretium semper. Phasellus consectetur volutpat orci, eu dapibus turpis. Fusce varius sapien eu mattis pharetra.",
};

fn lv2MakeFilterFirst(text: []const u8) Msg {
    return .{ .filter_first_changed = read.Text.fromSlice(text) };
}
fn lv2MakeFilterLast(text: []const u8) Msg {
    return .{ .filter_last_changed = read.Text.fromSlice(text) };
}
fn lv2MakeFilterCompany(text: []const u8) Msg {
    return .{ .filter_company_changed = read.Text.fromSlice(text) };
}
fn lv2SelectionModeChanged(index: i32) Msg {
    return .{ .selection_mode_changed = index };
}

fn lv2Contacts5(a: std.mem.Allocator) ![]const []const u8 {
    const out = try a.alloc([]const u8, lv_contacts.len);
    for (lv_contacts, 0..) |c, i|
        out[i] = try std.fmt.allocPrint(a, "{d}. {s} {s}", .{ i + 1, c.first, c.last });
    return out;
}

fn lv2Contacts6(a: std.mem.Allocator) ![]const []const u8 {
    const out = try a.alloc([]const u8, lv_contacts.len * 10);
    var n: usize = 1;
    for (0..10) |_| {
        for (lv_contacts) |c| {
            out[n - 1] = try std.fmt.allocPrint(a, "{d}. {s} {s}", .{ n, c.first, c.last });
            n += 1;
        }
    }
    return out;
}

pub fn view(st: *const State, p: Props, ctx: *zw.ui.component.ViewCtx(Msg)) View {
    const a = ctx.arena.allocator();
    const s = p.g;
    const fallback = model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    const cards = a.alloc(View, 10) catch return fallback;

    const basic_example = ctx.vstack(0, &.{
        para(ctx, "This is a basic ListView that has the full source code below. Other samples on this page display only the additional markup needed to customize a simple ListView like this one."),
        ctx.listViewWithCells(&names, .{ .ctx = st.cells, .build = basicNameCell }, 1, null).styled(.{
            .width = 350,
            .height = 400,
            .h_align = .left,
        }).styled(lv_border),
    });
    cards[0] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_basic, "header"),
        .example = basic_example,
        .source = sample_def.section(source_basic, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    const selection_example = ctx.vstack(0, &.{
        rich.block(ctx, "lv2-selection-rich", &selection_paras, null).styled(.{ .margin = .{ 0, 0, 0, 15 } }),
        ctx.listViewWithCells(&names, .{ .ctx = st.cells, .build = contactPlainCell }, st.selection_mode, null).styled(.{
            .width = 400,
            .height = 400,
            .h_align = .left,
        }).styled(lv_border),
    });
    const selection_options = ctx.comboBoxWithPayload(
        &.{ "None", "Single", "Multiple", "Extended" },
        ctx.selectionChanged("lv2-selection-mode", lv2SelectionModeChanged),
        .{ .header = "SelectionMode" },
    ).styled(.{ .selected_index = st.selection_mode, .margin = .{ 0, 12, 0, 0 } });
    cards[1] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_selection, "header"),
        .example = selection_example,
        .options = selection_options,
        .source = sample_def.section(source_selection, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    const drag_cfg = zw.ui.factories.ListViewFullConfig{
        .can_drag_items = true,
        .can_reorder_items = true,
        .margin = .{ 12, 12, 12, 12 },
    };
    const a_items = a.dupe([]const u8, st.drag_list_a) catch &.{};
    const b_items = a.dupe([]const u8, st.drag_list_b) catch &.{};
    var list_a = ctx.listViewWithDragEvents(a_items, drag_cfg, .{
        .on_drag_items_starting = ctx.payloadArgs("lv3-a-start", dragStartFill(0).fill),
        .on_drag_enter = ctx.payloadArgs("lv3-a-enter", dragOverFill),
        .on_drag_over = ctx.payloadArgs("lv3-a-over", dragOverFill),
        .on_drop = ctx.payloadArgs("lv3-a-drop", dragDropFill(0).fill),
    });
    list_a.list_view.builder = .{ .ctx = st.cells, .build = contactPlainCell };
    var list_b = ctx.listViewWithDragEvents(b_items, drag_cfg, .{
        .on_drag_items_starting = ctx.payloadArgs("lv3-b-start", dragStartFill(1).fill),
        .on_drag_enter = ctx.payloadArgs("lv3-b-enter", dragOverFill),
        .on_drag_over = ctx.payloadArgs("lv3-b-over", dragOverFill),
        .on_drop = ctx.payloadArgs("lv3-b-drop", dragDropFill(1).fill),
    });
    list_b.list_view.builder = .{ .ctx = st.cells, .build = contactPlainCell };
    const drag_rows = a.create([2]model.GridLength) catch return fallback;
    drag_rows.* = .{ .{ .auto = {} }, .{ .auto = {} } };
    const drag_cols = a.create([2]model.GridLength) catch return fallback;
    drag_cols.* = .{ .{ .star = 1 }, .{ .star = 1 } };
    const drag_kids = a.create([3]View) catch return fallback;
    drag_kids[0] = zw.ui.factories.text("In these ListView controls, you can drag and drop within a list to reorder items, or drag and drop between lists to move items.").styled(.{
        .apply_style = "BodyTextBlockStyle",
    });
    drag_kids[1] = list_a.styled(.{ .grid_row = 1, .grid_column = 0, .height = 400, .min_width = 350, .allow_drop = true }).styled(lv_border);
    drag_kids[2] = list_b.styled(.{ .grid_row = 1, .grid_column = 1, .height = 400, .min_width = 350, .allow_drop = true }).styled(lv_border);
    const drag_example = zw.ui.factories.grid(drag_rows, drag_cols, drag_kids);
    cards[2] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_dragdrop, "header"),
        .example = drag_example,
        .source = sample_def.section(source_dragdrop, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    const groups = buildGroups(a);
    const grouped_panel: []const u8 = if (st.grouped_sticky) "items_stack:v|sticky" else "items_stack:v";
    var grouped_list = ctx.listViewFull(&names, .{
        .items_panel = grouped_panel,
        .group_items = groups,
        .sticky_group_headers = st.grouped_sticky,
        .group_header_builder = .{ .ctx = st.cells, .build = groupHeaderCell },
    });
    grouped_list.list_view.builder = .{ .ctx = st.cells, .build = contactPlainCell };
    const grouped_example = ctx.vstack(0, &.{
        para(ctx, "Switch the toggle on the right to enable sticky group headers, which makes the headers stay put at the top of the ListView while scrolling."),
        grouped_list.styled(.{ .width = 400, .height = 400, .h_align = .left }).styled(lv_border),
    });
    cards[3] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_grouped, "header"),
        .example = grouped_example,
        .options = ctx.toggleSwitchWith(
            .{ .sticky_changed = !st.grouped_sticky },
            .{ .header = "Sticky Headers" },
        ),
        .source = sample_def.section(source_grouped, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    var filtered_names = std.ArrayListUnmanaged([]const u8).empty;
    for (lv_contacts) |c| {
        if (lv2ContainsIgnoreCase(c.first, st.filter_first.slice()) and
            lv2ContainsIgnoreCase(c.last, st.filter_last.slice()) and
            lv2ContainsIgnoreCase(c.company, st.filter_company.slice()))
        {
            filtered_names.append(a, std.fmt.allocPrint(a, "{s} {s}", .{ c.first, c.last }) catch c.first) catch {};
        }
    }
    const filtering_options = ctx.vstack(0, &.{
        ctx.text("Filter by...").styled(.{
            .apply_style = "BaseTextBlockStyle",
            .margin = .{ 8, 8, 8, 4 },
        }),
        ctx.textBoxFull(.{
            .value = st.filter_first.slice(),
            .header = "First name",
            .margin = .{ 8, 8, 8, 8 },
            .h_align = .stretch,
            .on_text_changed = ctx.textChanged("lv2-filter-first", lv2MakeFilterFirst),
        }),
        ctx.textBoxFull(.{
            .value = st.filter_last.slice(),
            .header = "Last name",
            .margin = .{ 8, 8, 8, 8 },
            .h_align = .stretch,
            .on_text_changed = ctx.textChanged("lv2-filter-last", lv2MakeFilterLast),
        }),
        ctx.textBoxFull(.{
            .value = st.filter_company.slice(),
            .header = "Company",
            .margin = .{ 8, 8, 8, 8 },
            .h_align = .stretch,
            .on_text_changed = ctx.textChanged("lv2-filter-company", lv2MakeFilterCompany),
        }),
    }).styled(.{ .width = 200 });
    var filtered_list = ctx.listViewFull(filtered_names.items, .{});
    filtered_list.list_view.builder = .{ .ctx = st.cells, .build = contactPlainCell };
    cards[4] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_filtering, "header"),
        .example = filtered_list.styled(.{ .width = 400, .height = 400 }).styled(lv_border),
        .options = filtering_options,
        .source = sample_def.section(source_filtering, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    const msg_payloads = a.alloc(zw.ui.view.CellPayload, st.messages.len) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    for (st.messages, 0..) |_, i| {
        const fields = a.alloc(zw.ui.view.CellField, 1) catch continue;
        fields[0] = .{ .name = "MsgAlignment", .value = .{ .flag = if (i < st.message_align.len) st.message_align[i] else false } };
        msg_payloads[i] = .{ .tag = 1, .fields = fields };
    }
    var message_list = ctx.listViewWithCells(st.messages, .{
        .ctx = st.cells,
        .build = messageCell,
        .build_ex = messageCellEx,
        .payloads = msg_payloads,
    }, 1, null);
    message_list.list_view.items_panel = "items_stack:v|bottom|keep_last_item_in_view";
    message_list.list_view.item_container_style = .{ .h_align = .stretch };
    const messaging_example = ctx.vstack(0, &.{
        para(ctx, "This ListView is inverted to grow from the bottom up. It's a good way to display logs or messages, with most recent at the bottom."),
        message_list.styled(.{ .height = 400 }).styled(lv_border),
    });
    const messaging_options = ctx.vstack(0, &.{
        ctx.button("Send Message", .send_message).styled(.{ .margin = .{ 0, 0, 0, 10 } }),
        ctx.button("Receive Message", .receive_message),
    }).styled(.{ .h_align = .right });
    cards[5] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_messaging, "header"),
        .example = messaging_example,
        .options = messaging_options,
        .source = sample_def.section(source_messaging, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    st.cells.trim_action = ctx.payload("lv7-trim", onTextTrimmed);
    const lv7_builder: zw.ui.view.CellBuilder = .{ .ctx = st.cells, .build = imageRowCell };
    const images_example = ctx.vstack(0, &.{
        ctx.listViewWithCells(&image_items, lv7_builder, 1, null).styled(.{
            .height = 400,
            .min_width = 550,
            .allow_drop = true,
            .can_drag_items = true,
            .can_reorder_items = true,
        }).styled(lv_border),
    });
    cards[6] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_images, "header"),
        .example = images_example,
        .source = sample_def.section(source_images, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    var lv8_live = std.ArrayListUnmanaged([]const u8).empty;
    for (names) |name| {
        var deleted = false;
        for (st.deleted_names) |d| {
            if (std.mem.eql(u8, d, name)) {
                deleted = true;
                break;
            }
        }
        if (!deleted) lv8_live.append(a, name) catch {};
    }
    const live_contacts = @min(lv8_live.items.len, st.cells.delete_buf.len);
    for (0..live_contacts) |i| {
        st.cells.delete_buf[i] = ctx.bindAuto(.{ .delete_contact = lv8_live.items[i] });
    }
    st.cells.delete_actions = st.cells.delete_buf[0..live_contacts];
    const lv8_builder: zw.ui.view.CellBuilder = .{ .ctx = st.cells, .build = contactRowCell };
    const context_example = ctx.vstack(0, &.{
        para(ctx, "This ListView allows users to right click to open a context menu. In this case, the context menu provides the option to delete an entry."),
        ctx.listViewWithCells(lv8_live.items, lv8_builder, 1, null).styled(.{
            .width = 400,
            .height = 400,
            .h_align = .left,
            .border_thickness = .{ 1, 1, 1, 1 },
        }),
    });
    cards[7] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_context, "header"),
        .example = context_example,
        .source = sample_def.section(source_context, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    const restore_ref = ctx.useRef(?*zw.ui.ir.RefSlot, "lv-restore-ref", null);
    if (restore_ref.value == null) restore_ref.value = ctx.elementRef();
    const contacts5 = lv2Contacts5(a) catch &.{};
    const save_ctx = a.create(PersistEffectCtx) catch return fallback;
    save_ctx.* = .{
        .slot = restore_ref.value.?,
        .send = ctx.payloadArgs("lv9-save-send", positionSavedMsg),
    };
    ctx.useEffect("lv9-save", st.save_tick, @ptrCast(save_ctx), savePositionEffect, null);
    const restore_ctx = a.create(PersistEffectCtx) catch return fallback;
    restore_ctx.* = .{
        .slot = restore_ref.value.?,
        .position = st.saved_position orelse "",
    };
    ctx.useEffect("lv9-restore", st.restore_tick, @ptrCast(restore_ctx), restorePositionEffect, null);
    const restore_options = ctx.vstack(8, &.{
        ctx.button("Save position", .save_position),
        ctx.button("Restore position", .restore_position).styled(.{
            .is_enabled = st.restore_enabled,
        }),
    });
    cards[8] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_restore, "header"),
        .example = ctx.listViewWithCells(contacts5, .{ .ctx = st.cells, .build = plainRowCell }, 1, null).withListViewScrollRef(restore_ref.value.?).styled(.{
            .width = 400,
            .height = 220,
            .h_align = .left,
        }).styled(lv_border),
        .options = restore_options,
        .source = sample_def.section(source_restore, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    const scroll_ref = ctx.useRef(?*zw.ui.ir.RefSlot, "lv-scroll-ref", null);
    if (scroll_ref.value == null) scroll_ref.value = ctx.elementRef();

    const contacts6 = lv2Contacts6(a) catch &.{};
    const scroll_target: []const u8 = if (contacts6.len > 0 and st.scroll_index >= 0 and st.scroll_index < @as(i32, @intCast(contacts6.len)))
        contacts6[@intCast(st.scroll_index)]
    else if (contacts6.len > 0)
        contacts6[0]
    else
        "";
    const scroll_effect_ctx = a.create(ScrollEffectCtx) catch return model.pageAs(Msg, ctx, s, "", "", &.{}, wrap);
    scroll_effect_ctx.* = .{
        .slot = scroll_ref.value.?,
        .target = scroll_target,
        .alignment = if (st.scroll_alignment == 1) .leading else .default,
    };
    ctx.useEffect("lv10-scroll", st.scroll_tick, @ptrCast(scroll_effect_ctx), scrollIntoViewEffect, null);
    const scroll_options = ctx.vstack(8, &.{
        ctx.numberBox(.{
            .value = @floatFromInt(st.scroll_index),
            .header = "Index",
            .minimum = 0,
            .maximum = 999,
            .small_change = 1,
            .large_change = 10,
            .validation_mode = zw.ui.generated_controls.NumberBoxValidationMode.invalid_input_overwritten,
            .spin_button_placement = .@"inline",
            .on_value_changed = ctx.valueChanged("lv10-index", lvIndexChanged),
        }),
        ctx.comboBoxWithPayload(&.{ "Default", "Leading" }, ctx.selectionChanged("lv10-align", lvAlignmentChanged), .{
            .header = "Alignment",
        }).styled(.{ .selected_index = st.scroll_alignment }),
        ctx.button("Scroll into view", .scroll_into_view),
    });
    cards[9] = ce.renderAs(Msg, ctx, .{
        .header = sample_def.section(source_scroll, "header"),
        .example = ctx.listViewWithCells(contacts6, .{ .ctx = st.cells, .build = plainRowCell }, 1, null).withListViewScrollRef(scroll_ref.value.?).styled(.{
            .width = 400,
            .height = 220,
            .h_align = .left,
        }).styled(lv_border),
        .options = scroll_options,
        .source = sample_def.section(source_scroll, "xaml"),
        .source_open = s.source_open,
    }, wrap);

    return model.pageAs(Msg, ctx, s, "ListView", "", cards, wrap);
}
