import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../data/database.dart';
import '../../ledger/ledger.dart';
import '../../l10n/strings_ar.dart';
import '../widgets/glass.dart';
import '../widgets/sheet.dart';

/// "Send N to file…": pick the file, preview, send, then offer share/open.
/// True when rows were written.
Future<bool> showSendSheet(BuildContext context, List<Transaction> txns) async {
  final messenger = ScaffoldMessenger.of(context);
  final container = ProviderScope.containerOf(context);
  final result = await showAppSheet<(int, LedgerFile)>(
    context,
    (_) => _SendSheet(txns),
  );
  if (result == null) return false;
  final (n, file) = result;
  final access = container.read(fileAccessProvider);
  messenger.showSnackBar(
    SnackBar(
      duration: const Duration(seconds: 6),
      content: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(S.addedTo(n, file.title)),
          TextButton(
            onPressed: () => access.share(Uri.parse(file.uri)),
            child: const Text(S.share),
          ),
          TextButton(
            onPressed: () => access.open(Uri.parse(file.uri)),
            child: const Text(S.open),
          ),
        ],
      ),
    ),
  );
  return true;
}

class _SendSheet extends ConsumerStatefulWidget {
  const _SendSheet(this.txns);
  final List<Transaction> txns;
  @override
  ConsumerState<_SendSheet> createState() => _SendSheetState();
}

class _SendSheetState extends ConsumerState<_SendSheet> {
  LedgerFile? _file;
  ({SendPreview preview, int needsNet})? _preview;
  var _busy = false;
  String? _error;

  /// A customer's own file first when every transfer belongs to that customer, else the default.
  LedgerFile? _suggested(List<LedgerFile> files) {
    final ids = widget.txns.map((t) => t.customerId).toSet();
    if (ids.length == 1 && ids.first != null) {
      final own = files.where((f) => f.customerId == ids.first);
      if (own.isNotEmpty) return own.first;
    }
    return files.where((f) => f.isDefault).firstOrNull ?? files.firstOrNull;
  }

  Future<void> _run(Future<void> Function() job) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await job();
    } on LedgerException catch (e) {
      _error = e.message;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final files = ref.watch(filesProvider).value ?? const [];
    final file = _file ?? _suggested(files);
    final p = _preview;
    if (p == null) {
      return BottomSheetConfirm(
        title: S.chooseFile,
        confirmLabel: S.next,
        busy: _busy,
        onConfirm: file == null
            ? null
            : () => _run(() async {
                final r = await ref
                    .read(actionsProvider)
                    .previewSend(file, widget.txns);
                setState(() {
                  _file = file;
                  _preview = r;
                });
              }),
        child: Column(
          children: [
            if (files.isEmpty)
              const EmptyState(icon: LucideIcons.fileX, title: S.noFiles),
            RadioGroup<int>(
              groupValue: file?.id,
              onChanged: (id) =>
                  setState(() => _file = files.firstWhere((f) => f.id == id)),
              child: Column(
                children: [
                  for (final f in files)
                    RadioListTile<int>(
                      value: f.id,
                      title: Text(f.title),
                      subtitle: Text(
                        f.isDefault
                            ? '${S.defaultFile} · ${f.displayPath}'
                            : f.displayPath,
                        textDirection: TextDirection.ltr,
                        textAlign: TextAlign.end,
                      ),
                      contentPadding: EdgeInsets.zero,
                    ),
                ],
              ),
            ),
            if (_error != null)
              Text(_error!, style: const TextStyle(color: AppColors.negative)),
          ],
        ),
      );
    }
    final toAdd = p.preview.toAdd;
    return BottomSheetConfirm(
      title: S.preview,
      confirmLabel: S.send,
      busy: _busy,
      onConfirm: toAdd.isEmpty
          ? null
          : () => _run(() async {
              final n = await ref.read(actionsProvider).append(file!, toAdd);
              if (context.mounted) Navigator.pop(context, (n, file));
            }),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GlassCard(
            radius: AppRadius.tile,
            child: Row(
              children: [
                const Icon(
                  LucideIcons.fileSpreadsheet,
                  color: AppColors.primaryText,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        file!.title,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        file.displayPath,
                        style: Theme.of(context).textTheme.bodySmall,
                        textDirection: TextDirection.ltr,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _line(
            LucideIcons.circlePlus,
            S.willAdd(toAdd.length),
            AppColors.positive,
          ),
          _line(
            LucideIcons.copy,
            S.alreadyIn(p.preview.alreadyInFile.length),
            AppColors.textSecondary,
          ),
          if (p.needsNet > 0)
            _line(
              LucideIcons.circleAlert,
              S.excludedNeedsNet(p.needsNet),
              AppColors.warning,
            ),
          if (p.preview.rejected.isNotEmpty) ...[
            _line(
              LucideIcons.ban,
              S.rejectedN(p.preview.rejected.length),
              AppColors.negative,
            ),
            for (final e in p.preview.rejected.entries)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 32),
                child: Text(
                  '${e.key.name}: ${e.value}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
          ],
          if (toAdd.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                S.nothingToAdd,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          if (_error != null)
            Text(_error!, style: const TextStyle(color: AppColors.negative)),
        ],
      ),
    );
  }

  Widget _line(IconData icon, String text, Color color) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(width: 12),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 15))),
      ],
    ),
  );
}
