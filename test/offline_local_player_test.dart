import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mornye/constants/app_info.dart';
import 'package:mornye/models/settings.dart';
import 'package:mornye/models/theme_settings.dart';
import 'package:mornye/services/app_remote_config_service.dart';
import 'package:mornye/services/offline_network_guard.dart';
import 'package:mornye/services/platform_bridge.dart';
import 'package:mornye/services/shell_navigation_service.dart';
import 'package:mornye/services/update_checker.dart';
import 'package:mornye/widgets/player_cover_modes.dart';

void main() {
  group('Offline LAN network guard', () {
    test('blocks public internet hosts and allows loopback/private LAN', () {
      const blocked = [
        'https://api.zarz.moe/apple-music/lyrics',
        'https://challenges.cloudflare.com/turnstile/v0/api.js',
        'https://api.github.com/repos/LyhiSanchez/Lycord/releases',
        'https://api.deezer.com/search',
        'https://1.1.1.1/dns-query',
        'https://8.8.8.8/dns-query',
        'https://open.spotify.com/track/123',
      ];
      for (final raw in blocked) {
        expect(
          OfflineLanHttpOverrides.isAllowedUri(Uri.parse(raw)),
          isFalse,
          reason: 'Expected external URI to be blocked: $raw',
        );
      }

      const allowed = [
        'http://127.0.0.1:8080/stream',
        'http://localhost:4533/rest/ping',
        'http://192.168.1.50:8096/Items',
        'http://10.0.0.12:445/music',
        'http://172.16.5.4:8080/webdav',
        'http://nas.local:5000/audio.flac',
        'http://openwrt:8080/library',
      ];
      for (final raw in allowed) {
        expect(
          OfflineLanHttpOverrides.isAllowedUri(Uri.parse(raw)),
          isTrue,
          reason: 'Expected local/LAN URI to be allowed: $raw',
        );
      }
    });

    test('disables update checks, remote config, and extension system', () async {
      expect(PlatformBridge.supportsExtensionSystem, isFalse);
      expect(AppInfo.remoteConfigApiUrl, isEmpty);
      expect(AppInfo.kofiUrl, isEmpty);
      expect(AppInfo.githubSponsorsUrl, isEmpty);

      expect(await UpdateChecker().checkForUpdate(), isNull);
      final remoteConfig = AppRemoteConfigService();
      expect(await remoteConfig.fetchConfigSnapshot(), isNull);
      expect(await remoteConfig.fetchActiveAnnouncement(), isNull);
    });
  });

  group('Offline settings, Liquid Glass defaults, and Replay 2026 branding', () {
    test('defaults to Mornye Liquid Glass and offline-only settings', () {
      expect(defaultAppThemeStyle(), AppThemeStyle.mornye);
      const theme = ThemeSettings();
      expect(theme.style, AppThemeStyle.mornye);
      expect(theme.lyricsGlow, 0.75);

      final roundTripped = ThemeSettings.fromJson(
        theme.copyWith(lyricsGlow: 1.25).toJson(),
      );
      expect(roundTripped.lyricsGlow, 1.25);

      const settings = AppSettings();
      expect(settings.localLibraryEnabled, isTrue);
      expect(settings.showRadioTab, isFalse);
      expect(settings.showsRadioTab, isFalse);
      expect(settings.showExtensionStore, isFalse);
      expect(settings.checkForUpdates, isFalse);
      expect(settings.homeRecommendations, isFalse);
      expect(settings.effectiveReplayBrandLabel, 'Lycord');

      final custom = settings.copyWith(replayBrandLabel: 'My Studio');
      expect(custom.effectiveReplayBrandLabel, 'My Studio');
      final decoded = AppSettings.fromJson(custom.toJson());
      expect(decoded.effectiveReplayBrandLabel, 'My Studio');

      final blank = settings.copyWith(replayBrandLabel: '   ');
      expect(blank.effectiveReplayBrandLabel, 'Lycord');
    });

    test('supports vinyl and pulse cover styles', () {
      expect(playerCoverStyleFromJson('vinyl'), 'vinyl');
      expect(playerCoverStyleFromJson('pulse'), 'pulse');
      expect(playerCoverStyleFromJson('default'), 'default');
      expect(playerCoverStyleFromJson('fullscreen'), 'fullscreen');
      expect(playerCoverStyleFromJson('unknown'), '');
    });

    test('bottom navigation order is Search-free with Playlists', () {
      final phoneTabs = shellTabOrder(
        showRadio: true,
        showStore: true,
        settingsTab: false,
      );
      expect(phoneTabs, [
        ShellTab.home,
        ShellTab.library,
        ShellTab.playlists,
      ]);
      expect(phoneTabs, isNot(contains(ShellTab.search)));
      expect(phoneTabs, isNot(contains(ShellTab.radio)));
      expect(phoneTabs, isNot(contains(ShellTab.repository)));
    });
  });

  group('Player cover modes widget rendering', () {
    testWidgets('renders VinylArtworkView and PulseArtworkView cleanly', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: Column(
                children: const [
                  SizedBox(
                    width: 180,
                    height: 180,
                    child: VinylArtworkView(
                      playing: true,
                      accentColor: Colors.blueAccent,
                      child: ColoredBox(color: Colors.deepPurple),
                    ),
                  ),
                  SizedBox(
                    width: 180,
                    height: 180,
                    child: PulseArtworkView(
                      playing: true,
                      accentColor: Colors.tealAccent,
                      child: ColoredBox(color: Colors.indigo),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(VinylArtworkView), findsOneWidget);
      expect(find.byType(PulseArtworkView), findsOneWidget);
    });
  });
}
