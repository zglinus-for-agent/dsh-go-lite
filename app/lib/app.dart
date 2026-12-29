import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show mapEquals;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'l10n/l10n.dart';
import 'performance/performance_state.dart';
import 'performance/refresh_rate.dart';
import 'plugins/native/native_state.dart' show emitNativeLifecycleEvent;
import 'state/app_info.dart';
import 'state/appearance_state.dart';
import 'state/live_activity_state.dart' show liveActivityProvider;
import 'state/locale_state.dart';
import 'state/notify_state.dart' show notifyChannelProvider;
import 'state/phone_operator_state.dart' show phoneOperatorBridgeProvider;
import 'state/root_state.dart' show localRootSyncProvider;
import 'state/tile_style_state.dart';
import 'themes/plugin_theme_mapper.dart' show isPluginThemeId;
import 'ui/chat/dsh_ui/dsh_ui_model.dart' show DshUiAppAccent;
import 'ui/chat/run_info.dart' show runActivityProvider;
import 'ui/common/keyboard_motion.dart';
import 'ui/common/side_insets.dart';
import 'ui/launch/launch_overlay.dart';
import 'ui/shell/root_gate.dart';
import 'ui/theme/theme.dart';
import 'ui_config/ui_config_state.dart';

/// Unified theme-pack resolution across preview, `ui.json`, and user/plugin selection:
/// 1. In-memory preview ([themePreviewOverrideProvider]) always wins.
/// 2. Explicit `ui.json` `theme.accent` / `theme.accentPreset` pauses any active theme pack.
/// 3. Otherwise the active built-in, local, or plugin theme pack applies ([activeThemePackProvider]).
final effectiveThemePackProvider = Provider<ThemePack?>((ref) {
  final preview = ref.watch(themePreviewOverrideProvider);
  if (preview != null) return preview.pack;
  if (ref.watch(uiAccentProvider.select((v) => v.fromUiJson))) return null;
  return ref.watch(activeThemePackProvider);
});

final _appForegroundHooksProvider = Provider<void Function()>((ref) {
  return () => emitNativeLifecycleEvent(ref, 'app.foreground');
});

class DshApp extends ConsumerStatefulWidget {
  const DshApp({super.key, this.home});

  /// Replaces the root gate (widget tests).
  final Widget? home;

  @override
  ConsumerState<DshApp> createState() => _DshAppState();
}

class _DshAppState extends ConsumerState<DshApp> with WidgetsBindingObserver {
  /// Themes of the palette last built: rebuilt only when the palette or the
  /// language changes.
  AppAccent? _accent;
  Locale? _locale;
  bool? _glassBlur;
  bool? _instantPages;
  bool? _fluid;
  ThemePack? _themePack;
  Map<String, String> _loadedFonts = const {};
  ThemeData? _light;
  ThemeData? _dark;

  /// The language last shown; a change after the first frame rebuilds the
  /// whole tree (text read through `appL10n` has no dependency to notify).
  Locale? _shown;

  /// The stored palette arrives a moment after launch; that first switch
  /// lands without a cross-fade, later ones fade (切换配色).
  bool _settled = false;

  /// Reduced motion as of the last build.
  bool? _reducedBefore;

  /// MaterialApp builds Theme for AnimationStyle.noAnimation and AnimatedTheme for anything else,
  /// so the cross-fade coming on or off replaces everything above the builder.
  final _layers = GlobalKey(debugLabel: 'app layers');

