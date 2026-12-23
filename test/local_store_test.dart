/// Tests for keeping diary entries on the device until a Pod login.
///
/// The Pod side (and the save to it at the first login) needs a live Pod and
/// is left to manual testing; these cover the device store, the merge rule,
/// and the provider's use of the store while logged out.
///
library;

// Run: flutter test test/local_store_test.dart

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:diarypod/models/diary_entry.dart';
import 'package:diarypod/services/app_provider.dart';
import 'package:diarypod/services/local_store.dart';
import 'package:diarypod/services/pod_login_record.dart';

DiaryEntry _entry(String id, {String? title, String note = '', int day = 24}) {
  final when = DateTime(2026, 12, day, 9);

  return DiaryEntry(
    id: id,
    eventDate: when,
    title: title ?? 'Entry $id',
    note: note,
    tags: const ['work'],
    createdAt: when,
    modifiedAt: when,
  );
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('LocalStore', () {
    test('loads an empty list when nothing is saved', () async {
      expect(await LocalStore.load(), isEmpty);
    });

    test('round-trips the entries and clears them', () async {
      await LocalStore.save([
        _entry('a', note: '# Notes\n\nWith "quotes" and \\ too.'),
        _entry('b', day: 25),
      ]);
      final entries = await LocalStore.load();

      expect(entries.map((e) => e.id), ['a', 'b']);
      expect(entries.first.note, '# Notes\n\nWith "quotes" and \\ too.');
      expect(entries.first.tags, ['work']);
      expect(entries.last.eventDate, DateTime(2026, 12, 25, 9));

      await LocalStore.clear();

      expect(await LocalStore.load(), isEmpty);
    });

    test('unreadable data loads as empty', () async {
      SharedPreferences.setMockInitialValues({'local_diary': 'not json'});

      expect(await LocalStore.load(), isEmpty);
    });
  });

  group('mergeLocalEntries', () {
    test('adds device entries the Pod does not have', () {
      final (merged, added) = mergeLocalEntries(
        [_entry('a')],
        [_entry('b'), _entry('c')],
      );

      expect(merged.map((e) => e.id), ['a', 'b', 'c']);
      expect(added, 2);
    });

    test('an entry on both keeps the Pod copy', () {
      final (merged, added) = mergeLocalEntries(
        [_entry('a', title: 'Pod')],
        [_entry('a', title: 'Device'), _entry('b')],
      );

      expect(merged.map((e) => e.id), ['a', 'b']);
      expect(merged.first.title, 'Pod');
      expect(added, 1);
    });

    test('entries on the same day with the same title are both kept', () {
      final (merged, added) = mergeLocalEntries(
        [_entry('a', title: 'Standup', note: 'Pod notes')],
        [_entry('b', title: 'Standup', note: 'Device notes')],
      );

      expect(merged.map((e) => e.note), ['Pod notes', 'Device notes']);
      expect(added, 1);
    });

    test('an empty Pod takes every device entry', () {
      final (merged, added) = mergeLocalEntries([], [_entry('a'), _entry('b')]);

      expect(merged.map((e) => e.id), ['a', 'b']);
      expect(added, 2);
    });

    test('nothing on the device leaves the Pod as it was', () {
      final (merged, added) = mergeLocalEntries([_entry('a')], []);

      expect(merged.single.id, 'a');
      expect(added, 0);
    });
  });

  group('AppProvider logged out', () {
    test('starts on the device, not the Pod', () {
      expect(AppProvider().onPod, isFalse);
    });

    test('saves to the device and loads back', () async {
      final provider = AppProvider()
        ..addEntry(_entry('a'))
        ..addEntry(_entry('b', day: 25));
      await provider.saveToPod();

      final reloaded = AppProvider();
      await reloaded.load();

      expect(reloaded.error, isNull);
      expect(reloaded.entries.map((e) => e.id), ['b', 'a']);
    });

    test('a delete is saved to the device', () async {
      final provider = AppProvider()
        ..addEntry(_entry('a'))
        ..addEntry(_entry('b'));
      await provider.saveToPod();
      provider.deleteEntry('a');
      await provider.saveToPod();

      expect((await LocalStore.load()).single.id, 'b');
    });

    test('a logout reset returns to the device', () async {
      final provider = AppProvider()..setOnPod(true);
      provider.reset();

      expect(provider.onPod, isFalse);
      expect(provider.entries, isEmpty);
    });
  });

  group('PodLoginRecord', () {
    test('is not seen on a fresh device', () async {
      expect(await PodLoginRecord.seen(), isFalse);
    });

    test('is seen once noted', () async {
      await PodLoginRecord.note();

      expect(await PodLoginRecord.seen(), isTrue);
    });
  });
}
