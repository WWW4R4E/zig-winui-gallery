const std = @import("std");

const zw = @import("zig_winui_reactor");
const content_dialog = zw.ui.content_dialog;

const model = @import("model.zig");
const View = model.View;
const page_components = @import("page_components.zig");
const page_sinks = @import("page_sinks.zig");
const platform_support = @import("platform_support.zig");
const shell = @import("shell.zig");
const theme_switch = @import("theme_switch.zig");

fn pasteSink(text: ?[]const u8) void {
    if (gallery_host) |comp| comp.send(.{ .cb_paste_result = text });
}
fn pickedSink(which: model.PickTarget, path: ?[]const u8) void {
    if (gallery_host) |comp| {
        if (which == .cb_files) {
            comp.send(.{ .cb_files_picked = path });
        } else {
            comp.send(.{ .sp_picked = .{ .which = which, .path = path } });
        }
    }
}
fn pickedPathsSink(which: model.PickTarget, paths: ?[]const []const u8) void {
    const comp = gallery_host orelse return;
    if (which == .cb_files) {
        comp.send(.{ .cb_files_paths_picked = paths });
        return;
    }
    const a = std.heap.page_allocator;
    const text: []const u8 = if (paths) |ps| blk: {
        var out = std.ArrayListUnmanaged(u8).empty;
        for (ps) |p| {
            out.appendSlice(a, "- Picked: ") catch {};
            out.appendSlice(a, p) catch {};
            out.append(a, '\n') catch {};
            a.free(p);
        }
        a.free(ps);
        break :blk out.items;
    } else "No files selected.";
    comp.send(.{ .sp_multi_picked = text });
}
fn contentChangedSink() void {
    if (gallery_host) |comp| comp.send(.cb_content_changed);
}
fn imagePasteSink(status: model.ImagePasteStatus) void {
    if (gallery_host) |comp| comp.send(.{ .cb_image_paste_result = status });
}
fn imageCopySink(ok: bool) void {
    if (gallery_host) |comp| comp.send(.{ .cb_image_copy_result = ok });
}

fn filesCopySink(count: usize) void {
    if (gallery_host) |comp| comp.send(.{ .cb_files_copy_result = count });
}
fn filesPasteSink(paths: ?[]const []const u8) void {
    if (gallery_host) |comp| comp.send(.{ .cb_files_paste_result = paths });
}
fn historyOptionsSink(opts: zw.ui.clipboard.HistoryOptions) void {
    if (gallery_host) |comp| comp.send(.{ .cb_history_options = opts });
}
fn requestedOperationSink(op: i32) void {
    if (gallery_host) |comp| comp.send(.{ .cb_requested_operation = op });
}
fn thumbSizeSink(size: zw.ui.clipboard.BitmapSize) void {
    if (gallery_host) |comp| comp.send(.{ .sp_thumb_size_result = size });
}
fn dialogResultSink(result: content_dialog.Result, tag: u8, _: *anyopaque) void {
    if (gallery_host) |comp| comp.send(.{ .cd_result = .{ .tag = tag, .result = @backingInt(result) } });
}
var gallery_host: ?*zw.ui.component.ComponentHost(Gallery) = null;
fn rootSend(m: model.Msg) void {
    if (gallery_host) |comp| {
        comp.send(m);

        comp.refresh();
    }
}
var os_scheme: zw.ui.theme.ColorScheme = .light;
const CopyHideState = struct { gen: u64 };
fn copyHideTask(raw: *anyopaque) model.Msg {
    const st: *CopyHideState = @ptrCast(@alignCast(raw));
    @import("win32").kernel32.Sleep(2000);
    return .{ .cb_copy_confirm_hide = st.gen };
}
fn copyHideCleanup(_: *zw.ui.component.ComponentHost(Gallery), raw: *anyopaque) void {
    const st: *CopyHideState = @ptrCast(@alignCast(raw));
    std.heap.page_allocator.destroy(st);
}
const dictionary_xaml =
    \\<ResourceDictionary xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
    \\                   xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml">
    \\  <ResourceDictionary.ThemeDictionaries>
    \\    <ResourceDictionary x:Key="Light">
    \\      <CornerRadius x:Key="GridViewItemCornerRadius">8</CornerRadius>
    \\      <!-- Direct brush (Color from a Color key) instead of a StaticResource
    \\           alias: the brush object is fixed but its Color is a {ThemeResource}
    \\           setter, so it self-heals on theme change (17-style-ref §4 alias
    \\           anti-recurrence). Same value as the official alias target. -->
    \\      <SolidColorBrush x:Key="ControlExampleDisplayBrush" Color="{ThemeResource SolidBackgroundFillColorBase}" />
    \\      <Thickness x:Key="ControlExampleDisplayBorderThickness">0</Thickness>
    \\      <StaticResource x:Key="GalleryBackgroundBrush" ResourceKey="SolidBackgroundFillColorBaseBrush" />
    \\      <StaticResource x:Key="GalleryBorderBrush" ResourceKey="CardStrokeColorDefaultBrush" />
    \\    </ResourceDictionary>
    \\    <ResourceDictionary x:Key="Dark">
    \\      <CornerRadius x:Key="GridViewItemCornerRadius">8</CornerRadius>
    \\      <SolidColorBrush x:Key="ControlExampleDisplayBrush" Color="{ThemeResource SolidBackgroundFillColorBase}" />
    \\      <Thickness x:Key="ControlExampleDisplayBorderThickness">0</Thickness>
    \\      <StaticResource x:Key="GalleryBackgroundBrush" ResourceKey="SolidBackgroundFillColorBaseBrush" />
    \\      <StaticResource x:Key="GalleryBorderBrush" ResourceKey="CardStrokeColorDefaultBrush" />
    \\    </ResourceDictionary>
    \\    <ResourceDictionary x:Key="HighContrast">
    \\      <CornerRadius x:Key="GridViewItemCornerRadius">8</CornerRadius>
    \\      <SolidColorBrush x:Key="ControlExampleDisplayBrush" Color="{ThemeResource SystemColorWindowColor}" />
    \\      <Thickness x:Key="ControlExampleDisplayBorderThickness">1</Thickness>
    \\      <SolidColorBrush x:Key="GalleryBackgroundBrush" Color="{ThemeResource SystemColorWindowColor}" />
    \\      <SolidColorBrush x:Key="GalleryBorderBrush" Color="{ThemeResource SystemColorWindowColor}" />
    \\    </ResourceDictionary>
    \\  </ResourceDictionary.ThemeDictionaries>
    \\
    \\  <!-- ControlExample tile style (WinUIGallery/Styles/Grid.xaml). Applied
    \\       by control_example.zig via Style.apply_style. GalleryBackgroundBrush
    \\       = SolidBackgroundFillColorBaseBrush and GalleryBorderBrush =
    \\       CardStrokeColorDefaultBrush in the official App.xaml, so we reference
    \\       our own aliases directly (ControlExampleDisplayBrush is the former). -->
    \\  <Style x:Key="GalleryTileGridStyle" TargetType="Grid">
    \\    <Setter Property="Background" Value="{ThemeResource ControlExampleDisplayBrush}" />
    \\    <Setter Property="BorderBrush" Value="{ThemeResource CardStrokeColorDefaultBrush}" />
    \\    <Setter Property="BorderThickness" Value="1" />
    \\    <Setter Property="CornerRadius" Value="{ThemeResource OverlayCornerRadius}" />
    \\  </Style>
    \\</ResourceDictionary>
