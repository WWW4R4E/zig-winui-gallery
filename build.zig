const std = @import("std");

pub const winappsdk_version = "2.6.5.0";

const control_images = [_][]const u8{
    "ControlImages/Accessibility.png",
    "ControlImages/Acrylic.png",
    "ControlImages/AnimatedIcon.png",
    "ControlImages/AnimatedVisualPlayer.png",
    "ControlImages/AnimationInterop.png",
    "ControlImages/AnnotatedScrollBar.png",
    "ControlImages/AppBarButton.png",
    "ControlImages/AppBarSeparator.png",
    "ControlImages/AppBarToggleButton.png",
    "ControlImages/AppNotification.png",
    "ControlImages/AppWindow.png",
    "ControlImages/AutoSuggestBox.png",
    "ControlImages/BadgeNotification.png",
    "ControlImages/Border.png",
    "ControlImages/BreadcrumbBar.png",
    "ControlImages/Button.png",
    "ControlImages/CalendarDatePicker.png",
    "ControlImages/CalendarView.png",
    "ControlImages/Canvas.png",
    "ControlImages/CaptureElement.png",
    "ControlImages/Chart.png",
    "ControlImages/Checkbox.png",
    "ControlImages/Clipboard.png",
    "ControlImages/CodeTagIcon.png",
    "ControlImages/ColorPaletteResources.png",
    "ControlImages/ColorPicker.png",
    "ControlImages/ComboBox.png",
    "ControlImages/CommandBar.png",
    "ControlImages/CommandBarFlyout.png",
    "ControlImages/CompactSizing.png",
    "ControlImages/ConnectedAnimation.png",
    "ControlImages/ContentDialog.png",
    "ControlImages/ContentIsland.png",
    "ControlImages/CustomControls.png",
    "ControlImages/DataGrid.png",
    "ControlImages/DatePicker.png",
    "ControlImages/DropDownButton.png",
    "ControlImages/EasingFunction.png",
    "ControlImages/Expander.png",
    "ControlImages/FlipView.png",
    "ControlImages/Flyout.png",
    "ControlImages/Grid.png",
    "ControlImages/GridView.png",
    "ControlImages/HyperlinkButton.png",
    "ControlImages/IconElement.png",
    "ControlImages/Image.png",
    "ControlImages/ImplicitTransition.png",
    "ControlImages/InfoBadge.png",
    "ControlImages/InfoBar.png",
    "ControlImages/InkToolbar.png",
    "ControlImages/ItemsRepeater.png",
    "ControlImages/ItemsView.png",
    "ControlImages/JumpList.png",
    "ControlImages/LayoutPanel.png",
    "ControlImages/Line.png",
    "ControlImages/ListView.png",
    "ControlImages/MapControl.png",
    "ControlImages/MediaPlayerElement.png",
    "ControlImages/MenuBar.png",
    "ControlImages/MenuFlyout.png",
    "ControlImages/NavigationView.png",
    "ControlImages/NumberBox.png",
    "ControlImages/PageTransition.png",
    "ControlImages/PagerControl.png",
    "ControlImages/ParallaxView.png",
    "ControlImages/PasswordBox.png",
    "ControlImages/PersonPicture.png",
    "ControlImages/PipsPager.png",
    "ControlImages/Pivot.png",
    "ControlImages/Placeholder.png",
    "ControlImages/Popup.png",
    "ControlImages/ProgressBar.png",
    "ControlImages/ProgressRing.png",
    "ControlImages/PullToRefresh.png",
    "ControlImages/RadialGradientBrush.png",
    "ControlImages/RadioButton.png",
    "ControlImages/RatingControl.png",
    "ControlImages/RelativePanel.png",
    "ControlImages/RepeatButton.png",
    "ControlImages/RichEditBox.png",
    "ControlImages/RichTextBlock.png",
    "ControlImages/ScratchPad.png",
    "ControlImages/ScrollView.png",
    "ControlImages/ScrollViewer.png",
    "ControlImages/SemanticZoom.png",
    "ControlImages/Shape.png",
    "ControlImages/Slider.png",
    "ControlImages/Sound.png",
    "ControlImages/SplitButton.png",
    "ControlImages/SplitView.png",
    "ControlImages/StackPanel.png",
    "ControlImages/StandardUICommand.png",
    "ControlImages/StoragePickers.png",
    "ControlImages/SwipeControl.png",
    "ControlImages/TabView.png",
    "ControlImages/TeachingTip.png",
    "ControlImages/TextBlock.png",
    "ControlImages/TextBox.png",
    "ControlImages/ThemeShadow.png",
    "ControlImages/ThemeTransition.png",
    "ControlImages/TimePicker.png",
    "ControlImages/TitleBar.png",
    "ControlImages/ToggleButton.png",
    "ControlImages/ToggleSplitButton.png",
    "ControlImages/ToggleSwitch.png",
    "ControlImages/ToolTip.png",
    "ControlImages/TreeView.png",
    "ControlImages/VariableSizedWrapGrid.png",
    "ControlImages/Viewbox.png",
    "ControlImages/WebView.png",
    "ControlImages/Windowing.png",
    "ControlImages/WrapPanel.png",
    "ControlImages/XamlUICommand.png",
};

