/// LocalStore — the diary entries held on this device until a Pod is in use.
///
// Time-stamp: <Thursday 2026-12-24 12:00:00 +1100 Graham Williams>
///
/// Copyright (C) 2026, Togaware Pty Ltd
///
/// Licensed under the GNU General Public License, Version 3

library;

import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:diarypod/models/diary_entry.dart';

/// The diary entries kept in SharedPreferences on this device.
///
/// DiaryPod opens straight into the app with no login, and the entries made
/// then live here, as the same list that would be saved to diary.ttl on the
/// Pod. At the first Pod login they are merged into the Pod and this copy is
/// cleared, after which the Pod is the home for the entries.
///
/// PRIVACY. The Pod copy is encrypted; this one is plain JSON in the app's
/// private storage, readable by anything with access to the unlocked device.
/// It never leaves the device.

class LocalStore {
  LocalStore._();

  static const _entriesKey = 'local_diary';

  /// Write the entries.
  ///
  /// 20261224 gjw Unlike the other apps, a failure is thrown rather than
  /// logged: EntryEdit only marks an entry saved once the save returns, so a
  /// write that did not land must say so, as a failed Pod write does.

  static Future<void> save(List<DiaryEntry> entries) async {
    final prefs = await SharedPreferences.getInstance();
    final ok = await prefs.setString(
      _entriesKey,
      jsonEncode(entries.map((e) => e.toJson()).toList()),
    );
    if (!ok) throw Exception('Could not save the diary on this device.');
  }

  /// Read the entries, empty when there are none.

  static Future<List<DiaryEntry>> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      return _decode(prefs.getString(_entriesKey));
    } catch (e) {
      debugPrint('[LocalStore] load error: $e');

      return [];
    }
  }

  /// Forget the device copy, once it has been merged into the Pod. A failure
  /// is logged, and the copy merged again (to no effect) at the next load.

  static Future<void> clear() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_entriesKey);
    } catch (e) {
      debugPrint('[LocalStore] clear error: $e');
    }
  }

  /// Decode a stored JSON array, treating anything unparseable as empty
  /// rather than refusing to start.

  static List<DiaryEntry> _decode(String? json) {
    if (json == null || json.isEmpty) return [];
    try {
      return (jsonDecode(json) as List)
          .map((j) => DiaryEntry.fromJson(j as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('[LocalStore] discarding unreadable data: $e');

      return [];
    }
  }
}

/// The [pod] entries followed by any [local] entry the Pod does not already
/// have, and the number of [local] entries so added.
///
/// 20261224 gjw Entries are matched by id, as the JSON import does, and an
/// entry on both keeps the Pod's copy. Every entry gets a fresh UUID when it
/// is made, and is never keyed by its date, so two entries on the same day,
/// even with the same title, are both kept: the same id on both is the same
/// entry, as from a backup of the Pod imported on the device.

(List<DiaryEntry>, int) mergeLocalEntries(
  List<DiaryEntry> pod,
  List<DiaryEntry> local,
) {
  final ids = {for (final e in pod) e.id};
  final fresh = local.where((e) => ids.add(e.id)).toList();

  return ([...pod, ...fresh], fresh.length);
}
