/// AppProvider — central state for DairyPod.
///
// Time-stamp: <2026-04-26>
///
/// Copyright (C) 2026, Togaware Pty Ltd
///
/// Licensed under the GNU General Public License, Version 3

library;

import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:uuid/uuid.dart';

import 'package:diarypod/models/diary_entry.dart';
import 'package:diarypod/services/entry_filter.dart';
import 'package:diarypod/services/local_store.dart';
import 'package:diarypod/services/pod_service.dart';

export 'package:diarypod/services/entry_filter.dart' show DiaryTimeFilter;

class AppProvider extends ChangeNotifier {
  AppProvider();

  // ── State ───────────────────────────────────────────────────────────────────

  List<DiaryEntry> _entries = [];
  bool _loading = false;
  bool _testMode = false;
  String? _error;

  // 20261224 gjw Where the entries live: on this device until a Pod login,
  // then on the Pod. Set by AppScaffold once the login and security key are
  // settled, so nothing is read from or written to a Pod we cannot decrypt.
  // _fromPod notes where the entries now in memory were read from.

  bool _onPod = false;
  bool _fromPod = false;

  List<DiaryEntry> get entries => List.unmodifiable(_entries);
  bool get loading => _loading;

  /// Why the last load failed, or null when it did not.

  String? get error => _error;

  /// True when entries are read from and written to the Pod, false while
  /// they are kept on this device ([LocalStore]).

  bool get onPod => _onPod;

  void setOnPod(bool onPod) {
    _onPod = onPod;
    notifyListeners();
  }

  /// All known tags across all entries, sorted.
  List<String> get allTags {
    final tags = <String>{};
    for (final e in _entries) {
      tags.addAll(e.tags);
    }
    return tags.toList()..sort();
  }

  /// Entries sorted newest-event-first, optionally filtered: see
  /// [filterEntries].
  List<DiaryEntry> filtered({
    String query = '',
    List<String> tags = const [],
    DiaryTimeFilter timeFilter = DiaryTimeFilter.all,
  }) =>
      filterEntries(_entries, query: query, tags: tags, timeFilter: timeFilter);

  /// All entries that fall on [day] (same calendar date).
  List<DiaryEntry> entriesForDay(DateTime day) => _entries
      .where(
        (e) =>
            e.eventDate.year == day.year &&
            e.eventDate.month == day.month &&
            e.eventDate.day == day.day,
      )
      .toList();

  // ── Load / Save ─────────────────────────────────────────────────────────────

  /// Load the entries from wherever they live ([onPod]).
  ///
  /// On the Pod, entries kept on this device before the login are merged in
  /// and saved, then cleared from the device: see [_mergeLocal].
  ///
  /// 20261224 gjw No longer a one-shot. AppScaffold loads each time the app
  /// is pushed over the login page, and again when a security key declined
  /// at startup is entered later, which moves the entries to the Pod.

