import '../l10n/l10n.dart';
import '../update/update_config.dart' show updateRepo;

/// Build-time app metadata.
///
/// There is no package_info plugin in the dependency set, so the version is a
/// constant kept in sync with `pubspec.yaml` (checked by tooling tests). Release builds can
/// override it with `--dart-define=DSH_APP_VERSION=1.2.0+7`.
abstract final class AppInfo {
  static const version = String.fromEnvironment('DSH_APP_VERSION', defaultValue: '2.3.3+1');

  /// "1.0.0 (1)" for display.
  static String get displayVersion {
    final parts = version.split('+');
    return parts.length == 2 ? '${parts[0]} (${parts[1]})' : version;
  }

  /// The app's name as the phone shows it: launcher, Recents, notifications, system
  /// settings, the licence page. Matches `android:label` in AndroidManifest.xml.
  static const name = 'DSH Go Lite';

  /// The in-app wordmark: the drawer's lockup, the welcome page and the brand mark's
  /// spoken label.
  static const wordmark = 'DSH';

  /// Required wording: the app is built on DSH but is not an official DeepSeek product.
  /// Shown on the About and licence pages.
  static String get disclaimer => appL10n.stateAppDisclaimer;

  /// The line under the brand mark (welcome page, 关于 dsh-go).
  static String get slogan => appL10n.appSlogan;

  /// The only official download channel for DSH Go Lite.
  static const officialRepo = updateRepo;
  static const officialRepoHost = 'github.com/$officialRepo';
  static const officialRepoUrl = 'https://github.com/$officialRepo';

  /// Current maintainers: the main account and its automation auxiliary account.
  static const maintainer = 'ZGLinus';
  static const maintainerGithubUrl = 'https://github.com/ZGLinus';
  static const auxiliary = 'zglinus-for-agent';
  static const auxiliaryGithubUrl = 'https://github.com/zglinus-for-agent';
  static const liteRepo = 'zglinus-for-agent/dsh-go-lite';
  static const liteRepoHost = 'github.com/$liteRepo';
  static const liteRepoUrl = 'https://github.com/$liteRepo';

  /// Upstream project retained for attribution (original author and project).
  static const upstreamRepo = 'ccch1mneyyy/dsh-go';
  static const upstreamRepoHost = 'github.com/$upstreamRepo';
  static const upstreamRepoUrl = 'https://github.com/$upstreamRepo';

  /// Current author/maintainer of this fork.
  static const author = 'ZGLinus';
  static const authorWebsiteHost = 'github.com/ZGLinus';
  static const authorWebsiteUrl = 'https://github.com/ZGLinus';
  static const authorGithubUrl = 'https://github.com/ZGLinus';

  /// Upstream DSH Go author, retained for attribution.
  static const upstreamAuthor = 'ccch1mneyyy';
  static const upstreamAuthorGithubUrl = 'https://github.com/ccch1mneyyy';

  static const deepseekPlatform = 'https://platform.deepseek.com/api_keys';
  static const remoteConsole = 'https://dsh.r2049.cn/app';

  /// DSH Remote's upstream, credited under the DSH Remote card as its GitHub
  /// handle and name.
  static const remoteProject = 'liguobao/ds-harness-remote';
  static const remoteProjectUrl = 'https://github.com/$remoteProject';
}
