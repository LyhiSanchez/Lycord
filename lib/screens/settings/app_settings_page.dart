import 'package:material_ui/material_ui.dart';
import 'package:mornye/theme/mornye_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mornye/l10n/l10n.dart';
import 'package:mornye/models/settings.dart';
import 'package:mornye/providers/settings_provider.dart';
import 'package:mornye/utils/nav_bar_inset.dart';
import 'package:mornye/widgets/settings_group.dart';
import 'package:mornye/widgets/settings_previews.dart';
import 'package:mornye/widgets/settings_previews_appearance.dart';
import 'package:mornye/widgets/settings_reveal_group.dart';
import 'package:mornye/widgets/app_sliver_header.dart';

class AppSettingsPage extends ConsumerWidget {
  const AppSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final rows = _AppRows(context, ref, settings);

    return MornyeSettingsTheme(
      child: PopScope(
        canPop: true,
        child: Scaffold(
          body: CustomScrollView(
            slivers: [
              AppSliverHeader.page(title: context.l10n.settingsApp),
              if (materialRefreshedLayout(context))
                ..._materialSlivers(context, rows, settings)
              else
                ..._allSlivers(context, rows),
              const SliverToBoxAdapter(child: SizedBox(height: 32)),
              const NavBarSliverSpacer(),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _allSlivers(BuildContext context, _AppRows rows) => [
    ...settingsSectionSlivers(
      title: context.l10n.sectionApp,
      connected: true,
      children: [rows.startupTab()],
    ),
    ...settingsSectionSlivers(
      title: context.l10n.sectionDebug,
      children: [rows.logging()],
    ),
  ];

  List<Widget> _materialSlivers(
    BuildContext context,
    _AppRows rows,
    AppSettings settings,
  ) {
    final l10n = context.l10n;
    return [
      SliverToBoxAdapter(
        child: SettingsRevealGroup(
          children: [
            if (materialPhoneLayout(context))
              SettingsPreviewRow(
                height: 128,
                child: StartupTabPreview(
                  tab: settings.effectiveStartupTab,
                  radio: false,
                  repo: false,
                ),
              ),
            rows.startupTab(),
          ],
        ),
      ),
      SliverToBoxAdapter(
        child: SettingsSectionHeader(title: l10n.settingsTroubleshooting),
      ),
      SliverToBoxAdapter(
        child: SettingsRevealGroup(children: [rows.logging()]),
      ),
    ];
  }
}

class _AppRows {
  _AppRows(this.context, this.ref, this.settings);

  final BuildContext context;
  final WidgetRef ref;
  final AppSettings settings;

  Widget startupTab() => SettingsSegmentedRow(
    icon: Icons.tab_outlined,
    title: context.l10n.optionsStartupTab,
    description: context.l10n.optionsStartupTabSubtitle,
    labels: {
      StartupTab.home.name: context.l10n.navHome,
      StartupTab.library.name: context.l10n.navLibrary,
      StartupTab.playlists.name: context.l10n.searchPlaylists,
    },
    selected: settings.effectiveStartupTab.name,
    onChanged: (name) => ref
        .read(settingsProvider.notifier)
        .setStartupTab(StartupTab.values.byName(name)),
    showDivider: false,
  );

  Widget logging() => SettingsSwitchItem(
    icon: Icons.bug_report_outlined,
    title: context.l10n.optionsDetailedLogging,
    subtitle: settings.enableLogging
        ? context.l10n.optionsDetailedLoggingOn
        : context.l10n.optionsDetailedLoggingOff,
    value: settings.enableLogging,
    onChanged: (v) => ref.read(settingsProvider.notifier).setEnableLogging(v),
    showDivider: false,
  );
}