  Future<void> load() async {
    if (_testMode) return;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      if (!_onPod) {
        _entries = await LocalStore.load();
        _fromPod = false;
        return;
      }
      final pod = await PodService.load();

      // 20261224 gjw Only a Pod that answered takes the device entries. A
      // failed read (null) leaves them on the device for the next load. The
      // device entries are not kept in memory either, where a save would
      // write them over the Pod diary that could not be seen.

      if (pod == null) {
        _error = 'Could not read the diary from your Pod.';
        if (!_fromPod) _entries = [];
        return;
      }
      _entries = pod;
      _fromPod = true;
      await _mergeLocal();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// Add the entries kept on this device to those just loaded from the Pod,
  /// skipping any the Pod already has (by id, see [mergeLocalEntries]), save,
  /// and clear the device.
  ///
  /// The device copy is cleared only after the Pod write succeeds.

  Future<void> _mergeLocal() async {
    final local = await LocalStore.load();
    if (local.isEmpty) return;
    final (merged, added) = mergeLocalEntries(_entries, local);
    if (added > 0) {
      _entries = merged..sort((a, b) => b.eventDate.compareTo(a.eventDate));
      try {
        await PodService.save(_entries);
      } catch (e) {
        debugPrint('[AppProvider] merge not saved, kept on device: $e');
        return;
      }
    }
    await LocalStore.clear();
  }

  /// Save the entries. Throws on failure, so that EntryEdit does not mark an
  /// entry saved that was not.
  ///
  /// 20261224 gjw The save keeps its name, but writes to this device rather
  /// than the Pod until [onPod] is set.

  Future<void> saveToPod() async {
    if (_testMode) return;
    if (!_onPod) return LocalStore.save(_entries);

    // 20261224 gjw Never write a diary that was not first read from the Pod.
    // After a failed read the list in memory is empty, and saving it would
    // replace the whole diary on the Pod. Refresh from the Pod first.

    if (!_fromPod) {
      throw StateError('The diary has not been read from your Pod yet.');
    }
    await PodService.save(_entries);
  }

  /// Clears all in-memory data and returns to the device, until the next
  /// login settles where the entries live. Call this on logout so a
  /// different user logging in does not see the previous user's entries,
  /// and so nothing more is written to the Pod.
  void reset() {
    if (_testMode) return;
    _entries = [];
    _onPod = false;
    _fromPod = false;
    _loading = false;
    notifyListeners();
  }

  /// A stable content signature of the current in-memory entries, used to
  /// detect whether a reload from the Pod actually changed anything.
  /// Order-independent (sorted) so mere reordering is not a change.
  String _entriesSignature() {
    final items = _entries.map((e) => jsonEncode(e.toJson())).toList()..sort();
    return items.join('\u0001');
  }

  /// Reloads entries from the Pod, replacing the in-memory data, and reports
  /// whether the Pod copy differed from what was held in memory.
  ///
  /// Returns true if the reload changed the data (the Pod was updated by
  /// another instance/app), false if the data was already up to date.
  ///
  /// Reusable "refresh from Pod" pattern: snapshot a signature, reload, compare.
  ///
  /// 20261224 gjw A Pod that could not be read throws, for the refresh dialog
  /// to report, rather than reading as an empty diary.
  Future<bool> refreshFromPod() async {
    if (_testMode) return false;
    final before = _entriesSignature();
    await load();
    if (_error != null) throw Exception(_error);
    final after = _entriesSignature();
    return before != after;
  }

  /// For unit tests — bypasses Pod I/O.
  void loadTestData(List<DiaryEntry> entries) {
    _testMode = true;
    _entries = List<DiaryEntry>.from(entries);
    notifyListeners();
  }

  // ── CRUD ────────────────────────────────────────────────────────────────────

  void addEntry(DiaryEntry entry) {
    _entries.add(entry);
    _entries.sort((a, b) => b.eventDate.compareTo(a.eventDate));
    notifyListeners();
  }

  void updateEntry(DiaryEntry updated) {
    final idx = _entries.indexWhere((e) => e.id == updated.id);
    if (idx == -1) return;
    _entries[idx] = updated;
    _entries.sort((a, b) => b.eventDate.compareTo(a.eventDate));
    notifyListeners();
  }

  void deleteEntry(String id) {
    _entries.removeWhere((e) => e.id == id);
    notifyListeners();
  }

  /// Import a list of entries, skipping any whose id already exists.
  int importEntries(List<DiaryEntry> incoming) {
    final existing = _entries.map((e) => e.id).toSet();
    final fresh = incoming.where((e) => !existing.contains(e.id)).toList();
    _entries.addAll(fresh);
    _entries.sort((a, b) => b.eventDate.compareTo(a.eventDate));
    notifyListeners();
    return fresh.length;
  }

  /// Create a new empty entry with a fresh UUID and current timestamps.
  static DiaryEntry newEntry({DateTime? eventDate}) {
    final now = DateTime.now();
    return DiaryEntry(
      id: const Uuid().v4(),
      eventDate: eventDate ?? now,
      title: '',
      createdAt: now,
      modifiedAt: now,
    );
  }
}
