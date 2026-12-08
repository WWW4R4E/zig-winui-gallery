const std = @import("std");

const model = @import("model.zig");
const pages = @import("pages.zig");

pub const Props = struct {
    g: *const model.State,
    send: *const fn (model.Msg) void,
    tick: u64,
};

/// True when a `pages.zig` export is a page component. The canonical component
/// surface is documented in docs/gallery/page-state-migration-recipe.md §1;
/// these six members distinguish a component from a legacy `render`-only page
/// (which none of them expose). Kept as a helper so the registry below never
/// has to be edited by a page agent.
fn isComponent(comptime mod: type) bool {
    return @hasDecl(mod, "view") and
        @hasDecl(mod, "State") and
        @hasDecl(mod, "Msg") and
        @hasDecl(mod, "create") and
        @hasDecl(mod, "update") and
        @hasDecl(mod, "should_update");
}

/// `key` is the component scope key: "<route tag>:<nav epoch>". The epoch makes
/// the scope change on every navigation so a revisit creates a fresh instance
/// (and fresh page-local State). We strip the epoch to recover the route tag
/// used to select the module, but pass the *full* key to `ctx.component` so the
/// epoch stays part of the instance identity. Every route resolves through this
/// function; unknown tags fall back to the shared `empty` component.
pub fn mount(ctx: *model.VCtx, s: *const model.State, key: []const u8, send: *const fn (model.Msg) void) model.View {
    const p: Props = .{ .g = s, .send = send, .tick = s.render_tick };
    const route = if (std.mem.lastIndexOfScalar(u8, key, ':')) |i| key[0..i] else key;

    inline for (@typeInfo(pages).@"struct".decl_names) |decl_name| {
        const mod = @field(pages, decl_name);
        if (comptime isComponent(mod)) {
            if (std.mem.eql(u8, route, decl_name))
                return ctx.component(mod, key, p);
        }
    }

    if (std.mem.startsWith(u8, route, "grp-")) return ctx.component(pages.group, key, p);
    if (std.mem.eql(u8, route, "color")) return ctx.component(pages.design_color, key, p);
    if (std.mem.eql(u8, route, "geometry")) return ctx.component(pages.design_geometry, key, p);
    if (std.mem.eql(u8, route, "iconography")) return ctx.component(pages.design_iconography, key, p);
    if (std.mem.eql(u8, route, "spacing")) return ctx.component(pages.design_spacing, key, p);
    if (std.mem.eql(u8, route, "typography")) return ctx.component(pages.design_typography, key, p);
    if (std.mem.eql(u8, route, "all")) return ctx.component(pages.all_, key, p);

    const empty_tags = [_][]const u8{
        "templates",              "custom_user_controls",    "custom_xaml_conditionals",   "scratch_pad",
        "pull_to_refresh",        "table_view",              "layout_panel",               "wrap_panel",
        "animated_visual_player", "capture_element_preview", "chart",                      "ink_canvas",
        "xaml_comp_interop",      "connected_animation",     "easing_function",            "implicit_transition",
        "page_transition",        "theme_transition",        "parallax_view",              "pager_control",
        "semantic_zoom",          "app_notification",        "badge_notification_manager", "jump_list",
        "content_island",
    };
    for (empty_tags) |tag| {
        if (std.mem.eql(u8, route, tag)) return ctx.component(pages.empty, key, p);
    }
    return ctx.component(pages.empty, key, p);
}
