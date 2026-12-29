import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'desktop/platform.dart';
import 'dev/frame_probe.dart';
import 'diagnostics/app_error_log.dart';
import 'feel/feel.dart';
import 'launch/launch_state.dart';
import 'runtime/local_paths.dart';
import 'state/locale_state.dart';
import 'ui/common/third_party_licenses.dart';
import 'ui/settings/font_licenses.dart';
import 'ui/theme/theme.dart';

Future<void> main([List<String> args = const []]) => runWithFrameProbe(() => _startApp(args));

Future<void> _startApp([List<String> args = const []]) async {
  if (!frameProbeEnabled) SteadyFrameBinding();
  WidgetsFlutterBinding.ensureInitialized();
  appErrorCapture.install();
  // Preload language, launch frame and local paths so frame 1 enters the
  // configured engine directly without flashing DSH.
  await Future.wait([
    AppLanguageController.load(),
    LaunchController.begin(),
    LocalPaths.load(),
  ]);
  unawaited(Feel.load(deferRest: true));
  registerThirdPartyLicenses();
  registerFontLicenses();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(dshSystemOverlay(PlatformDispatcher.instance.platformBrightness));
  runApp(const ProviderScope(child: DshApp()));
  _scheduleDeferredWarmup();
}

void _scheduleDeferredWarmup() {
  void runWarmup() {
    unawaited(Feel.loadRestSounds());
  }

  WidgetsBinding.instance.addPostFrameCallback((_) {
    final launch = LaunchController.active.value;
    if (launch == null || launch.phase == LaunchPhase.leaving || launch.phase == LaunchPhase.gone) {
      runWarmup();
      return;
    }
    void onLaunch() {
      if (launch.phase == LaunchPhase.leaving || launch.phase == LaunchPhase.gone) {
        launch.removeListener(onLaunch);
        runWarmup();
      }
    }

    launch.addListener(onLaunch);
  });
}
