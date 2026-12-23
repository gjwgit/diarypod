/// Filter the diary entries by time, tag and text.
///
// Time-stamp: <Thursday 2026-12-24 12:00:00 +1100 Graham Williams>
///
/// Copyright (C) 2026, Togaware Pty Ltd
///
/// Licensed under the GNU General Public License, Version 3
///
/// 20261224 gjw Moved out of AppProvider, unchanged, to keep that file to a
/// readable size once it also kept the entries on the device.

library;

import 'package:diarypod/models/diary_entry.dart';

/// Time-range filter for the diary list.
enum DiaryTimeFilter { all, past, today, pastAndToday, upcoming }

/// Parse `tag:xxx` tokens from [query], returning the extracted tag names
/// and the remaining text query.
({List<String> tags, String text}) _parseQuery(String query) {
  final tagRe = RegExp(r'tag:(\S+)', caseSensitive: false);
  final tags = tagRe
      .allMatches(query)
      .map((m) => m.group(1)!.toLowerCase())
      .toList();
  final text = query.replaceAll(tagRe, '').trim();
  return (tags: tags, text: text);
}

/// The [entries] sorted newest-event-first, optionally filtered.
List<DiaryEntry> filterEntries(
  List<DiaryEntry> entries, {
  String query = '',
  List<String> tags = const [],
  DiaryTimeFilter timeFilter = DiaryTimeFilter.all,
}) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final tomorrow = today.add(const Duration(days: 1));
  var result = entries.toList();
  switch (timeFilter) {
    case DiaryTimeFilter.past:
      result = result.where((e) => e.eventDate.isBefore(today)).toList();
    case DiaryTimeFilter.today:
      result = result
          .where(
            (e) =>
                !e.eventDate.isBefore(today) && e.eventDate.isBefore(tomorrow),
          )
          .toList();
    case DiaryTimeFilter.upcoming:
      result = result.where((e) => !e.eventDate.isBefore(tomorrow)).toList();
    case DiaryTimeFilter.pastAndToday:
      result = result.where((e) => e.eventDate.isBefore(tomorrow)).toList();
    case DiaryTimeFilter.all:
      break;
  }
  // Combine explicit tag filter with any tag:xxx tokens from the query.
  final parsed = _parseQuery(query);
  final allTagFilters = [...tags, ...parsed.tags];
  if (allTagFilters.isNotEmpty) {
    result = result
        .where((e) => allTagFilters.every((t) => e.tags.contains(t)))
        .toList();
  }
  if (parsed.text.isNotEmpty) {
    final q = parsed.text.toLowerCase();
    result = result
        .where(
          (e) =>
              e.title.toLowerCase().contains(q) ||
              e.note.toLowerCase().contains(q) ||
              (e.location?.toLowerCase().contains(q) ?? false) ||
              e.tags.any((t) => t.toLowerCase().contains(q)),
        )
        .toList();
  }
  // Upcoming entries: sort ascending (soonest first).
  // All other filters: sort descending (most recent first).
  if (timeFilter == DiaryTimeFilter.upcoming) {
    result.sort((a, b) => a.eventDate.compareTo(b.eventDate));
  } else {
    result.sort((a, b) => b.eventDate.compareTo(a.eventDate));
  }
  return result;
}
