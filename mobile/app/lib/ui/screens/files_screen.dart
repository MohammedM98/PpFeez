import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/dates.dart';
import '../../core/money.dart';
import '../../data/database.dart';
import '../../l10n/strings_ar.dart';
import '../../ledger/ledger.dart';
import '../widgets/glass.dart';
import '../widgets/money.dart';
import 'shell.dart';

/// Sum of every sheet's summary (all amounts are USD, column E).
SheetSummary totalOf(LedgerFileInfo info) {
  int sum(int Function(SheetSummary) f) =>
      info.sheets.fold(0, (a, s) => a + f(s.summary));
  return SheetSummary(
    grossBeforeCommission: sum((s) => s.grossBeforeCommission),
    commission: sum((s) => s.commission),
    netAfterCommission: sum((s) => s.netAfterCommission),
    paymentsPaid: sum((s) => s.paymentsPaid),
    paymentsCount: sum((s) => s.paymentsCount),
    sentTotal: sum((s) => s.sentTotal),
    remaining: sum((s) => s.remaining),
    transfersCount: sum((s) => s.transfersCount),
  );
}

/// Asks for a title, creates the file from the bundled template.
Future<LedgerFile?> createFileDialog(
  BuildContext context,
  WidgetRef ref, {
  String initial = '',
  int? customerId,
}) async {
  final ctl = TextEditingController(text: initial);
  final title = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text(S.newFromTemplate),
      content: TextField(
        controller: ctl,
        autofocus: true,
        decoration: const InputDecoration(labelText: S.fileTitle),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text(S.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, ctl.text.trim()),
          child: const Text(S.save),
        ),
      ],
    ),
  );
  ctl.dispose();
  if (title == null || title.isEmpty) return null;
  return ref.read(actionsProvider).createFile(title, customerId: customerId);
}

class FilesScreen extends ConsumerWidget {
  const FilesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final files = ref.watch(filesProvider).value ?? const [];
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, navBarSpace),
        children: [
          SizedBox(
            height: 56,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                S.files,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => ref.read(actionsProvider).pickExistingFile(),
                  icon: const Icon(LucideIcons.folderOpen),
                  label: const Text(S.addExisting, textAlign: TextAlign.center),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => createFileDialog(context, ref),
                  icon: const Icon(LucideIcons.filePlus),
                  label: const Text(
                    S.newFromTemplate,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (files.isEmpty)
            const EmptyState(
              icon: LucideIcons.fileSpreadsheet,
              title: S.noFiles,
            ),
          for (final f in files)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: FileCard(f),
            ),
        ],
      ),
    );
  }
}

class FileCard extends ConsumerWidget {
  const FileCard(this.file, {super.key});
  final LedgerFile file;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final info = ref.watch(fileInfoProvider(file.uri)).value;
    final customer = ref
        .watch(customersProvider)
        .value
        ?.where((c) => c.id == file.customerId)
        .firstOrNull;
    final s = info == null ? null : totalOf(info);
    final small = Theme.of(context).textTheme.bodySmall;
    return GlassCard(
      onTap: () => context.push('/file/${file.id}'),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const IconCircle(
                LucideIcons.fileSpreadsheet,
                color: AppColors.primaryText,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      file.title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    if (customer != null) Text(customer.name, style: small),
                  ],
                ),
              ),
              if (file.isDefault)
                const StatusBadge(
                  LucideIcons.star,
                  S.defaultFile,
                  AppColors.primaryText,
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text(S.remaining, style: small),
          if (s != null)
            AmountText(
              s.remaining,
              'USD',
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w600),
            ),
          const SizedBox(height: 12),
          if (s != null)
            Wrap(
              spacing: 16,
              runSpacing: 6,
              children: [
                _kv(
                  S.netAfterCommission,
                  formatAmount(s.netAfterCommission, 'USD'),
                  small,
                ),
                _kv(S.paymentsPaid, formatAmount(s.paymentsPaid, 'USD'), small),
                _kv(S.transfersCount, '${s.transfersCount}', small),
                if (info!.sheets.isNotEmpty)
                  _kv(
                    S.rate,
                    formatBps(info.sheets.first.commissionBps),
                    small,
                  ),
                _kv(
                  S.lastWrite,
                  file.lastWrittenAt == null
                      ? S.never
                      : formatDateTime(file.lastWrittenAt!),
                  small,
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _kv(String k, String v, TextStyle? small) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text('$k: ', style: small),
      Text(
        v,
        textDirection: TextDirection.ltr,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
      ),
    ],
  );
}