;
const text_block_styles_xaml =
    \\<ResourceDictionary xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
    \\                   xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml">
    \\  <Style x:Key="OutputTextBlockStyle" BasedOn="{StaticResource BodyTextBlockStyle}" TargetType="TextBlock">
    \\    <Setter Property="Margin" Value="8,8,0,0" />
    \\  </Style>
    \\</ResourceDictionary>
;
const title_bar_resources_xaml =
    \\<ResourceDictionary xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml">
    \\  <ResourceDictionary.ThemeDictionaries>
    \\    <ResourceDictionary x:Key="Light"><HorizontalAlignment x:Key="TitleBarContentHorizontalAlignment">Stretch</HorizontalAlignment></ResourceDictionary>
    \\    <ResourceDictionary x:Key="Dark"><HorizontalAlignment x:Key="TitleBarContentHorizontalAlignment">Stretch</HorizontalAlignment></ResourceDictionary>
    \\    <ResourceDictionary x:Key="HighContrast"><HorizontalAlignment x:Key="TitleBarContentHorizontalAlignment">Stretch</HorizontalAlignment></ResourceDictionary>
    \\  </ResourceDictionary.ThemeDictionaries>
    \\</ResourceDictionary>
;
const gallery_brushes_xaml =
    \\<ResourceDictionary xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml">
    \\  <ResourceDictionary.ThemeDictionaries>
    \\    <ResourceDictionary x:Key="Light"><SolidColorBrush x:Key="HomePageBackgroundBrush" Color="Transparent" /></ResourceDictionary>
    \\    <ResourceDictionary x:Key="Dark"><SolidColorBrush x:Key="HomePageBackgroundBrush" Color="Transparent" /></ResourceDictionary>
    \\    <ResourceDictionary x:Key="HighContrast"><SolidColorBrush x:Key="HomePageBackgroundBrush" Color="{ThemeResource SystemColorWindowColor}" /></ResourceDictionary>
    \\  </ResourceDictionary.ThemeDictionaries>
    \\</ResourceDictionary>
;

