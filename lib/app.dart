/// DiaryPod — the primary [MaterialApp] widget.
///
// Time-stamp: <Thursday 2026-10-29 12:54:20 +1100 Graham Williams>
///
/// Copyright (C) 2026, Togaware Pty Ltd
///
/// Licensed under the GNU General Public License, Version 3 (the "License").
///
/// License: https://opensource.org/license/gpl-3-0.
//
// This program is free software: you can redistribute it and/or modify it under
// the terms of the GNU General Public License as published by the Free Software
// Foundation, either version 3 of the License, or (at your option) any later
// version.
//
// This program is distributed in the hope that it will be useful, but WITHOUT
// ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS
// FOR A PARTICULAR PURPOSE. See the GNU General Public License for more
// details.
//
// You should have received a copy of the GNU General Public License along with
// this program. If not, see <https://opensource.org/license/gpl-3-0>.
///
/// Authors: Graham Williams

library;

import 'package:flutter/foundation.dart' show kIsWeb;

import 'package:material_ui/material_ui.dart';
import 'package:solidui/solidui.dart';

import 'package:diarypod/app_scaffold.dart';
import 'package:diarypod/constants/app.dart';

// 20260429 gjw This widget is the root of the application. On startup it will
// call upon [SolidLogin] to connect to the user's Pod stored within the user's
// data vault on their chosen Solid server.

class App extends StatefulWidget {
  const App({super.key, this.skipLogin = true});

  /// Whether to go straight into the app at start-up, rather than show the
  /// login page. A saved session that can be restored goes straight in
  /// either way. See PodLoginRecord.

  final bool skipLogin;

  @override
  State<App> createState() => AppState();
}

class AppState extends State<App> {
  @override
  void initState() {
    super.initState();
    solidThemeNotifier.addListener(() => setState(() {}));
    solidThemeNotifier.initialize();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: appTitle,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF4A235A)),
        useMaterial3: true,
        snackBarTheme: const SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          showCloseIcon: true,
        ),
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF4A235A),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        snackBarTheme: const SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          showCloseIcon: true,
        ),
      ),
      themeMode: solidThemeNotifier.themeMode,

      // 20261224 gjw Login is NOT required to start, as for todopod and
      // billipod. Entries are kept on this device until the user logs in to a
      // Pod, from the status bar; they are then merged into the Pod. After
      // that a saved session is restored at start-up (autoLogin), so the Pod
      // is used by default. Once a Pod has been used, a session that cannot
      // be restored stops at the login page instead, whose close button still
      // goes into the app with the entries on this device.
      home: SolidLogin(
        skipLogin: widget.skipLogin,
        appDirectory: appDir,
        title: appTitle.replaceAll(' - ', '\n'),
        image: const AssetImage('assets/images/app_image.jpg'),
        logo: const AssetImage('assets/images/app_icon.png'),
        link: 'https://github.com/gjwgit/diarypod',
        clientId: 'https://gjwgit.github.io/diarypod/client-profile.jsonld',
        redirectUris: kIsWeb
            ? ['${Uri.base.origin}/redirect.html']
            : const [
                'com.togaware.diarypod://redirect',
                'http://localhost:4400/redirect.html',
              ],
        child: const SolidWriteFailureListener(child: AppScaffold()),
      ),
    );
  }
}
