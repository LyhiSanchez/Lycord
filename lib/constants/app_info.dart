import 'package:flutter/foundation.dart';

class AppInfo {
  static const String version = '5.6.0';
  static const String buildNumber = '184';

  static const String gitCommit = String.fromEnvironment('GIT_COMMIT');
  static String get shortGitCommit =>
      gitCommit.length > 8 ? gitCommit.substring(0, 8) : gitCommit;

  /// The version shown to people; debug builds stay internal.
  static String get displayVersion => versionLabel();

  @visibleForTesting
  static String versionLabel({bool debug = kDebugMode}) =>
      debug ? 'Internal' : version;

  static const String appName = 'Lycord';
  static const String license = 'LGPL-3.0-only';
  static const String copyright = '© 2026 Mornye & Lycord Contributors';

  static const String mobileAuthor = 'LyhiSanchez';

  static const String githubRepo = 'LyhiSanchez/Lycord';
  static const String githubUrl = 'https://github.com/$githubRepo';

  /// Desktop packages repository placeholder (updates disabled in offline build).
  static const String desktopGithubRepo = 'LyhiSanchez/Lycord';
  static const String remoteConfigApiUrl = '';

  static const String kofiUrl = '';
  static const String githubSponsorsUrl = '';
}