const selector_bar_styles_xaml =
    \\<ResourceDictionary xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml">
    \\  <ResourceDictionary.ThemeDictionaries>
    \\    <ResourceDictionary x:Key="Default">
    \\      <StaticResource x:Key="TokenItemBackground" ResourceKey="ControlFillColorDefaultBrush" />
    \\      <StaticResource x:Key="TokenItemBackgroundPointerOver" ResourceKey="ControlFillColorSecondaryBrush" />
    \\      <StaticResource x:Key="TokenItemBackgroundPressed" ResourceKey="ControlFillColorSecondaryBrush" />
    \\      <StaticResource x:Key="TokenItemBackgroundSelected" ResourceKey="AccentFillColorDefaultBrush" />
    \\      <StaticResource x:Key="TokenItemBackgroundPointerOverSelected" ResourceKey="AccentFillColorSecondaryBrush" />
    \\      <StaticResource x:Key="TokenItemBackgroundPressedSelected" ResourceKey="AccentFillColorTertiaryBrush" />
    \\      <StaticResource x:Key="TokenItemBorderBrush" ResourceKey="ControlStrokeColorDefaultBrush" />
    \\      <StaticResource x:Key="TokenItemBorderBrushPointerOver" ResourceKey="ControlStrokeColorDefaultBrush" />
    \\      <StaticResource x:Key="TokenItemBorderBrushPressed" ResourceKey="ControlStrokeColorDefaultBrush" />
    \\      <StaticResource x:Key="TokenItemBorderBrushSelected" ResourceKey="AccentFillColorDefaultBrush" />
    \\      <StaticResource x:Key="TokenItemBorderBrushPointerOverSelected" ResourceKey="AccentFillColorSecondaryBrush" />
    \\      <StaticResource x:Key="TokenItemBorderBrushPressedSelected" ResourceKey="AccentFillColorTertiaryBrush" />
    \\      <StaticResource x:Key="TokenItemForeground" ResourceKey="TextFillColorPrimaryBrush" />
    \\      <StaticResource x:Key="TokenItemForegroundPointerOver" ResourceKey="TextFillColorPrimaryBrush" />
    \\      <StaticResource x:Key="TokenItemForegroundPressed" ResourceKey="TextFillColorSecondaryBrush" />
    \\      <StaticResource x:Key="TokenItemForegroundSelected" ResourceKey="TextOnAccentFillColorPrimaryBrush" />
    \\      <StaticResource x:Key="TokenItemForegroundPointerOverSelected" ResourceKey="TextOnAccentFillColorPrimaryBrush" />
    \\      <StaticResource x:Key="TokenItemForegroundPressedSelected" ResourceKey="TextOnAccentFillColorSecondaryBrush" />
    \\      <Thickness x:Key="TokenItemBorderThickness">1</Thickness>
    \\    </ResourceDictionary>
    \\  </ResourceDictionary.ThemeDictionaries>
    \\  <Style x:Key="TokenViewSelectorBarStyle" TargetType="SelectorBar">
    \\    <Setter Property="HorizontalAlignment" Value="Left" />
    \\    <Setter Property="VerticalAlignment" Value="Top" />
    \\    <Setter Property="IsTabStop" Value="False" />
    \\    <Setter Property="TabNavigation" Value="Once" />
    \\    <Setter Property="Padding" Value="{ThemeResource SelectorBarPadding}" />
    \\    <Setter Property="Template">
    \\      <Setter.Value>
    \\        <ControlTemplate TargetType="SelectorBar">
    \\          <Grid Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" CornerRadius="{TemplateBinding CornerRadius}">
    \\            <Grid.ColumnDefinitions>
    \\              <ColumnDefinition Width="Auto" />
    \\            </Grid.ColumnDefinitions>
    \\            <Grid.RowDefinitions>
    \\              <RowDefinition Height="Auto" />
    \\            </Grid.RowDefinitions>
    \\            <ItemsView x:Name="PART_ItemsView" MaxWidth="{TemplateBinding MaxWidth}" MaxHeight="{TemplateBinding MaxHeight}" Padding="{TemplateBinding Padding}" ItemsSource="{TemplateBinding Items}" TabNavigation="{TemplateBinding TabNavigation}">
    \\              <ItemsView.Layout>
    \\                <StackLayout Orientation="Horizontal" Spacing="8" />
    \\              </ItemsView.Layout>
    \\            </ItemsView>
    \\          </Grid>
    \\        </ControlTemplate>
    \\      </Setter.Value>
    \\    </Setter>
    \\  </Style>
    \\  <Style x:Key="TokenViewSelectorBarItemStyle" TargetType="SelectorBarItem">
    \\    <Setter Property="BackgroundSizing" Value="OuterBorderEdge" />
    \\    <Setter Property="Background" Value="{ThemeResource TokenItemBackground}" />
    \\    <Setter Property="Foreground" Value="{ThemeResource TokenItemForeground}" />
    \\    <Setter Property="BorderBrush" Value="{ThemeResource TokenItemBorderBrush}" />
    \\    <Setter Property="BorderThickness" Value="{ThemeResource TokenItemBorderThickness}" />
    \\    <Setter Property="Padding" Value="23,5,23,6" />
    \\    <Setter Property="CornerRadius" Value="16" />
    \\    <Setter Property="HorizontalAlignment" Value="Left" />
    \\    <Setter Property="VerticalAlignment" Value="Center" />
    \\    <Setter Property="FocusVisualMargin" Value="{ThemeResource SelectorBarItemFocusVisualMargin}" />
    \\    <Setter Property="FontFamily" Value="{ThemeResource ContentControlThemeFontFamily}" />
    \\    <Setter Property="FontWeight" Value="Normal" />
    \\    <Setter Property="FontSize" Value="{ThemeResource ControlContentThemeFontSize}" />
    \\    <Setter Property="Template">
    \\      <Setter.Value>
    \\        <ControlTemplate TargetType="SelectorBarItem">
    \\          <Grid x:Name="PART_ContainerRoot" Background="{TemplateBinding Background}" BackgroundSizing="{TemplateBinding BackgroundSizing}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="{TemplateBinding CornerRadius}">
    \\            <Grid.ColumnDefinitions>
    \\              <ColumnDefinition Width="Auto" />
    \\              <ColumnDefinition Width="Auto" />
    \\            </Grid.ColumnDefinitions>
    \\            <Grid.RowDefinitions>
    \\              <RowDefinition Height="Auto" />
    \\              <RowDefinition Height="Auto" />
    \\            </Grid.RowDefinitions>
    \\            <StackPanel Grid.Column="1" Margin="{TemplateBinding Padding}" HorizontalAlignment="{TemplateBinding HorizontalContentAlignment}" VerticalAlignment="{TemplateBinding VerticalContentAlignment}" Orientation="Horizontal" Spacing="{ThemeResource SelectorBarItemSpacing}">
    \\              <ContentPresenter x:Name="PART_IconVisual" Margin="{ThemeResource SelectorBarItemIconVisualMargin}" Content="{TemplateBinding Icon}" Foreground="{TemplateBinding Foreground}" RenderTransformOrigin="0.5,0.5">
    \\                <ContentPresenter.RenderTransform>
    \\                  <ScaleTransform x:Name="IconTransform" ScaleX="{ThemeResource SelectorBarItemIconScale}" ScaleY="{ThemeResource SelectorBarItemIconScale}" />
    \\                </ContentPresenter.RenderTransform>
    \\              </ContentPresenter>
    \\              <TextBlock x:Name="PART_TextVisual" Margin="{ThemeResource SelectorBarItemTextVisualMargin}" FontFamily="{TemplateBinding FontFamily}" FontSize="{TemplateBinding FontSize}" FontWeight="{TemplateBinding FontWeight}" Foreground="{TemplateBinding Foreground}" Text="{TemplateBinding Text}" TextWrapping="Wrap" />
    \\            </StackPanel>
    \\            <VisualStateManager.VisualStateGroups>
    \\              <VisualStateGroup x:Name="CombinedStates">
    \\                <VisualState x:Name="UnselectedNormal" />
    \\                <VisualState x:Name="UnselectedPointerOver">
    \\                  <Storyboard>
    \\                    <ObjectAnimationUsingKeyFrames Storyboard.TargetName="PART_TextVisual" Storyboard.TargetProperty="Foreground">
    \\                      <DiscreteObjectKeyFrame KeyTime="0" Value="{ThemeResource TokenItemForegroundPointerOver}" />
    \\                    </ObjectAnimationUsingKeyFrames>
    \\                    <ObjectAnimationUsingKeyFrames Storyboard.TargetName="PART_IconVisual" Storyboard.TargetProperty="Foreground">
    \\                      <DiscreteObjectKeyFrame KeyTime="0" Value="{ThemeResource TokenItemForegroundPointerOver}" />
    \\                    </ObjectAnimationUsingKeyFrames>
    \\                    <ObjectAnimationUsingKeyFrames Storyboard.TargetName="PART_ContainerRoot" Storyboard.TargetProperty="Background">
    \\                      <DiscreteObjectKeyFrame KeyTime="0" Value="{ThemeResource TokenItemBackgroundPointerOver}" />
    \\                    </ObjectAnimationUsingKeyFrames>
    \\                    <ObjectAnimationUsingKeyFrames Storyboard.TargetName="PART_ContainerRoot" Storyboard.TargetProperty="BorderBrush">
    \\                      <DiscreteObjectKeyFrame KeyTime="0" Value="{ThemeResource TokenItemBorderBrushPointerOver}" />
    \\                    </ObjectAnimationUsingKeyFrames>
    \\                  </Storyboard>
    \\                </VisualState>
    \\                <VisualState x:Name="UnselectedPressed">
    \\                  <Storyboard>
    \\                    <ObjectAnimationUsingKeyFrames Storyboard.TargetName="PART_TextVisual" Storyboard.TargetProperty="Foreground">
    \\                      <DiscreteObjectKeyFrame KeyTime="0" Value="{ThemeResource TokenItemForegroundPressed}" />
    \\                    </ObjectAnimationUsingKeyFrames>
    \\                    <ObjectAnimationUsingKeyFrames Storyboard.TargetName="PART_IconVisual" Storyboard.TargetProperty="Foreground">
    \\                      <DiscreteObjectKeyFrame KeyTime="0" Value="{ThemeResource TokenItemForegroundPressed}" />
    \\                    </ObjectAnimationUsingKeyFrames>
    \\                    <ObjectAnimationUsingKeyFrames Storyboard.TargetName="PART_ContainerRoot" Storyboard.TargetProperty="Background">
    \\                      <DiscreteObjectKeyFrame KeyTime="0" Value="{ThemeResource TokenItemBackgroundPressed}" />
    \\                    </ObjectAnimationUsingKeyFrames>
    \\                    <ObjectAnimationUsingKeyFrames Storyboard.TargetName="PART_ContainerRoot" Storyboard.TargetProperty="BorderBrush">
    \\                      <DiscreteObjectKeyFrame KeyTime="0" Value="{ThemeResource TokenItemBorderBrushPressed}" />
    \\                    </ObjectAnimationUsingKeyFrames>
    \\                  </Storyboard>
    \\                </VisualState>
    \\                <VisualState x:Name="SelectedNormal">
    \\                  <Storyboard>
    \\                    <ObjectAnimationUsingKeyFrames Storyboard.TargetName="PART_TextVisual" Storyboard.TargetProperty="Foreground">
    \\                      <DiscreteObjectKeyFrame KeyTime="0" Value="{ThemeResource TokenItemForegroundSelected}" />
    \\                    </ObjectAnimationUsingKeyFrames>
    \\                    <ObjectAnimationUsingKeyFrames Storyboard.TargetName="PART_IconVisual" Storyboard.TargetProperty="Foreground">
    \\                      <DiscreteObjectKeyFrame KeyTime="0" Value="{ThemeResource TokenItemForegroundSelected}" />
    \\                    </ObjectAnimationUsingKeyFrames>
    \\                    <ObjectAnimationUsingKeyFrames Storyboard.TargetName="PART_ContainerRoot" Storyboard.TargetProperty="Background">
    \\                      <DiscreteObjectKeyFrame KeyTime="0" Value="{ThemeResource TokenItemBackgroundSelected}" />
    \\                    </ObjectAnimationUsingKeyFrames>
    \\                    <ObjectAnimationUsingKeyFrames Storyboard.TargetName="PART_ContainerRoot" Storyboard.TargetProperty="BorderBrush">
    \\                      <DiscreteObjectKeyFrame KeyTime="0" Value="{ThemeResource TokenItemBorderBrushSelected}" />
    \\                    </ObjectAnimationUsingKeyFrames>
    \\                  </Storyboard>
    \\                </VisualState>
    \\                <VisualState x:Name="SelectedPointerOver">
    \\                  <Storyboard>
    \\                    <ObjectAnimationUsingKeyFrames Storyboard.TargetName="PART_TextVisual" Storyboard.TargetProperty="Foreground">
    \\                      <DiscreteObjectKeyFrame KeyTime="0" Value="{ThemeResource TokenItemForegroundPointerOverSelected}" />
    \\                    </ObjectAnimationUsingKeyFrames>
    \\                    <ObjectAnimationUsingKeyFrames Storyboard.TargetName="PART_IconVisual" Storyboard.TargetProperty="Foreground">
    \\                      <DiscreteObjectKeyFrame KeyTime="0" Value="{ThemeResource TokenItemForegroundPointerOverSelected}" />
    \\                    </ObjectAnimationUsingKeyFrames>
    \\                    <ObjectAnimationUsingKeyFrames Storyboard.TargetName="PART_ContainerRoot" Storyboard.TargetProperty="Background">
    \\                      <DiscreteObjectKeyFrame KeyTime="0" Value="{ThemeResource TokenItemBackgroundPointerOverSelected}" />
    \\                    </ObjectAnimationUsingKeyFrames>
    \\                    <ObjectAnimationUsingKeyFrames Storyboard.TargetName="PART_ContainerRoot" Storyboard.TargetProperty="BorderBrush">
    \\                      <DiscreteObjectKeyFrame KeyTime="0" Value="{ThemeResource TokenItemBorderBrushPointerOverSelected}" />
    \\                    </ObjectAnimationUsingKeyFrames>
    \\                  </Storyboard>
    \\                </VisualState>
    \\                <VisualState x:Name="SelectedPressed">
    \\                  <Storyboard>
    \\                    <ObjectAnimationUsingKeyFrames Storyboard.TargetName="PART_TextVisual" Storyboard.TargetProperty="Foreground">
    \\                      <DiscreteObjectKeyFrame KeyTime="0" Value="{ThemeResource TokenItemForegroundPressedSelected}" />
    \\                    </ObjectAnimationUsingKeyFrames>
    \\                    <ObjectAnimationUsingKeyFrames Storyboard.TargetName="PART_IconVisual" Storyboard.TargetProperty="Foreground">
    \\                      <DiscreteObjectKeyFrame KeyTime="0" Value="{ThemeResource TokenItemForegroundPressedSelected}" />
    \\                    </ObjectAnimationUsingKeyFrames>
    \\                    <ObjectAnimationUsingKeyFrames Storyboard.TargetName="PART_ContainerRoot" Storyboard.TargetProperty="Background">
    \\                      <DiscreteObjectKeyFrame KeyTime="0" Value="{ThemeResource TokenItemBackgroundPressedSelected}" />
    \\                    </ObjectAnimationUsingKeyFrames>
    \\                    <ObjectAnimationUsingKeyFrames Storyboard.TargetName="PART_ContainerRoot" Storyboard.TargetProperty="BorderBrush">
    \\                      <DiscreteObjectKeyFrame KeyTime="0" Value="{ThemeResource TokenItemBorderBrushPressedSelected}" />
    \\                    </ObjectAnimationUsingKeyFrames>
    \\                  </Storyboard>
    \\                </VisualState>
    \\              </VisualStateGroup>
    \\              <VisualStateGroup x:Name="DisabledStates">
    \\                <VisualState x:Name="Enabled" />
    \\                <VisualState x:Name="Disabled" />
    \\              </VisualStateGroup>
    \\            </VisualStateManager.VisualStateGroups>
    \\          </Grid>
    \\        </ControlTemplate>
    \\      </Setter.Value>
    \\    </Setter>
    \\  </Style>
    \\</ResourceDictionary>
