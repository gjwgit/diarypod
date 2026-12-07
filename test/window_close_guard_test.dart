// Widget tests for UnsavedChangesGuard as wired up by EntryEdit — the
// window-close confirmation path (save / discard / keep editing).
//
// Runs without a live Pod: only rendering / state behaviour.

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:solidui/solidui.dart';

import 'package:diarypod/pages/entry_edit.dart';
import 'package:diarypod/services/app_provider.dart';

Widget wrap(Widget child) => ChangeNotifierProvider(
  create: (_) => AppProvider(),
  child: MaterialApp(home: child),
);

void main() {
  testWidgets('resolveAll succeeds with no prompt when nothing changed', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(const EntryEdit()));
    await tester.pumpAndSettle();
    expect(await SolidWindowCloseGuard.resolveAll(), isTrue);
    expect(find.text('Unsaved changes'), findsNothing);
  });

  testWidgets('resolveAll prompts and resolves true on Discard', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(const EntryEdit()));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'New title');
    await tester.pump();

    final future = SolidWindowCloseGuard.resolveAll();
    await tester.pumpAndSettle();
    expect(find.text('Unsaved changes'), findsOneWidget);

    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(await future, isTrue);
  });

  testWidgets('resolveAll prompts and resolves false on Keep editing', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(const EntryEdit()));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'New title');
    await tester.pump();

    final future = SolidWindowCloseGuard.resolveAll();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();
    expect(await future, isFalse);
    // The editor is still open with the unsaved title intact.
    expect(find.text('New title'), findsOneWidget);
  });

  // Regression: onSave used to be a void callback, so the Pod write was
  // fire-and-forget. resolveAll() returned immediately, the window was
  // destroyed mid-write, and the new entry was lost despite tapping Save.
  testWidgets('window-close Save waits for the Pod write to finish', (
    tester,
  ) async {
    final podWrite = Completer<void>();
    var written = false;

    await tester.pumpWidget(
      wrap(
        EntryEdit(
          onSave: (entry) async {
            await podWrite.future;
            written = true;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'New title');
    await tester.pump();

    var resolved = false;
    final future = SolidWindowCloseGuard.resolveAll()
      ..then((_) => resolved = true);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save'));

    // pump, not pumpAndSettle: the busy spinner never settles.

    await tester.pump(const Duration(milliseconds: 500));

    // The Pod write is still in flight, so the guard must NOT have resolved
    // — otherwise the caller would destroy the window and lose the entry.
    expect(resolved, isFalse);
    expect(written, isFalse);

    podWrite.complete();
    await tester.pumpAndSettle();

    expect(await future, isTrue);
    expect(written, isTrue);
  });

  // Regression: closing the window while a Save tapped in the editor was
  // still writing prompted as if nothing were saved, and Discard then let the
  // window go mid-write, losing the entry.
  testWidgets('window close during an editor Save waits without prompting', (
    tester,
  ) async {
    final podWrite = Completer<void>();
    var written = false;

    await tester.pumpWidget(
      wrap(
        EntryEdit(
          onSave: (entry) async {
            await podWrite.future;
            written = true;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'New title');
    await tester.pump();
    await tester.tap(find.text('Add'));
    await tester.pump();

    var resolved = false;
    final future = SolidWindowCloseGuard.resolveAll()
      ..then((_) => resolved = true);

    // pump, not pumpAndSettle: the busy spinner never settles.

    await tester.pump(const Duration(milliseconds: 100));

    // No prompt, and the close is held until the write lands, with the busy
    // indicator showing.
    expect(find.text('Unsaved changes'), findsNothing);
    expect(resolved, isFalse);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    podWrite.complete();
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);

    expect(await future, isTrue);
    expect(written, isTrue);
    expect(find.text('Unsaved changes'), findsNothing);
  });

  testWidgets('editor unregisters its resolver on dispose', (tester) async {
    await tester.pumpWidget(wrap(const EntryEdit()));
    await tester.pumpAndSettle();
    await tester.pumpWidget(wrap(const SizedBox()));
    await tester.pumpAndSettle();
    // No editor left registered, so nothing to resolve.
    expect(await SolidWindowCloseGuard.resolveAll(), isTrue);
  });

  // Regression: the editor used to snapshot its state BEFORE awaiting the
  // save, so a failed Pod write left it looking saved — Save disabled and the
  // window-close prompt silenced, losing the entry.
  testWidgets('a failed save leaves the entry unsaved and still prompting', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        EntryEdit(onSave: (entry) async => throw Exception('pod unreachable')),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'New title');
    await tester.pump();

    // Save via the window-close prompt.
    final future = SolidWindowCloseGuard.resolveAll();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    // The write failed, so the close must be aborted — resolving true here
    // would destroy the window over the top of the unsaved entry.
    expect(await future, isFalse);

    // The write failed, so the editor must still consider itself dirty: a
    // second close attempt has to prompt again rather than discard silently.
    final second = SolidWindowCloseGuard.resolveAll();
    await tester.pumpAndSettle();
    expect(find.text('Unsaved changes'), findsOneWidget);

    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(await second, isTrue);
  });
}