  @override
  void initState() {
    super.initState();
    ref.read(tileStyleProvider);
    RefreshRateService.instance.start();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// 跟随系统: the system language changed while the app was open.
  @override
  void didChangeLocales(List<Locale>? locales) {
    if (ref.read(appLanguageProvider) != AppLanguage.system) return;
    setState(() {});
    final channel = ref.read(notifyChannelProvider);
    unawaited(channel.status());
    unawaited(channel.refreshChannels());
  }

  /// The system's remove-animations setting changed while the app was open.
  @override
  void didChangeAccessibilityFeatures() => setState(() {});

  /// System brightness changed while the app was open.
  @override
  void didChangePlatformBrightness() => setState(() {});

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(_appForegroundHooksProvider)();
    }
  }

  void _themesFor(
    AppAccent accent,
    Locale locale,
    bool glassBlur,
    bool instantPages,
    bool fluid,
    ThemePack? themePack,
    Map<String, String> loadedFonts, {
    required bool needDark,
  }) {
    final changed =
        accent != _accent ||
        locale != _locale ||
        glassBlur != _glassBlur ||
        instantPages != _instantPages ||
        fluid != _fluid ||
        themePack != _themePack ||
        !mapEquals(loadedFonts, _loadedFonts);
    if (changed) {
      _accent = accent;
      _locale = locale;
      _glassBlur = glassBlur;
      _instantPages = instantPages;
      _fluid = fluid;
      _themePack = themePack;
      _loadedFonts = loadedFonts;
      _light = null;
      _dark = null;
      // Plugin views that ask for `accent: "app"` follow the palette.
      DshUiAppAccent.set(accent.seed.toARGB32());
    }
    final glyphs = AppLocale.glyphLocaleFor(locale);
    if (needDark) {
      _dark ??= buildDarkTheme(
        accent: accent,
        glyphLocale: glyphs,
        locale: locale,
        glassBlur: glassBlur,
        instantPages: instantPages,
        fluid: fluid,
        themePack: themePack,
        loadedFonts: loadedFonts,
      );
    } else {
      _light ??= buildLightTheme(
        accent: accent,
        glyphLocale: glyphs,
        locale: locale,
        glassBlur: glassBlur,
        instantPages: instantPages,
        fluid: fluid,
        themePack: themePack,
        loadedFonts: loadedFonts,
      );
    }
  }

  Locale _resolveLocale() {
    final locale = AppLocale.resolve(
      ref.watch(appLanguageProvider).locale,
      WidgetsBinding.instance.platformDispatcher.locales,
    );
    if (locale != _shown) {
      final first = _shown == null;
      _shown = locale;
      AppLocale.use(locale);
      if (!first) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          ref.invalidate(runActivityProvider);
          ref.invalidate(liveActivityProvider);
          unawaited(ref.read(notifyChannelProvider).refreshChannels(locale: locale.languageCode));
          _rebuildAll();
        });
      }
    }
    return locale;
  }

  void _rebuildAll() {
    void mark(Element e) {
      e.markNeedsBuild();
      e.visitChildren(mark);
    }

    if (mounted) (context as Element).visitChildren(mark);
  }

  @override
  Widget build(BuildContext context) {
    // Only Android's native phone control knows her sessions.
    if (Platform.isAndroid) {
      ref.watch(phoneOperatorBridgeProvider);
      ref.watch(localRootSyncProvider);
    }
    unawaited(RefreshRateService.instance.setMode(ref.watch(performancePrefsProvider.select((p) => p.refreshRate))));
    final themeMode = ref.watch(uiThemeModeProvider.select((s) => s.value));
    final appearance = ref.watch(appearanceProvider);
    if (isPluginThemeId(appearance.themePackId)) {
      ref.watch(pluginThemeCacheSyncProvider);
    }
    final waiting =
        !appearance.loaded ||
        (appearance.source == AccentSource.wallpaper && ref.watch(wallpaperAccentProvider).isLoading);
    final locale = _resolveLocale();
    final performance = ref.watch(
      performanceDefaultsProvider.select(
        (p) => (
          blur: p.blur,
          reduceMotion: p.reduceMotion,
          fluidMotion: p.fluidMotion,
          progressiveBlur: p.progressiveBlur,
          textShimmer: p.textShimmer,
          textScramble: p.textScramble,
          dynamicToolbar: p.dynamicToolbar,
        ),
      ),
    );
    final reduced =
        performance.reduceMotion || WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.disableAnimations;
    final fluid = performance.fluidMotion && !reduced;
    FrameClock.instance.enabled = fluid;
    final platformBrightness =
        MediaQuery.maybePlatformBrightnessOf(context) ?? WidgetsBinding.instance.platformDispatcher.platformBrightness;
    final needDark =
        themeMode == ThemeMode.dark || (themeMode == ThemeMode.system && platformBrightness == Brightness.dark);
    final preview = ref.watch(themePreviewOverrideProvider);
    final effectivePack = ref.watch(effectiveThemePackProvider);
    final effectiveAccent = preview != null
        ? AppAccent.fromThemePack(preview.pack)
        : ref.watch(uiAccentProvider.select((v) => v.value));
    final effectiveFonts = effectivePack == null ? const <String, String>{} : ref.watch(activeThemeFontsProvider);
    _themesFor(
      effectiveAccent,
      locale,
      performance.blur,
      reduced,
      fluid,
      effectivePack,
      effectiveFonts,
      needDark: needDark,
    );
    if (!waiting && !_settled) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _settled = true);
    }
    final reducedChanged = _reducedBefore != null && _reducedBefore != reduced;
    _reducedBefore = reduced;
    return MaterialApp(
      title: AppInfo.name,
      debugShowCheckedModeBanner: false,
      theme: _light,
      darkTheme: _dark,
      themeMode: themeMode,
      themeAnimationStyle: _settled && !reduced && !reducedChanged && !ThemeRevealHost.active
          ? AnimationStyle(duration: AppMotion.standard, curve: AppMotion.std)
          : AnimationStyle(duration: Duration.zero),
      locale: AppLocale.delegateLocale(locale),
      supportedLocales: AppLocale.supported,
      localizationsDelegates: const [L10n.delegate, ...GlobalMaterialLocalizations.delegates],
      builder: (context, child) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          key: _layers,
          data: media.copyWith(disableAnimations: media.disableAnimations || performance.reduceMotion),
          child: AppMotionScope(
            fluid: fluid,
            progressiveBlur: performance.progressiveBlur && !reduced,
            textShimmer: performance.textShimmer && !reduced,
            textScramble: performance.textScramble && !reduced,
            dynamicToolbar: performance.dynamicToolbar && !reduced,
            child: ThemeRevealHost(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  LaunchUnder(child: MirroredSideInsets(child: child!)),
                  const LaunchLayer(),
                ],
              ),
            ),
          ),
        );
      },
      home: widget.home ?? const RootGate(),
    );
  }
}
