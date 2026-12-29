// The lite build has only the native interface: the embedded DSH Web home is
// gone, so a stored 网页模式 choice from an older install opens the native one.
// UiMode stays readable for callers that still ask which interface is shown;
// [UiMode.web] is never reached or stored.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/l10n.dart';
import 'web_target.dart';
import 'compose_inbox.dart';

/// 界面: the native interface or the official web one.
enum UiMode {
  native,
  web;

  /// Short name for the switch (设置 › 界面).
  String get label => switch (this) {
    native => appL10n.stateUiNative,
    web => appL10n.stateUiWeb,
  };
}

/// The stored choice; [loaded] once read back at launch.
class UiModeState {
  const UiModeState({this.mode = UiMode.native, this.loaded = false});

  final UiMode mode;
  final bool loaded;

  bool get web => mode == UiMode.web;
}

class UiModeController extends Notifier<UiModeState> {
  static const key = 'ui.mode';

  @override
  UiModeState build() {
    unawaited(_load());
    return const UiModeState();
  }

  Future<void> _load() async {
    if (!state.loaded) state = const UiModeState(mode: UiMode.native, loaded: true);
  }

  /// Only the native interface exists in the lite build.
  Future<void> set(UiMode mode) async {
    state = const UiModeState(mode: UiMode.native, loaded: true);
  }
}

final uiModeProvider = NotifierProvider<UiModeController, UiModeState>(UiModeController.new);

/// Something outside the web page asks it to show [target] (a share, a
/// launcher shortcut, 「在网页版打开」 from a native page): the web home takes
/// it as soon as its page can.
class WebOpenRequest {
  WebOpenRequest(this.target, {this.compose});

  final DshWebTarget target;

  /// Text and files for the composer of the conversation [target] opens.
  final ComposeRequest? compose;
}

/// The latest [WebOpenRequest] the web home has not taken yet.
class WebOpenController extends Notifier<WebOpenRequest?> {
  @override
  WebOpenRequest? build() => null;

  void request(DshWebTarget target, {ComposeRequest? compose}) => state = WebOpenRequest(target, compose: compose);

  /// The web home took [request] (a newer one stays).
  void taken(WebOpenRequest request) {
    if (identical(state, request)) state = null;
  }
}

final webOpenProvider = NotifierProvider<WebOpenController, WebOpenRequest?>(WebOpenController.new);