;
fn buildNoResultsImageXaml(allocator: std.mem.Allocator) ![]const u8 {
    const base = exeDirFileUri(allocator) orelse return error.NoExeDir;
    return std.fmt.allocPrint(allocator,
        \\<ResourceDictionary xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml">
        \\  <ResourceDictionary.ThemeDictionaries>
        \\    <ResourceDictionary x:Key="Light"><ImageSource x:Key="NoResultsImage">{s}/NoResults.light.png</ImageSource></ResourceDictionary>
        \\    <ResourceDictionary x:Key="Dark"><ImageSource x:Key="NoResultsImage">{s}/NoResults.dark.png</ImageSource></ResourceDictionary>
        \\    <ResourceDictionary x:Key="HighContrast"><ImageSource x:Key="NoResultsImage">{s}/NoResults.dark.png</ImageSource></ResourceDictionary>
        \\  </ResourceDictionary.ThemeDictionaries>
        \\</ResourceDictionary>
    , .{ base, base, base });
}

fn registerResources(allocator: std.mem.Allocator, application: *anyopaque) void {
    zw.runtime.resources.mergeXaml(allocator, application, dictionary_xaml) catch |e| {
        zw.log.err("gallery: mergeXaml failed: {s}\n", .{@errorName(e)});
    };
    zw.runtime.resources.mergeXaml(allocator, application, title_bar_resources_xaml) catch |e| {
        zw.log.err("gallery: TitleBar resource mergeXaml failed: {s}\n", .{@errorName(e)});
    };
    zw.runtime.resources.mergeXaml(allocator, application, text_block_styles_xaml) catch |e| {
        zw.log.err("gallery: text block styles mergeXaml failed: {s}\n", .{@errorName(e)});
    };
    zw.runtime.resources.mergeXaml(allocator, application, gallery_brushes_xaml) catch |e| {
        zw.log.err("gallery: gallery brushes mergeXaml failed: {s}\n", .{@errorName(e)});
    };
    zw.runtime.resources.mergeXaml(allocator, application, selector_bar_styles_xaml) catch |e| {
        zw.log.err("gallery: SelectorBar token styles mergeXaml failed: {s}\n", .{@errorName(e)});
    };
    const no_results_xaml = buildNoResultsImageXaml(allocator) catch |e| {
        zw.log.err("gallery: buildNoResultsImageXaml failed: {s}\n", .{@errorName(e)});
        return;
    };
    zw.runtime.resources.mergeXaml(allocator, application, no_results_xaml) catch |e| {
        zw.log.err("gallery: NoResultsImage theme dictionary failed: {s}\n", .{@errorName(e)});
    };
    const store_xaml = buildStoreIconXaml(allocator) catch |e| {
        zw.log.err("gallery: buildStoreIconXaml failed: {s}\n", .{@errorName(e)});
        return;
    };
    if (zw.runtime.resources.mergeXaml(allocator, application, store_xaml)) |_| {
        zw.log.status("gallery: StoreIcon theme dictionary merged\n", .{});
    } else |e| {
        zw.log.err("gallery: StoreIcon <ImageSource> dictionary failed ({s}); trying <BitmapImage> fallback\n", .{@errorName(e)});
        const fallback = buildStoreIconXamlFallback(allocator) catch return;
        zw.runtime.resources.mergeXaml(allocator, application, fallback) catch |e2| {
            zw.log.err("gallery: StoreIcon <BitmapImage> fallback also failed: {s}\n", .{@errorName(e2)});
        };
    }
    const design_xaml = buildDesignImagesXaml(allocator, true) catch |e| {
        zw.log.err("gallery: buildDesignImagesXaml failed: {s}\n", .{@errorName(e)});
        return;
    };
    if (zw.runtime.resources.mergeXaml(allocator, application, design_xaml)) |_| {} else |e| {
        zw.log.err("gallery: design-image <ImageSource> dictionary failed ({s}); trying <BitmapImage> fallback\n", .{@errorName(e)});
        const fallback = buildDesignImagesXaml(allocator, false) catch return;
        zw.runtime.resources.mergeXaml(allocator, application, fallback) catch |e2| {
            zw.log.err("gallery: design-image <BitmapImage> fallback also failed: {s}\n", .{@errorName(e2)});
        };
    }
}
fn exeDirFileUri(allocator: std.mem.Allocator) ?[]const u8 {
    const w = @import("win32");
    const k32 = w.kernel32;
    var buf: [4096]u16 = undefined;
    const n = k32.GetModuleFileNameW(k32.GetModuleHandleW(null), @ptrCast(&buf), @intCast(buf.len));
    if (n == 0 or n >= buf.len) return null;
    const exe = std.unicode.utf16LeToUtf8Alloc(allocator, buf[0..n]) catch return null;
    const dir = std.fs.path.dirname(exe) orelse return null;
    var out = std.ArrayListUnmanaged(u8).empty;
    out.appendSlice(allocator, "file:///") catch return null;
    for (dir) |c| out.append(allocator, if (c == '\\') '/' else c) catch return null;
    return out.items;
}

