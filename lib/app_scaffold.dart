/// AppScaffold — main SolidScaffold for DiaryPod.
///
// Time-stamp: <Thursday 2026-10-29 12:48:30 +1100 Graham Williams>
///
/// Copyright (C) 2026, Togaware Pty Ltd
///
/// Licensed under the GNU General Public License, Version 3

library;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:solidpod/solidpod.dart' show isUserLoggedIn;
import 'package:solidui/solidui.dart';

import 'package:diarypod/constants/app.dart';
import 'package:diarypod/screens/calendar_screen.dart';
import 'package:diarypod/screens/import_screen.dart';
import 'package:diarypod/screens/list_screen.dart';
import 'package:diarypod/screens/upcoming_screen.dart';
import 'package:diarypod/services/app_provider.dart';
import 'package:diarypod/services/pod_login_record.dart';
import 'package:diarypod/widgets/pod_refresh_action.dart';

class AppScaffold extends StatefulWidget {
  const AppScaffold({super.key});

  @override
  State<AppScaffold> createState() => _AppScaffoldState();
}

class _AppScaffoldState extends State<AppScaffold> {
  bool _isKeySaved = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _init());
  }

  // 20261224 gjw Runs again each time the app is pushed over the login page,
  // so a login (or logout) from within the app lands here too. Logged out,
  // or with the security key declined, the entries live on this device; with
  // a key in hand they live on the Pod, and load() merges the device entries
  // in.

  Future<void> _init() async {
    if (!mounted) return;
    // Capture context-dependent objects before any await.
    final provider = context.read<AppProvider>();

    // Register a logout hook so that whenever the user logs out — via the app
    // bar OR the status-bar login indicator — the in-memory entries are
    // cleared and the entries return to the device. Without this, logging
    // back in as a different WebID (without restarting the app) shows the
    // previous user's data because AppProvider lives above the login flow.
    SolidAuthHandler.instance.configure(
      SolidAuthConfig(onLogout: provider.reset),
    );

    try {
      var onPod = false;
      try {
        onPod = await isUserLoggedIn();
      } on Object catch (e) {
        debugPrint('[AppScaffold] login state unknown, using device: $e');
      }

      // 20261224 gjw From now on, start-up shows the login page whenever the
      // saved session cannot be restored. Recorded before the security key
      // is asked for: a login whose key was declined is a login all the same.

      if (onPod) await PodLoginRecord.note();
      if (onPod) {
        if (!mounted) return;

        // 20261002 gjw Cancel on the security key prompt is not an error, and
        // must not be treated as success. getKeyFromUserIfRequired returns
        // false when the prompt was dismissed, and the Pod is then not read
        // with no key to decrypt it. The key can still be entered from the
        // status bar.
        //
        // 20261224 gjw The Pod is now read only after the key is settled,
        // where before it was read first, ahead of the prompt.

        onPod = await getKeyFromUserIfRequired(context, widget);
        if (!mounted) return;
        setState(() => _isKeySaved = onPod);
      }
      if (!mounted) return;
      provider.setOnPod(onPod);
      await provider.load();
    } on Exception catch (e) {
      debugPrint('[AppScaffold] key/load error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final onPod = context.watch<AppProvider>().onPod;
    return SolidScaffold(
      aboutConfig: SolidAboutConfig(
        applicationName: appName,
        applicationIcon: Image.asset(
          'assets/images/app_icon.png',
          width: 64,
          height: 64,
        ),
        applicationLegalese: '''

          © 2026 Togaware Pty Ltd

          ''',
        text: '''

          DiaryPod is a personal diary and meeting-notes manager. Log in to
          your personal Solid Pod and your entries are stored there
          encrypted, so your data stays under your control. Your Solid Pod
          can be hosted on any Solid server and being encrypted it is
          protected against casual access by anyone, including the server
          administrators. Without a Pod your entries are kept on this device,
          and move to your Pod when you first log in.

          ### Key features

          - Browse and search diary entries by title, tag, or date
          - Upcoming view of future entries and scheduled events
          - Monthly calendar view with entries marked
          - Markdown notes with inline preview
          - Tags for categorising entries
          - PDF export of your diary for any date range
          - Export and import entries as JSON
          - Import and export Markdown files
          - Use without a Pod, with your entries kept on this device
          - Security key management for encrypted data
          - Theme switching (light / dark / system)

          For more information, visit the
          [DiaryPod](https://github.com/gjwgit/diarypod) GitHub repository
          and our [Australian Solid Community](https://solidcommunity.au)
          web site.

          ''',
        docsUrl: 'https://gjwgit.github.io/diarypod',
      ),
      themeToggle: const SolidThemeToggleConfig(enabled: true),
      appBar: SolidAppBarConfig(
        title: appName,
        versionConfig: const SolidVersionConfig(
          changelogUrl:
              'https://github.com/gjwgit/diarypod/blob/dev/CHANGELOG.md',
        ),
        // 20261224 gjw Refresh from the Pod only while the entries are on it.

        actions: [
          if (onPod)
            buildPodRefreshAction(
              context: context,
              onRefresh: context.read<AppProvider>().refreshFromPod,
            ),
        ],
      ),
      menu: const [
        SolidMenuItem(
          title: listTitle,
          icon: Icons.book_outlined,
          tooltip: listTooltip,
          child: ListScreen(),
        ),
        SolidMenuItem(
          title: upcomingTitle,
          icon: Icons.event_outlined,
          tooltip: upcomingTooltip,
          child: UpcomingScreen(),
        ),
        SolidMenuItem(
          title: calendarTitle,
          icon: Icons.calendar_month_outlined,
          tooltip: calendarTooltip,
          child: CalendarScreen(),
        ),
        SolidMenuItem(
          title: importExportTitle,
          icon: Icons.save_alt,
          tooltip: importExportTooltip,
          child: ImportScreen(),
        ),
      ],
      statusBar: SolidStatusBarConfig(
        loginStatus: const SolidLoginStatus(),
        serverInfo: const SolidServerInfo(
          serverUri: SolidConfig.defaultServerUrl,
        ),
        securityKeyStatus: SolidSecurityKeyStatus(
          isKeySaved: _isKeySaved,
          title: '$appName Security Keys',
          onKeyStatusChanged: (hasKey) {
            final was = _isKeySaved;
            setState(() => _isKeySaved = hasKey);

            // 20261224 gjw A key entered later, after it was declined at
            // startup, moves the entries from the device to the Pod. A key
            // can outlive a logout, so the login is checked as well.

            if (hasKey && !was) {
              final provider = context.read<AppProvider>();
              isUserLoggedIn().then((loggedIn) {
                if (loggedIn) provider.setOnPod(true);
                provider.load();
              });
            }
          },
        ),
      ),
    );
  }
}
