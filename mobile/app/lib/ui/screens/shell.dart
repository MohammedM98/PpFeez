import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../l10n/strings_ar.dart';
import '../../mail/mail.dart';
import '../widgets/controls.dart';
import '../widgets/glass.dart';
import '../widgets/sheet.dart';

/// Bottom space the floating bar covers; scrolling screens pad by it.
const navBarSpace = 104.0;

/// The four tabs with the floating pill bar and the separate pull button.
class ShellScreen extends StatelessWidget {
  const ShellScreen(this.shell, {super.key});
  final StatefulNavigationShell shell;

  static const items = [
    NavItem(LucideIcons.house, S.navHome),
    NavItem(LucideIcons.arrowLeftRight, S.navTransfers),
    NavItem(LucideIcons.fileSpreadsheet, S.navFiles),
    NavItem(LucideIcons.user, S.navAccount),
  ];

  @override
  Widget build(BuildContext context) => GlowBackground(
    child: Scaffold(
      backgroundColor: Colors.transparent,
      extendBody: true,
      body: shell,
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Row(
          children: [
            Expanded(
              child: FloatingNavBar(
                items: items,
                index: shell.currentIndex,
                onTap: (i) =>
                    shell.goBranch(i, initialLocation: i == shell.currentIndex),
              ),
            ),
            const SizedBox(width: 12),
            PrimaryFab(onPressed: () => showPullSheet(context)),
          ],
        ),
      ),
    ),
  );
}

Future<void> showPullSheet(BuildContext context) =>
    showAppSheet(context, (_) => const _PullSheet());

enum _Range { fresh, last30, all }

class _PullSheet extends ConsumerStatefulWidget {
  const _PullSheet();
  @override
  ConsumerState<_PullSheet> createState() => _PullSheetState();
}

class _PullSheetState extends ConsumerState<_PullSheet> {
  var _range = _Range.fresh;
  StreamSubscription<PullProgress>? _sub;
  PullProgress? _progress;
  String? _error;

  @override
  void dispose() {
    _sub?.cancel(); // cancelling stops the pull safely (MailPuller contract)
    super.dispose();
  }

  void _start(int mailboxId) {
    final range = switch (_range) {
      _Range.fresh => const PullNew(),
      _Range.last30 => const PullLastDays(30),
      _Range.all => const PullAll(),
    };
    setState(() {
      _error = null;
      _progress = const PullProgress(fetched: 0, total: 0);
    });
    _sub = ref
        .read(mailPullerProvider)
        .pull(mailboxId, range)
        .listen(
          (p) => setState(() => _progress = p),
          onError: (Object e) => setState(() {
            _progress = null;
            _error = e is MailException ? e.message : S.error;
          }),
        );
  }

  @override
  Widget build(BuildContext context) {
    final boxes = ref.watch(mailboxesProvider).value ?? const [];
    final p = _progress;
    if (boxes.isEmpty) {
      return BottomSheetConfirm(
        title: S.pullFromGmail,
        confirmLabel: S.addGmail,
        onConfirm: () {
          Navigator.pop(context);
          context.go('/account');
        },
        child: const Text(S.noMailbox),
      );
    }
    final running = p != null && !p.done;
    return BottomSheetConfirm(
      title: S.pullFromGmail,
      confirmLabel: p?.done == true ? S.done : S.startPull,
      busy: running,
      onConfirm: p?.done == true
          ? () => Navigator.pop(context)
          : () => _start(boxes.first.id),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${S.mailbox}: ${boxes.first.email}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          Text(S.pullRange, style: Theme.of(context).textTheme.labelMedium),
          const SizedBox(height: 8),
          IgnorePointer(
            ignoring: running,
            child: SegmentedPills(
              values: _Range.values,
              labels: const [S.rangeNew, S.rangeLast30, S.rangeAll],
              selected: _range,
              onChanged: (r) => setState(() => _range = r),
            ),
          ),
          if (p != null) ...[
            const SizedBox(height: 20),
            LinearProgressIndicator(
              value: p.total == 0 ? null : p.fetched / p.total,
              borderRadius: BorderRadius.circular(8),
              minHeight: 6,
            ),
            const SizedBox(height: 8),
            Text(
              p.done
                  ? S.pullDone(p.newTransactions, p.ignored)
                  : S.pullProgress(p.fetched, p.total),
              style: TextStyle(
                color: p.done ? AppColors.positive : AppColors.textSecondary,
              ),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: AppColors.negative)),
          ],
        ],
      ),
    );
  }
}