fn storeIconUri(allocator: std.mem.Allocator, variant: []const u8) ?[]const u8 {
    const base = exeDirFileUri(allocator) orelse return null;
    return std.fmt.allocPrint(allocator, "{s}/HomeHeaderTiles/Header-Store.{s}.png", .{ base, variant }) catch null;
}
fn buildStoreIconXaml(allocator: std.mem.Allocator) ![]const u8 {
    const light = storeIconUri(allocator, "light") orelse return error.NoExeDir;
    const dark = storeIconUri(allocator, "dark") orelse return error.NoExeDir;
    return std.fmt.allocPrint(allocator,
        \\<ResourceDictionary xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml">
        \\  <ResourceDictionary.ThemeDictionaries>
        \\    <ResourceDictionary x:Key="Light"><ImageSource x:Key="StoreIcon">{s}</ImageSource></ResourceDictionary>
        \\    <ResourceDictionary x:Key="Dark"><ImageSource x:Key="StoreIcon">{s}</ImageSource></ResourceDictionary>
        \\    <ResourceDictionary x:Key="HighContrast"><ImageSource x:Key="StoreIcon">{s}</ImageSource></ResourceDictionary>
        \\  </ResourceDictionary.ThemeDictionaries>
        \\</ResourceDictionary>
    , .{ light, dark, dark });
}
fn buildStoreIconXamlFallback(allocator: std.mem.Allocator) ![]const u8 {
    const light = storeIconUri(allocator, "light") orelse return error.NoExeDir;
    const dark = storeIconUri(allocator, "dark") orelse return error.NoExeDir;
    return std.fmt.allocPrint(allocator,
        \\<ResourceDictionary xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml">
        \\  <ResourceDictionary.ThemeDictionaries>
        \\    <ResourceDictionary x:Key="Light"><BitmapImage x:Key="StoreIcon" UriSource="{s}"/></ResourceDictionary>
        \\    <ResourceDictionary x:Key="Dark"><BitmapImage x:Key="StoreIcon" UriSource="{s}"/></ResourceDictionary>
        \\    <ResourceDictionary x:Key="HighContrast"><BitmapImage x:Key="StoreIcon" UriSource="{s}"/></ResourceDictionary>
        \\  </ResourceDictionary.ThemeDictionaries>
        \\</ResourceDictionary>
    , .{ light, dark, dark });
}
const DesignImageDef = struct { key: []const u8, light: []const u8, dark: []const u8 };
const design_image_defs = [_]DesignImageDef{
    .{ .key = "DesignGeometryImage", .light = "DesignAssets/Geometry.light.png", .dark = "DesignAssets/Geometry.dark.png" },
    .{ .key = "DesignTypographyImage", .light = "DesignAssets/Typography.light.png", .dark = "DesignAssets/Typography.dark.png" },
    .{ .key = "DesignCardsImage", .light = "DesignAssets/Cards.light.png", .dark = "DesignAssets/Cards.dark.png" },
    .{ .key = "DesignDialogImage", .light = "DesignAssets/Dialog.light.png", .dark = "DesignAssets/Dialog.dark.png" },
    .{ .key = "ThemeDefinitionImage", .light = "SampleMedia/Light_Image.png", .dark = "SampleMedia/Dark_Image.png" },
};