fn stageMovedAsset(b: *std.Build, rel: []const u8) void {
    const src = std.fmt.allocPrint(b.allocator, "assets/{s}", .{rel}) catch unreachable;
    const asset = b.addInstallBinFile(b.path(src), rel);
    b.getInstallStep().dependOn(&asset.step);
}

fn findWebView2SdkDir(b: *std.Build) ?[]const u8 {
    if (b.option([]const u8, "webview2-sdk-dir", "WebView2 SDK NuGet package root (contains build/native/x64 + runtimes/win-x64/native_uap)")) |p| return p;
    const userprofile = b.graph.environ_map.get("USERPROFILE") orelse return null;
    const base = std.fs.path.join(b.allocator, &.{ userprofile, ".nuget", "packages", "microsoft.web.webview2" }) catch return null;
    const versions = [_][]const u8{ "1.0.3719.77", "1.0.3179.45" };
    for (versions) |v| {
        const p = std.fs.path.join(b.allocator, &.{ base, v }) catch continue;
        std.Io.Dir.cwd().access(b.graph.io, p, .{}) catch continue;
        return p;
    }
    return null;
}

fn stageWebView2Dlls(b: *std.Build) void {
    if (findWebView2SdkDir(b)) |sdk| {
        const loader = std.fs.path.join(b.allocator, &.{ sdk, "build", "native", "x64", "WebView2Loader.dll" }) catch null;
        const core = std.fs.path.join(b.allocator, &.{ sdk, "runtimes", "win-x64", "native_uap", "Microsoft.Web.WebView2.Core.dll" }) catch null;
        if (loader) |lp| {
            if (std.Io.Dir.cwd().access(b.graph.io, lp, .{})) |_| {
                b.getInstallStep().dependOn(&b.addInstallFileWithDir(.{ .cwd_relative = lp }, .bin, "WebView2Loader.dll").step);
            } else |_| {}
        }
        if (core) |cp| {
            if (std.Io.Dir.cwd().access(b.graph.io, cp, .{})) |_| {
                b.getInstallStep().dependOn(&b.addInstallFileWithDir(.{ .cwd_relative = cp }, .bin, "Microsoft.Web.WebView2.Core.dll").step);
            } else |_| {}
        }
    }
}

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const self_contained = b.option(bool, "self-contained", "Build self-contained (stage WinAppSDK runtime + embed manifest)") orelse false;
    const enable_devtools = b.option(bool, "devtools", "Enable the in-app devtools MCP server in the reactor dependency") orelse false;

    const win32_mod = b.dependency("win32", .{}).module("win32");

    const reactor_dep = b.dependency("zig_winui_reactor", .{
        .target = target,
        .optimize = optimize,
        .@"self-contained" = self_contained,
        .devtools = enable_devtools,
    });
    const reactor_mod = reactor_dep.module("zig_winui_reactor");

    const embed_opts = b.addOptions();
    embed_opts.addOption([]const u8, "control_info_data", @embedFile("assets/data/ControlInfoData.json"));
    const embed_opts_mod = embed_opts.createModule();

    const gallery_mod = b.createModule(.{
        .root_source_file = b.path("src/main.zig"),
        .target = target,
        .optimize = optimize,
        .imports = &.{
            .{ .name = "zig_winui_reactor", .module = reactor_mod },
            .{ .name = "win32", .module = win32_mod },
            .{ .name = "build_options", .module = embed_opts_mod },
        },
    });

    gallery_mod.addWin32ResourceFile(.{ .file = b.path("app.rc") });

    const console_subsystem = b.option(bool, "console-subsystem", "Build the gallery as a console app") orelse false;
    const subsystem: std.zig.Subsystem = if (console_subsystem) .console else .windows;

    const manifest: ?std.Build.LazyPath = if (self_contained) b.path("app.manifest") else null;

    const gallery = b.addExecutable(.{
        .name = "controls-gallery",
        .root_module = gallery_mod,
        .win32_manifest = manifest,
    });
    gallery.subsystem = subsystem;

    const install_gallery = b.addInstallArtifact(gallery, .{});
    b.getInstallStep().dependOn(&install_gallery.step);

    stageWebView2Dlls(b);

    stageMovedAsset(b, "GalleryIcon.ico");
    stageMovedAsset(b, "titlebar-icon.png");
    stageMovedAsset(b, "GalleryHeaderImage.png");
    stageMovedAsset(b, "NoResults.light.png");
    stageMovedAsset(b, "NoResults.dark.png");

    const hero_assets = [_][]const u8{
        "HomeHeaderTiles/Header-WinUI.png",
        "HomeHeaderTiles/Header-WindowsDesign.png",
        "HomeHeaderTiles/Header-Toolkit.png",
        "HomeHeaderTiles/Header-Store.light.png",
        "HomeHeaderTiles/Header-Store.dark.png",

        "SampleMedia/Light_Image.png",
        "SampleMedia/Dark_Image.png",

        "SampleMedia/rainier.jpg",

        "DesignAssets/Geometry.light.png",
        "DesignAssets/Geometry.dark.png",

        "DesignAssets/Cards.light.png",
        "DesignAssets/Cards.dark.png",
        "DesignAssets/Dialog.light.png",
        "DesignAssets/Dialog.dark.png",

        "DesignAssets/Typography.light.png",
        "DesignAssets/Typography.dark.png",

        "SampleMedia/grapes.jpg",
        "SampleMedia/treetops.jpg",

        "SampleMedia/cliff.jpg",
        "SampleMedia/sunset.jpg",
        "SampleMedia/valley.jpg",

        "SampleMedia/folder.png",

        "SampleMedia/LandscapeImage1.jpg",
        "SampleMedia/LandscapeImage2.jpg",
        "SampleMedia/LandscapeImage3.jpg",
        "SampleMedia/LandscapeImage4.jpg",
        "SampleMedia/LandscapeImage5.jpg",
        "SampleMedia/LandscapeImage6.jpg",
        "SampleMedia/LandscapeImage7.jpg",
        "SampleMedia/LandscapeImage8.jpg",

        "SampleMedia/LandscapeImage9.jpg",
        "SampleMedia/LandscapeImage10.jpg",
        "SampleMedia/LandscapeImage11.jpg",
        "SampleMedia/LandscapeImage12.jpg",
        "SampleMedia/LandscapeImage13.jpg",

        "SampleMedia/Slices.png",
        "SampleMedia/Slices2.png",

        "SampleMedia/ninegrid.gif",
        "SampleMedia/animated.gif",
        "SampleMedia/MirrorPCConsent.svg",
        "SampleMedia/MapExample.png",
        "SampleMedia/ladybug.wmv",
        "SampleMedia/fishes.wmv",
    };
    for (hero_assets) |rel| stageMovedAsset(b, rel);

    for (control_images) |rel| stageMovedAsset(b, rel);

    const run_gallery = b.addRunArtifact(gallery);
    run_gallery.step.dependOn(b.getInstallStep());
    const run_step = b.step("run", "Run the controls gallery (GUI)");
    run_step.dependOn(&run_gallery.step);

    const test_step = b.step("test", "Run the gallery unit tests");
    const test_roots = [_][]const u8{
        "src/SampleSupport/icon_data.zig",
    };
    for (test_roots) |file| {
        const t = b.addTest(.{
            .root_module = b.createModule(.{
                .root_source_file = b.path(file),
                .target = target,
                .optimize = optimize,
                .imports = &.{
                    .{ .name = "zig_winui_reactor", .module = reactor_mod },
                    .{ .name = "win32", .module = win32_mod },
                    .{ .name = "build_options", .module = embed_opts_mod },
                },
            }),
        });
        const run_t = b.addRunArtifact(t);
        test_step.dependOn(&run_t.step);
    }
}
