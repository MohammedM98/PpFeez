import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ppfeez_mobile/app/lock.dart';
import 'package:ppfeez_mobile/app/providers.dart';
import 'package:ppfeez_mobile/l10n/strings_ar.dart';

import 'fakes.dart';
import 'harness.dart';

void main() {
  appTest('long-press selects, then "send N to file" previews and sends', (
    t,
  ) async {
    final c = await pumpApp(t, location: '/transfers');
    final before = await c.fileItemCount();

    await t.longPress(find.text('Ahmad Saleh'));
    await t.pumpAndSettle();
    await t.tap(find.text('Lina Haddad'));
    await t.pumpAndSettle();
    expect(find.text(S.selectedCount(2)), findsOneWidget);

    await t.tap(find.text(S.sendN(2)));
    await t.pumpAndSettle();
    expect(find.text(S.chooseFile), findsOneWidget);
    await t.tap(find.text(S.next));
    await t.pumpAndSettle();

    // Preview: counts, and the file's name and path.
    expect(find.text(S.preview), findsOneWidget);
    expect(find.text(S.willAdd(2)), findsOneWidget);
    expect(find.text(S.alreadyIn(0)), findsOneWidget);
    expect(find.text('December'), findsWidgets);
    expect(find.text('Documents/December.xlsx'), findsOneWidget);

    await t.tap(find.text(S.send));
    await t.pumpAndSettle();
    expect(find.text(S.addedTo(2, 'December')), findsOneWidget);
    expect(await c.fileItemCount(), before + 2);
    // Sent transfers leave the default "not sent" filter.
    expect(find.text('Ahmad Saleh'), findsNothing);
  });

  appTest('a transfer without its net is excluded in the preview', (t) async {
    await pumpApp(t, location: '/transfers');
    await t.longPress(find.text('Sara Mansour'));
    await t.pumpAndSettle();
    await t.tap(find.text('Ahmad Saleh'));
    await t.pumpAndSettle();
    await t.tap(find.text(S.sendN(2)));
    await t.pumpAndSettle();
    await t.tap(find.text(S.next));
    await t.pumpAndSettle();
    expect(find.text(S.willAdd(1)), findsOneWidget);
    expect(find.text(S.excludedNeedsNet(1)), findsOneWidget);
  });

  appTest('select all follows the filter; back clears the selection', (
    t,
  ) async {
    await pumpApp(t, location: '/transfers');
    await t.longPress(find.text('Ahmad Saleh'));
    await t.pumpAndSettle();
    await t.tap(find.text(S.selectAll));
    await t.pumpAndSettle();
    // Unsent filter: 8 demo transfers, 4 already sent.
    expect(find.text(S.selectedCount(4)), findsOneWidget);
    await t.binding.handlePopRoute(); // Android back
    await t.pumpAndSettle();
    expect(find.text(S.navTransfers), findsWidgets);
    expect(find.text(S.sendN(4)), findsNothing);
  });

  appTest('entering the net clears "needs net"', (t) async {
    final c = await pumpApp(t, location: '/transfers');
    await t.tap(find.text(S.filterNeedsNet).first);
    await t.pumpAndSettle();
    await t.tap(find.text('Sara Mansour'));
    await t.pumpAndSettle();
    expect(find.text(S.txnDetails), findsOneWidget);
    await t.enterText(
      find.widgetWithText(TextField, '${S.netInput} (USD)'),
      '144.10',
    );
    await t.tap(find.text(S.save));
    await t.pumpAndSettle();
    final db = c.read(databaseProvider);
    final sara = await (db.select(
      db.transactions,
    )..where((x) => x.senderName.equals('Sara Mansour'))).getSingle();
    expect(sara.netUsdMinor, 14410);
    expect(sara.feeMinor, 15000 - 14410);
  });

  appTest('first run: welcome, skip Gmail, skip file, then home', (t) async {
    final c = await pumpApp(t, location: '/welcome');
    await t.tap(find.text(S.start));
    await t.pumpAndSettle();
    expect(find.text(S.linkGmailTitle), findsOneWidget);
    await t.tap(find.text(S.skip));
    await t.pumpAndSettle();
    expect(find.text(S.addLedgerTitle), findsOneWidget);
    await t.tap(find.text(S.skip));
    await t.pumpAndSettle();
    expect(find.text(S.totalRemaining), findsOneWidget);
    expect(await c.read(actionsProvider).setting('onboarded'), '1');
  });

  appTest('the round button pulls from Gmail and new transfers appear', (
    t,
  ) async {
    await pumpApp(t);
    await t.tap(find.bySemanticsLabel(S.pullFromGmail));
    await t.pumpAndSettle();
    await t.tap(find.text(S.startPull));
    await t.pumpAndSettle();
    expect(find.text(S.pullDone(2, 4)), findsOneWidget);
    await t.tap(find.text(S.done));
    await t.pumpAndSettle();
    expect(find.text('Nour Haddad'), findsOneWidget);
  });

  appTest('app lock: locked at start, a failed prompt keeps it locked', (
    t,
  ) async {
    final auth = FakeAuthenticator()..results.add(false);
    await pumpApp(t, settings: {appLockKey: '1'}, auth: auth);
    expect(find.text(S.unlock), findsOneWidget);
    expect(auth.prompts, 1);
    await t.tap(find.text(S.unlock));
    await t.pumpAndSettle();
    expect(find.text(S.unlock), findsNothing);
    expect(auth.prompts, 2);
  });

  testWidgets(
    'app lock: back after a minute locks again, typed text survives',
    (t) async {
      var now = testNow;
      await withClock(Clock(() => now), () async {
        final auth = FakeAuthenticator();
        await pumpApp(
          t,
          location: '/payment?file=1',
          settings: {appLockKey: '1'},
          auth: auth,
        );
        expect(find.text(S.unlock), findsNothing); // the start prompt succeeded
        await t.enterText(find.byType(EditableText).first, '12.5');

        // The order Android reports when the owner leaves and comes back.
        void away(Duration d) {
          const out = [
            AppLifecycleState.inactive,
            AppLifecycleState.hidden,
            AppLifecycleState.paused,
          ];
          for (final st in out) {
            t.binding.handleAppLifecycleStateChanged(st);
          }
          now = now.add(d);
          for (final st in out.reversed.skip(1)) {
            t.binding.handleAppLifecycleStateChanged(st);
          }
          t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        }

        auth.results.add(false);
        away(const Duration(seconds: 30)); // a file picker: no prompt
        await t.pumpAndSettle();
        expect(auth.prompts, 1);
        away(const Duration(seconds: 90));
        await t.pumpAndSettle();
        expect((auth.prompts, find.text(S.unlock).evaluate().length), (2, 1));
        await t.tap(find.text(S.unlock));
        await t.pumpAndSettle();
        expect(find.text(S.unlock), findsNothing);
        expect(find.text('12.5'), findsOneWidget);
      });
    },
  );

  appTest('app lock: a phone without a screen lock is never locked out', (
    t,
  ) async {
    final auth = FakeAuthenticator()..isSupported = false;
    await pumpApp(t, settings: {appLockKey: '1'}, auth: auth);
    expect(find.text(S.unlock), findsNothing);
    expect(auth.prompts, 0);
  });
}