fn designImageUri(allocator: std.mem.Allocator, rel: []const u8) ?[]const u8 {
    const base = exeDirFileUri(allocator) orelse return null;
    return std.fmt.allocPrint(allocator, "{s}/{s}", .{ base, rel }) catch null;
}
fn buildDesignImagesXaml(allocator: std.mem.Allocator, comptime official: bool) ![]const u8 {
    var out: std.Io.Writer.Allocating = .init(allocator);
    const w = &out.writer;
    try w.writeAll(
        "<ResourceDictionary xmlns=\"http://schemas.microsoft.com/winfx/2006/xaml/presentation\" " ++
            "xmlns:x=\"http://schemas.microsoft.com/winfx/2006/xaml\">" ++
            "<ResourceDictionary.ThemeDictionaries>",
    );
    const themes = [_]struct { key: []const u8, dark: bool }{
        .{ .key = "Light", .dark = false },
        .{ .key = "Dark", .dark = true },
        .{ .key = "HighContrast", .dark = true },
    };
    for (themes) |t| {
        try w.print("<ResourceDictionary x:Key=\"{s}\">", .{t.key});
        for (design_image_defs) |d| {
            const uri = designImageUri(allocator, if (t.dark) d.dark else d.light) orelse return error.NoExeDir;
            if (official) {
                try w.print("<ImageSource x:Key=\"{s}\">{s}</ImageSource>", .{ d.key, uri });
            } else {
                try w.print("<BitmapImage x:Key=\"{s}\" UriSource=\"{s}\"/>", .{ d.key, uri });
            }
        }
        try w.writeAll("</ResourceDictionary>");
    }
    try w.writeAll("</ResourceDictionary.ThemeDictionaries></ResourceDictionary>");
    return out.written();
}
fn iconPath(allocator: std.mem.Allocator) ?[]const u8 {
    const w = @import("win32");
    const k32 = w.kernel32;
    var buf: [4096]u16 = undefined;
    const n = k32.GetModuleFileNameW(k32.GetModuleHandleW(null), @ptrCast(&buf), @intCast(buf.len));
    if (n == 0 or n >= buf.len) return null;
    const exe = std.unicode.utf16LeToUtf8Alloc(allocator, buf[0..n]) catch return null;
    const dir = std.fs.path.dirname(exe) orelse return null;
    return std.fmt.allocPrint(allocator, "{s}/GalleryIcon.ico", .{dir}) catch null;
}
const Gallery = struct {
    pub const State = model.State;
    pub const Input = void;
    pub const Msg = model.Msg;

    pub fn create(input: Input, ctx: *anyopaque) !State {
        return model.create(input, ctx);
    }

    pub fn update(s: *State, msg: Msg, ctx: *anyopaque) void {
        switch (msg) {
            .cb_copy_clicked => {
                platform_support.copyText(s.cb_text.slice()) catch |e| {
                    zw.log.err("gallery: clipboard copy failed: {s}\n", .{@errorName(e)});
                };
                s.cb_copy_confirm = true;
                s.cb_copy_confirm_gen += 1;
                if (gallery_host) |comp| {
                    const st = std.heap.page_allocator.create(CopyHideState) catch null;
                    if (st) |state| {
                        state.* = .{ .gen = s.cb_copy_confirm_gen };
                        comp.spawnBackground(state, copyHideTask, copyHideCleanup) catch |e| {
                            zw.log.err("gallery: copy-confirm timer failed: {s}\n", .{@errorName(e)});
                            std.heap.page_allocator.destroy(state);
                        };
                    }
                }
            },
            .app_theme_changed => |v| {
                const target: i32 = switch (v) {
                    0 => 0,
                    1 => 1,
                    else => if (os_scheme == .dark) 1 else 0,
                };
                theme_switch.setApplicationTheme(target);
            },
            .app_theme_system => |scheme| {
                os_scheme = scheme;
                if (s.app_theme == .system) {
                    theme_switch.setApplicationTheme(if (scheme == .dark) 1 else 0);
                }
            },
            .cb_paste_clicked => {
                platform_support.pasteText() catch |e| {
                    zw.log.err("gallery: clipboard read failed: {s}\n", .{@errorName(e)});
                };
                platform_support.queryRequestedOperation() catch {};
            },
            .cb_clear => {
                platform_support.clearClipboard() catch |e| {
                    zw.log.err("gallery: clipboard clear failed: {s}\n", .{@errorName(e)});
                };
                s.cb_other_status = "Clipboard has been cleared.";
            },
            .cb_copy_image => platform_support.copyImage() catch |e| {
                zw.log.err("gallery: clipboard copy image failed: {s}\n", .{@errorName(e)});
                if (gallery_host) |comp| comp.send(.{ .cb_image_copy_result = false });
            },
            .cb_paste_image => platform_support.pasteImage() catch |e| {
                zw.log.err("gallery: clipboard paste image failed: {s}\n", .{@errorName(e)});
                if (gallery_host) |comp| comp.send(.{ .cb_image_paste_result = .failed });
            },
            .cb_copy_files => platform_support.pickClipboardFiles() catch |e| {
                zw.log.err("gallery: clipboard file pick failed: {s}\n", .{@errorName(e)});
            },
            .cb_files_picked => |path| {
                if (path) |p| {
                    platform_support.copyFilesFromPath(p) catch |e| {
                        zw.log.err("gallery: clipboard copy files failed: {s}\n", .{@errorName(e)});
                        if (gallery_host) |comp| comp.send(.{ .cb_files_copy_result = 0 });
                    };
                    std.heap.page_allocator.free(p);
                }
            },
            .cb_files_paths_picked => |paths| {
                const a = std.heap.page_allocator;
                if (paths) |ps| {
                    platform_support.copyFilesFromPaths(ps) catch |e| {
                        zw.log.err("gallery: clipboard multi-copy failed: {s}\n", .{@errorName(e)});
                        if (gallery_host) |comp| comp.send(.{ .cb_files_copy_result = 0 });
                    };
                    for (ps) |p| a.free(p);
                    a.free(ps);
                }
            },
            .cb_paste_files => {
                platform_support.pasteFiles() catch |e| {
                    zw.log.err("gallery: clipboard paste files failed: {s}\n", .{@errorName(e)});
                    if (gallery_host) |comp| comp.send(.{ .cb_files_paste_result = null });
                };
                platform_support.queryRequestedOperation() catch {};
            },
            .icon_copy_glyph => |glyph| {
                platform_support.copyText(glyph) catch |e| {
                    zw.log.err("gallery: icon glyph copy failed: {s}\n", .{@errorName(e)});
                };
            },
            .copy_button_click => |text| {
                platform_support.copyText(text) catch |e| {
                    zw.log.err("gallery: copy button failed: {s}\n", .{@errorName(e)});
                };
            },
            .copy_link => |link| {
                platform_support.copyText(link) catch |e| {
                    zw.log.err("gallery: copy link failed: {s}\n", .{@errorName(e)});
                };
            },
            .cb_show_formats => {
                s.cb_other_status = platform_support.clipboardFormats() catch "The clipboard is empty.\n";
            },
            .cb_content_changed => {
                if (!s.cb_monitor) return;
                s.cb_other_status = platform_support.clipboardChangedStatus() catch "Clipboard content changed!\nClipboard is now empty.\n";
            },
            .cb_monitor_toggle => {
                if (s.cb_monitor) {
                    platform_support.unsubscribeContentChanged();
                } else {
                    platform_support.subscribeContentChanged() catch |e| {
                        zw.log.err("gallery: clipboard ContentChanged subscribe failed: {s}\n", .{@errorName(e)});
                    };
                }
            },
            .cb_copy_options => {
                const text = s.cb_text.slice();
                if (text.len == 0) {
                    s.cb_history_status = "Please enter text to copy.";
                } else {
                    var ok = true;
                    platform_support.copyTextWithOptions(text, s.cb_allow_history, s.cb_allow_roaming) catch |e| {
                        zw.log.err("gallery: clipboard copy-with-options failed: {s}\n", .{@errorName(e)});
                        ok = false;
                    };
                    s.cb_history_status = if (!ok)
                        "Error copying content to clipboard."
                    else
                        std.fmt.allocPrint(std.heap.page_allocator, "Text copied to clipboard. History: {s}. Roaming: {s}.", .{ if (s.cb_allow_history) "allowed" else "excluded", if (s.cb_allow_roaming) "allowed" else "excluded" }) catch "Text copied to clipboard.";
                }
            },
            .sp_pick_single => platform_support.pickSingleFile(s) catch |e| {
                zw.log.err("gallery: pick single file failed: {s}\n", .{@errorName(e)});
            },
            .sp_pick_multi => platform_support.pickMultiFile(s) catch |e| {
                zw.log.err("gallery: pick multi file failed: {s}\n", .{@errorName(e)});
            },
            .sp_save_file => platform_support.saveFile(s) catch |e| {
                zw.log.err("gallery: save file failed: {s}\n", .{@errorName(e)});
            },
            .sp_pick_folder => platform_support.pickFolder(s) catch |e| {
                zw.log.err("gallery: pick folder failed: {s}\n", .{@errorName(e)});
            },
            .sp_pick_thumb => platform_support.pickThumb() catch |e| {
                zw.log.err("gallery: pick thumb failed: {s}\n", .{@errorName(e)});
            },
            .sp_select_folder => platform_support.selectSuggestedFolder() catch |e| {
                zw.log.err("gallery: select folder failed: {s}\n", .{@errorName(e)});
            },
            .reb_open_rtf => platform_support.pickRtfOpen() catch |e| {
                zw.log.err("gallery: open RTF pick failed: {s}\n", .{@errorName(e)});
            },
            .reb_save_rtf => platform_support.pickRtfSave() catch |e| {
                zw.log.err("gallery: save RTF pick failed: {s}\n", .{@errorName(e)});
            },
            .sp_picked => |r| {
                const path = r.path orelse "";
                if (r.which == .save and path.len != 0) {
                    zw.ui.storage_pickers.writeTextFile(path, s.sp_content.slice()) catch |e| {
                        zw.log.err("gallery: save file content failed: {s}\n", .{@errorName(e)});
                    };
                } else if (r.which == .rtf_save and path.len != 0) {
                    if (zw.ui.adapter.rich_edit_text.getRtfText()) |rtf| {
                        defer std.heap.page_allocator.free(rtf);
                        zw.ui.storage_pickers.writeTextFile(path, rtf) catch |e| {
                            zw.log.err("gallery: save RTF content failed: {s}\n", .{@errorName(e)});
                        };
                    }
                } else if (r.which == .rtf_open and path.len != 0) {
                    const a = std.heap.page_allocator;
                    const io = std.Io.Threaded.global_single_threaded.io();
                    if (std.Io.Dir.cwd().readFileAlloc(io, path, a, std.Io.Limit.limited(64 * 1024 * 1024))) |bytes| {
                        defer a.free(bytes);
                        if (!zw.ui.adapter.rich_edit_text.setRtfText(bytes)) {
                            zw.log.err("gallery: load RTF content failed\n", .{});
                        }
                    } else |e| {
                        zw.log.err("gallery: read RTF file failed: {s}\n", .{@errorName(e)});
                    }
                } else if (r.which == .thumb and path.len != 0) {
                    platform_support.requestThumbnail(path, s.sp_thumb_mode, s.sp_thumb_size) catch |e| {
                        zw.log.err("gallery: thumbnail generation failed: {s}\n", .{@errorName(e)});
                    };
                }
            },
            else => {},
        }

        page_sinks.deliver("clipboard", msg);
        model.update(s, msg, ctx);
        s.render_tick +%= 1;
    }

    pub fn view(s: *const State, _: Input, ctx: *model.VCtx) View {
        var key_buf: [64]u8 = undefined;
        const page_key = std.fmt.bufPrint(&key_buf, "{s}:{d}", .{ s.nav.key(), s.nav_epoch }) catch s.nav.key();
        const page = page_components.mount(ctx, s, page_key, rootSend);
        return shell.render(s, ctx, page);
    }
    pub fn onDispatcherReady(comp: *zw.ui.component.ComponentHost(Gallery)) void {
        comp.watchWindowSize(struct {
            fn make(width: f64) model.Msg {
                return .{ .window_resized = width };
            }
        }.make) catch |e| {
            zw.log.err("gallery: watchWindowSize failed: {s}\n", .{@errorName(e)});
        };
        gallery_host = comp;
        platform_support.setSink(.{
            .paste = pasteSink,
            .picked = pickedSink,
            .picked_paths = pickedPathsSink,
            .content_changed = contentChangedSink,
            .image_paste = imagePasteSink,
            .image_copy = imageCopySink,
            .files_copy = filesCopySink,
            .files_paste = filesPasteSink,
            .history_options = historyOptionsSink,
            .requested_operation = requestedOperationSink,
            .thumb_size = thumbSizeSink,
        });
        if (!comp.withPlatform(platform_support.onReady, comp)) {
            zw.log.err("gallery: no platform bridge (clipboard/pickers disabled)\n", .{});
        }
        platform_support.queryHistoryOptions() catch |e| {
            zw.log.err("gallery: history options query failed: {s}\n", .{@errorName(e)});
        };
        comp.watchColorScheme(model.makeAppThemeSystem) catch |e| {
            zw.log.err("gallery: watchColorScheme failed: {s}\n", .{@errorName(e)});
        };
        content_dialog.setResultSink(.{ .on_result = dialogResultSink, .user = undefined });
        if (!comp.withPlatform(content_dialog.onReady, comp)) {
            zw.log.err("gallery: no platform bridge for ContentDialog result\n", .{});
        }
    }
};
pub fn main(init: std.process.Init) !void {
    const args = try init.minimal.args.toSlice(init.arena.allocator());
    zw.log.initFromArgs(args, init.environ_map);
    try zw.runtime.host.runComponent(Gallery, .{
        .title = "WinUI Gallery",
        .tag = "gallery",
        .backdrop = .mica,
        .extends_content_into_title_bar = true,
        .min_width = 640,
        .min_height = 500,
        .title_bar_height = .tall,
        .icon_path = iconPath(init.arena.allocator()),
        .on_resources = registerResources,
        .io = init.io,
        .environ = init.environ_map,
    }, init.arena.allocator());
}
